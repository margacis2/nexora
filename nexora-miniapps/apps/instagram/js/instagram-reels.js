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
  var _activeVideo = null;
  var _originalRate = 1.0;
  var _rate2xActive = false;
  var _locked = false;
  var _lastTapTime = 0;
  var _holdTimer = null;
  var _holding = false;
  var _startY = 0;
  var _pillTimer = null;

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

  function applyPlaybackRate(video, targetRate) {
    if (!video) return { ok: false, rate: 1.0 };
    try {
      video.playbackRate = targetRate;
      var accepted = Math.abs(video.playbackRate - targetRate) < 0.05;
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

  function syncVideoRate(prefs) {
    var video = findActiveVideo();
    if (video !== _activeVideo) {
      if (_activeVideo && _activeVideo.__nxRateListener) {
        _activeVideo.removeEventListener('ratechange', _activeVideo.__nxRateListener);
      }
      _activeVideo = video;
      if (video) {
        _originalRate = (video.playbackRate && video.playbackRate !== 2.0) ? video.playbackRate : 1.0;
        var listener = function () {
          if ((_locked || _rate2xActive) && Math.abs(video.playbackRate - 2.0) > 0.05) {
            var retry = applyPlaybackRate(video, 2.0);
            if (!retry.ok && _pillEl) {
              showPill('2x restricted by player', false);
            }
          }
        };
        video.__nxRateListener = listener;
        video.addEventListener('ratechange', listener);
      }
    }

    if (!video) return;
    if (prefs.reels2xLocked || _locked || _rate2xActive) {
      var res = applyPlaybackRate(video, 2.0);
      if (res.ok) {
        showPill((_locked || prefs.reels2xLocked) ? '2x LOCKED' : '2x SPEED', true);
      } else {
        showPill('2x unsupported on this video', false);
      }
    } else {
      applyPlaybackRate(video, _originalRate || 1.0);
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
      ns.updatePrefs({ reels2xLocked: _locked });
      syncVideoRate(ns.getPrefs());
      return;
    }
    _lastTapTime = now;
    clearHoldTimer();
    _holdTimer = setTimeout(function () {
      _holding = true;
    }, 240);
  }

  function onPointerMove(e) {
    if (!_holding) return;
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
      ns.updatePrefs({ reels2xLocked: _locked });
      syncVideoRate(ns.getPrefs());
    }
  }

  function onPointerCancelOrUp() {
    clearHoldTimer();
  }

  function ensureElements(prefs) {
    var doc = global.document;
    if (!doc || !doc.body) return;
    if (!_pillEl) {
      _pillEl = doc.createElement('div');
      _pillEl.className = 'nx-ig-speed-pill';
      _pillEl.setAttribute('aria-live', 'polite');
      doc.body.appendChild(_pillEl);
    }
    if (!_zoneEl) {
      _zoneEl = doc.createElement('div');
      _zoneEl.className = 'nx-ig-gesture-zone';
      _zoneEl.addEventListener('pointerdown', onPointerDown);
      _zoneEl.addEventListener('pointermove', onPointerMove);
      _zoneEl.addEventListener('pointerup', onPointerCancelOrUp);
      _zoneEl.addEventListener('pointercancel', onPointerCancelOrUp);
      doc.body.appendChild(_zoneEl);
    }
    _zoneEl.setAttribute('data-corner', prefs.gestureCorner || 'top-right');
    _zoneEl.style.display = prefs.reelsSpeedGestures ? 'block' : 'none';
  }

  ns.computeGestureTransition = computeGestureTransition;
  ns.applyPlaybackRate = applyPlaybackRate;
  ns.toggleManual2xSpeed = function () {
    var nextActive = !(_rate2xActive || _locked);
    _rate2xActive = nextActive;
    _locked = nextActive;
    ns.updatePrefs({ reels2xLocked: _locked });
    var video = findActiveVideo();
    if (!video) {
      return {
        ok: false,
        active: _locked,
        rate: 1.0,
        message: 'No active Reel video found. Play a Reel and try again.'
      };
    }
    var target = _locked ? 2.0 : (_originalRate || 1.0);
    var res = applyPlaybackRate(video, target);
    if (!res.ok && _locked) {
      _locked = false;
      _rate2xActive = false;
      ns.updatePrefs({ reels2xLocked: false });
      return {
        ok: false,
        active: false,
        rate: res.rate,
        message: 'Instagram player restricted playbackRate changes on this video.'
      };
    }
    syncVideoRate(ns.getPrefs());
    return {
      ok: true,
      active: _locked,
      rate: res.rate,
      message: _locked ? '2x LOCKED verified on active video.' : 'Restored normal speed.'
    };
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

  ns.initReels = function () {
    var prefs = ns.getPrefs();
    _locked = !!prefs.reels2xLocked;
    _rate2xActive = _locked;
    ensureElements(prefs);
    syncVideoRate(prefs);
  };

  if (typeof ns.subscribeApply === 'function') {
    ns.subscribeApply(function (prefs) {
      _locked = !!prefs.reels2xLocked;
      if (_locked) _rate2xActive = true;
      ensureElements(prefs);
      syncVideoRate(prefs);
    });
  }
})(typeof window !== 'undefined' ? window : globalThis);
