/*
 * NEXORA Instagram Customization — Experimental Reels 2x Playback Controls
 *
 * - Double-tap configured corner: toggles 2x playback
 * - Press & hold configured corner + drag down: locks 2x (`2x LOCKED`)
 * - Press & hold configured corner + drag up: releases 2x lock
 * - Best-effort only: verifies `video.playbackRate` actually changed.
 */
(function (global) {
  'use strict';

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};

  var _zoneEl = null;
  var _pillEl = null;
  var _speedBtnEl = null;
  var _activeVideo = null;
  var _originalRate = 1.0;
  var _rate2xActive = false;
  var _locked = false;
  var _lastTapTime = 0;
  var _holdTimer = null;
  var _holding = false;
  var _startY = 0;
  var _pillTimer = null;
  var _playCaptureBound = false;

  function findActiveVideo(doc) {
    var d = doc || global.document;
    if (!d) return null;
    var videos = d.querySelectorAll('video');
    var best = null;
    var bestArea = 0;
    for (var i = 0; i < videos.length; i++) {
      var v = videos[i];
      var rect = v.getBoundingClientRect ? v.getBoundingClientRect() : null;
      if (!rect || rect.width <= 0 || rect.height <= 0) continue;
      if (!v.paused) return v;
      var area = rect.width * rect.height;
      if (area > bestArea) {
        bestArea = area;
        best = v;
      }
    }
    return best;
  }

  function showPill(text, persist) {
    if (!_pillEl) return;
    _pillEl.textContent = text;
    _pillEl.classList.add('visible');
    if (_pillTimer) clearTimeout(_pillTimer);
    if (!persist) {
      _pillTimer = setTimeout(function () {
        if (_pillEl && !_locked && !_rate2xActive) {
          _pillEl.classList.remove('visible');
        }
      }, 1500);
    }
  }

  function normalizePlaybackRate(rate) {
    if (typeof rate !== 'number' || !isFinite(rate)) return 1.0;
    if (rate < 0.75) return 0.5;
    if (rate < 1.25) return 1.0;
    if (rate < 1.75) return 1.5;
    return 2.0;
  }

  function formatRateLabel(rate) {
    if (rate === 0.5) return '0.5x';
    if (rate === 1.5) return '1.5x';
    if (rate === 2.0) return '2x';
    return '1x';
  }

  function applyPlaybackRate(video, targetRate) {
    if (!video) return { ok: false, rate: 1.0 };
    var clean = normalizePlaybackRate(targetRate);
    try {
      video.defaultPlaybackRate = clean;
      video.playbackRate = clean;
      var accepted = Math.abs(video.playbackRate - clean) < 0.05;
      return { ok: accepted, rate: video.playbackRate };
    } catch (_) {
      return { ok: false, rate: video.playbackRate || 1.0 };
    }
  }

  // Pure state transition helper (also exported for unit tests).
  function computeGestureTransition(state, event) {
    var next = {
      rate2xActive: !!state.rate2xActive,
      locked: !!state.locked,
      action: 'none'
    };
    if (event.type === 'double_tap') {
      if (next.locked) {
        next.locked = false;
        next.rate2xActive = false;
        next.action = 'unlock_and_restore';
      } else {
        next.rate2xActive = !next.rate2xActive;
        next.action = next.rate2xActive ? 'enable_2x' : 'restore';
      }
    } else if (event.type === 'hold_drag') {
      var dy = event.dy || 0;
      var threshold = event.sensitivityPx || 28;
      if (dy >= threshold) {
        next.locked = true;
        next.rate2xActive = true;
        next.action = 'lock_2x';
      } else if (dy <= -threshold && next.locked) {
        next.locked = false;
        next.rate2xActive = false;
        next.action = 'unlock_and_restore';
      }
    }
    return next;
  }

  function targetPlaybackRate(prefs) {
    if (prefs && typeof prefs.reelsPlaybackRate === 'number' && isFinite(prefs.reelsPlaybackRate)) {
      return normalizePlaybackRate(prefs.reelsPlaybackRate);
    }
    if ((prefs && prefs.reels2xLocked) || _locked || _rate2xActive) {
      return 2.0;
    }
    return 1.0;
  }

  function updateSpeedButtonVisual(prefs) {
    if (!_speedBtnEl) return;
    var doc = global.document;
    var onReels = !!(global.location && String(global.location.pathname || '').indexOf('/reels') === 0);
    var hasVideo = !!(doc && doc.querySelector && doc.querySelector('video'));
    var show = !!(prefs && prefs.showReelsSpeedPill && (onReels || hasVideo));
    _speedBtnEl.style.display = show ? 'flex' : 'none';
    if (!show) return;
    var rate = targetPlaybackRate(prefs);
    var isModified = Math.abs(rate - 1.0) > 0.05;
    _speedBtnEl.textContent = formatRateLabel(rate);
    _speedBtnEl.style.background = isModified
      ? 'linear-gradient(135deg, #4f46e5, #06b6d4)'
      : 'rgba(15, 20, 34, 0.86)';
    _speedBtnEl.style.borderColor = isModified ? 'rgba(255,255,255,0.45)' : 'rgba(255,255,255,0.22)';
  }

  function syncVideoRate(prefs, knownVideo) {
    var desired = targetPlaybackRate(prefs);
    var isModified = Math.abs(desired - 1.0) > 0.05;
    updateSpeedButtonVisual(prefs);

    var video = knownVideo || _activeVideo;
    if (!isModified && !video) {
      if (_pillEl) _pillEl.classList.remove('visible');
      return;
    }
    if (!video || !video.isConnected) {
      video = findActiveVideo();
    }
    if (video !== _activeVideo) {
      if (_activeVideo && _activeVideo.__nxRateListener) {
        try { _activeVideo.removeEventListener('ratechange', _activeVideo.__nxRateListener); } catch (_) {}
        _activeVideo.__nxRateListener = null;
      }
      _activeVideo = video;
    }
    if (!video) return;

    if (isModified) {
      if (!video.__nxRateListener) {
        var listener = function () {
          var want = targetPlaybackRate(ns.getPrefs());
          if (Math.abs(want - 1.0) > 0.05 && Math.abs(video.playbackRate - want) > 0.05) {
            var retry = applyPlaybackRate(video, want);
            if (!retry.ok && _pillEl) {
              showPill(formatRateLabel(want) + ' restricted by player', false);
            }
          }
        };
        video.__nxRateListener = listener;
        video.addEventListener('ratechange', listener);
      }
      if (Math.abs(video.playbackRate - desired) > 0.05) {
        var res = applyPlaybackRate(video, desired);
        if (res.ok) {
          var label = desired === 2.0
            ? ((_locked || (prefs && prefs.reels2xLocked)) ? '2x LOCKED' : '2x SPEED')
            : (formatRateLabel(desired) + ' SPEED');
          showPill(label, true);
        } else {
          showPill(formatRateLabel(desired) + ' unsupported on this video', false);
        }
      }
    } else {
      // Fast-path 1.0x: remove ratechange listener and only write playbackRate if not already 1.0x.
      if (video.__nxRateListener) {
        try { video.removeEventListener('ratechange', video.__nxRateListener); } catch (_) {}
        video.__nxRateListener = null;
      }
      if (Math.abs((video.playbackRate || 1.0) - 1.0) > 0.05) {
        applyPlaybackRate(video, 1.0);
      }
      if (_pillEl) _pillEl.classList.remove('visible');
    }
  }

  function clearHoldTimer() {
    if (_holdTimer) {
      clearTimeout(_holdTimer);
      _holdTimer = null;
    }
    _holding = false;
  }

  function onPointerDown(e) {
    var prefs = ns.getPrefs();
    if (!prefs.reelsSpeedGestures) return;
    if (e.stopPropagation) e.stopPropagation();
    try { if (_zoneEl && _zoneEl.setPointerCapture) _zoneEl.setPointerCapture(e.pointerId); } catch (_) {}
    _startY = e.clientY || 0;
    var now = Date.now();
    if (now - _lastTapTime < 280) {
      _lastTapTime = 0;
      clearHoldTimer();
      var next = computeGestureTransition(
        { rate2xActive: _rate2xActive, locked: _locked },
        { type: 'double_tap' }
      );
      _rate2xActive = next.rate2xActive;
      _locked = next.locked;
      ns.updatePrefs({ reels2xLocked: _locked, reelsPlaybackRate: _locked ? 2.0 : 1.0 });
      syncVideoRate(ns.getPrefs());
      return;
    }
    _lastTapTime = now;
    clearHoldTimer();
    _holdTimer = setTimeout(function () {
      _holding = true;
    }, 200);
  }

  function onPointerMove(e) {
    if (!_holding) return;
    if (e.preventDefault) e.preventDefault();
    if (e.stopPropagation) e.stopPropagation();
    var prefs = ns.getPrefs();
    var dy = (e.clientY || 0) - _startY;
    var next = computeGestureTransition(
      { rate2xActive: _rate2xActive, locked: _locked },
      { type: 'hold_drag', dy: dy, sensitivityPx: prefs.gestureSensitivityPx }
    );
    if (next.action !== 'none') {
      _rate2xActive = next.rate2xActive;
      _locked = next.locked;
      clearHoldTimer();
      ns.updatePrefs({ reels2xLocked: _locked, reelsPlaybackRate: _locked ? 2.0 : 1.0 });
      syncVideoRate(ns.getPrefs());
    }
  }

  function onPointerCancelOrUp() {
    clearHoldTimer();
  }

  function applyCornerPosition(el, corner) {
    var c = corner || 'top-right';
    el.style.left = (c === 'top-left' || c === 'bottom-left') ? '0px' : 'auto';
    el.style.right = (c === 'top-right' || c === 'bottom-right') ? '0px' : 'auto';
    el.style.top = (c === 'top-left' || c === 'top-right') ? '54px' : 'auto';
    el.style.bottom = (c === 'bottom-left' || c === 'bottom-right') ? '68px' : 'auto';
  }

  function ensureElements(prefs) {
    var doc = global.document;
    if (!doc || !doc.body) return;
    if (!_pillEl) {
      _pillEl = doc.getElementById('nx-ig-speed-pill');
      if (!_pillEl) {
        _pillEl = doc.createElement('div');
        _pillEl.id = 'nx-ig-speed-pill';
        _pillEl.className = 'nx-ig-speed-pill';
        _pillEl.setAttribute('aria-live', 'polite');
        doc.body.appendChild(_pillEl);
      }
    }
    if (!_speedBtnEl) {
      _speedBtnEl = doc.getElementById('nx-ig-speed-toggle-pill');
      if (!_speedBtnEl) {
        _speedBtnEl = doc.createElement('button');
        _speedBtnEl.type = 'button';
        _speedBtnEl.id = 'nx-ig-speed-toggle-pill';
        _speedBtnEl.setAttribute('aria-label', 'Toggle Reels 2x Speed');
        _speedBtnEl.style.position = 'fixed';
        _speedBtnEl.style.left = '12px';
        _speedBtnEl.style.bottom = '68px';
        _speedBtnEl.style.zIndex = '2147483639';
        _speedBtnEl.style.height = '34px';
        _speedBtnEl.style.minWidth = '42px';
        _speedBtnEl.style.padding = '0 10px';
        _speedBtnEl.style.borderRadius = '999px';
        _speedBtnEl.style.border = '1px solid rgba(255,255,255,0.22)';
        _speedBtnEl.style.color = '#ffffff';
        _speedBtnEl.style.font = '700 12px/1 system-ui, sans-serif';
        _speedBtnEl.style.alignItems = 'center';
        _speedBtnEl.style.justifyContent = 'center';
        _speedBtnEl.style.boxShadow = '0 4px 14px rgba(0,0,0,0.4)';
        _speedBtnEl.onclick = function (e) {
          if (e && e.stopPropagation) e.stopPropagation();
          var cur = targetPlaybackRate(ns.getPrefs());
          var nextRate = cur === 1.0 ? 1.5 : (cur === 1.5 ? 2.0 : (cur === 2.0 ? 0.5 : 1.0));
          ns.setReelsPlaybackRate(nextRate);
        };
        doc.body.appendChild(_speedBtnEl);
      }
    }
    updateSpeedButtonVisual(prefs);

    if (!_zoneEl) {
      _zoneEl = doc.getElementById('nx-ig-gesture-zone');
      if (!_zoneEl) {
        _zoneEl = doc.createElement('div');
        _zoneEl.id = 'nx-ig-gesture-zone';
        _zoneEl.className = 'nx-ig-gesture-zone';
        _zoneEl.style.position = 'fixed';
        _zoneEl.style.zIndex = '2147483635';
        _zoneEl.style.width = '68px';
        _zoneEl.style.height = '92px';
        _zoneEl.style.touchAction = 'none';
        _zoneEl.style.background = 'transparent';
        _zoneEl.addEventListener('pointerdown', onPointerDown);
        _zoneEl.addEventListener('pointermove', onPointerMove);
        _zoneEl.addEventListener('pointerup', onPointerCancelOrUp);
        _zoneEl.addEventListener('pointercancel', onPointerCancelOrUp);
        doc.body.appendChild(_zoneEl);
      }
    }
    _zoneEl.setAttribute('data-corner', prefs.gestureCorner || 'top-right');
    applyCornerPosition(_zoneEl, prefs.gestureCorner);
    _zoneEl.style.display = prefs.reelsSpeedGestures ? 'block' : 'none';
  }

  ns.normalizePlaybackRate = normalizePlaybackRate;
  ns.targetPlaybackRate = targetPlaybackRate;
  ns.computeGestureTransition = computeGestureTransition;
  ns.applyPlaybackRate = applyPlaybackRate;
  ns.setReelsPlaybackRate = function (rate) {
    var clean = normalizePlaybackRate(rate);
    var isModified = Math.abs(clean - 1.0) > 0.05;
    _locked = clean === 2.0;
    _rate2xActive = _locked;
    ns.updatePrefs({ reels2xLocked: _locked, reelsPlaybackRate: clean });
    var video = findActiveVideo();
    if (!video) {
      return {
        ok: true,
        active: isModified,
        rate: clean,
        message: isModified
          ? 'Saved ' + formatRateLabel(clean) + ' speed. Will apply automatically as soon as a Reel plays.'
          : 'Restored 1x normal speed.'
      };
    }
    var res = applyPlaybackRate(video, clean);
    syncVideoRate(ns.getPrefs());
    if (!res.ok && isModified) {
      return {
        ok: false,
        active: false,
        rate: res.rate,
        message: 'Instagram player restricted playbackRate changes on this video.'
      };
    }
    return {
      ok: true,
      active: isModified,
      rate: res.rate,
      message: isModified
        ? (formatRateLabel(clean) + ' speed active on current Reel.')
        : 'Restored 1x normal speed.'
    };
  };
  ns.toggleManual2xSpeed = function () {
    var cur = targetPlaybackRate(ns.getPrefs());
    return ns.setReelsPlaybackRate(cur === 2.0 ? 1.0 : 2.0);
  };

  ns.cleanupReels = function () {
    clearHoldTimer();
    if (_pillTimer) {
      clearTimeout(_pillTimer);
      _pillTimer = null;
    }
    if (_activeVideo && _activeVideo.__nxRateListener) {
      _activeVideo.removeEventListener('ratechange', _activeVideo.__nxRateListener);
    }
    if (_zoneEl) {
      _zoneEl.removeEventListener('pointerdown', onPointerDown);
      _zoneEl.removeEventListener('pointermove', onPointerMove);
      _zoneEl.removeEventListener('pointerup', onPointerCancelOrUp);
      _zoneEl.removeEventListener('pointercancel', onPointerCancelOrUp);
      if (_zoneEl.parentNode) _zoneEl.parentNode.removeChild(_zoneEl);
      _zoneEl = null;
    }
    if (_pillEl && _pillEl.parentNode) {
      _pillEl.parentNode.removeChild(_pillEl);
      _pillEl = null;
    }
    _activeVideo = null;
  };

  var _homeReelTapBound = false;

  // Finds the canonical /reel/<id>/ URL for an inline Home feed Reel preview.
  function findHomeReelUrl(target) {
    if (!target || !target.closest) return null;
    if (global.location) {
      var path = String(global.location.pathname || '/');
      if (path !== '/' && path !== '') return null;
    }
    // Never hijack interactive controls (mute, like, comment, share, menu, links).
    if (target.closest('button, [role="button"], a[href], input, textarea, [aria-label*="audio" i], [aria-label*="mute" i], [aria-label*="like" i], [aria-label*="comment" i], [aria-label*="share" i], [aria-label*="more" i]')) {
      return null;
    }
    var video = target.tagName === 'VIDEO' ? target : target.closest('video');
    if (!video) return null;
    var article = video.closest('article');
    if (!article) return null;
    var link = article.querySelector('a[href*="/reel/"], a[href*="/reels/"]');
    if (!link) return null;
    var raw = link.getAttribute ? link.getAttribute('href') : link.href;
    if (!raw) return null;
    try {
      var u = new global.URL(raw, 'https://www.instagram.com');
      if (u.hostname.indexOf('instagram.com') === -1) return null;
      if (/^\/(reel|reels)\/[A-Za-z0-9_-]+\/?/.test(u.pathname)) {
        return 'https://www.instagram.com' + (u.pathname.endsWith('/') ? u.pathname : (u.pathname + '/'));
      }
    } catch (_) {}
    return null;
  }

  function bindHomeReelTapToOpen() {
    if (_homeReelTapBound || !global.document || !global.document.addEventListener) return;
    _homeReelTapBound = true;
    global.document.addEventListener('click', function (e) {
      var prefs = ns.getPrefs ? ns.getPrefs() : null;
      if (prefs && prefs.openHomeReelsInViewer === false) return;
      var reelUrl = findHomeReelUrl(e.target);
      if (!reelUrl) return;
      if (e.preventDefault) e.preventDefault();
      if (e.stopPropagation) e.stopPropagation();
      try {
        if (global.location) global.location.assign(reelUrl);
      } catch (_) {}
    }, true);
  }

  ns.findHomeReelUrl = findHomeReelUrl;

  ns.initReels = function () {
    var prefs = ns.getPrefs();
    _locked = targetPlaybackRate(prefs) === 2.0;
    _rate2xActive = _locked;
    if (!_playCaptureBound && global.document && global.document.addEventListener) {
      _playCaptureBound = true;
      global.document.addEventListener('play', function (e) {
        // Use e.target directly to avoid forced synchronous layout reflows (getBoundingClientRect).
        var targetVideo = (e && e.target && e.target.tagName === 'VIDEO') ? e.target : null;
        syncVideoRate(ns.getPrefs(), targetVideo);
      }, true);
    }
    bindHomeReelTapToOpen();
    ensureElements(prefs);
    syncVideoRate(prefs);
  };

  if (typeof ns.subscribeApply === 'function') {
    ns.subscribeApply(function (prefs) {
      var rate = targetPlaybackRate(prefs);
      _locked = rate === 2.0;
      _rate2xActive = _locked;
      ensureElements(prefs);
      syncVideoRate(prefs);
    });
  }
})(typeof window !== 'undefined' ? window : globalThis);
