/*
 * NEXORA Instagram Customization — Floating Settings Button & Responsive Panel
 */
(function (global) {
  'use strict';

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};
  var _fab = null;
  var _backdrop = null;
  var _noticeEl = null;

  function toggleRow(labelText, subText, checked, onChange) {
    var doc = global.document;
    var row = doc.createElement('label');
    row.className = 'nx-ig-row';
    row.style.display = 'flex';
    row.style.alignItems = 'center';
    row.style.justifyContent = 'space-between';
    row.style.gap = '12px';
    row.style.padding = '8px 0';
    row.style.fontSize = '14px';

    var left = doc.createElement('span');
    left.style.flex = '1';
    left.textContent = labelText;
    if (subText) {
      var sm = doc.createElement('small');
      sm.style.display = 'block';
      sm.style.fontSize = '11px';
      sm.style.color = '#9ca3af';
      sm.style.marginTop = '2px';
      sm.textContent = subText;
      left.appendChild(sm);
    }

    var input = doc.createElement('input');
    input.type = 'checkbox';
    input.style.width = '18px';
    input.style.height = '18px';
    input.style.accentColor = '#7c3aed';
    input.checked = !!checked;
    input.onchange = function () { onChange(!!input.checked); };

    row.appendChild(left);
    row.appendChild(input);
    return row;
  }

  function selectRow(labelText, options, value, onChange) {
    var doc = global.document;
    var row = doc.createElement('div');
    row.className = 'nx-ig-row';
    row.style.display = 'flex';
    row.style.alignItems = 'center';
    row.style.justifyContent = 'space-between';
    row.style.gap = '12px';
    row.style.padding = '8px 0';
    row.style.fontSize = '14px';

    var left = doc.createElement('span');
    left.textContent = labelText;

    var sel = doc.createElement('select');
    sel.className = 'nx-ig-select';
    sel.style.background = '#1b2134';
    sel.style.color = '#f4f6fb';
    sel.style.border = '1px solid rgba(255,255,255,0.2)';
    sel.style.borderRadius = '8px';
    sel.style.padding = '6px 10px';
    sel.style.fontSize = '13px';
    for (var i = 0; i < options.length; i++) {
      var opt = doc.createElement('option');
      opt.value = options[i].value;
      opt.textContent = options[i].label;
      if (options[i].value === value) opt.selected = true;
      sel.appendChild(opt);
    }
    sel.onchange = function () { onChange(sel.value); };

    row.appendChild(left);
    row.appendChild(sel);
    return row;
  }

  function styleBtn(btn, variant) {
    btn.style.width = '100%';
    btn.style.padding = '11px 14px';
    btn.style.borderRadius = '12px';
    btn.style.border = 'none';
    btn.style.fontWeight = '700';
    btn.style.fontSize = '13px';
    btn.style.cursor = 'pointer';
    btn.style.marginTop = '8px';
    btn.style.display = 'block';
    if (variant === 'primary') {
      btn.style.background = 'linear-gradient(135deg, #4f46e5, #06b6d4)';
      btn.style.color = '#ffffff';
    } else if (variant === 'danger') {
      btn.style.background = 'rgba(239, 68, 68, 0.22)';
      btn.style.color = '#fca5a5';
    } else {
      btn.style.background = '#1f263b';
      btn.style.color = '#f4f6fb';
    }
  }

  function styleSection(sec, titleEl) {
    sec.style.marginTop = '12px';
    sec.style.paddingTop = '12px';
    sec.style.borderTop = '1px solid rgba(255,255,255,0.12)';
    titleEl.style.fontSize = '11px';
    titleEl.style.fontWeight = '700';
    titleEl.style.letterSpacing = '0.06em';
    titleEl.style.textTransform = 'uppercase';
    titleEl.style.color = '#a9b4ce';
    titleEl.style.marginBottom = '6px';
  }

  function renderPanelBody(panel) {
    var doc = global.document;
    var prefs = ns.getPrefs();
    while (panel.firstChild) {
      panel.removeChild(panel.firstChild);
    }

    var head = doc.createElement('div');
    head.className = 'nx-ig-panel-head';
    head.style.display = 'flex';
    head.style.alignItems = 'center';
    head.style.justifyContent = 'space-between';
    head.style.gap = '8px';
    head.style.marginBottom = '8px';
    var title = doc.createElement('h2');
    title.className = 'nx-ig-panel-title';
    title.style.fontSize = '16px';
    title.style.fontWeight = '700';
    title.style.margin = '0';
    title.textContent = 'NEXORA Instagram Controls';
    var close = doc.createElement('button');
    close.type = 'button';
    close.className = 'nx-ig-close-btn';
    close.style.border = 'none';
    close.style.background = '#262e45';
    close.style.color = '#ffffff';
    close.style.borderRadius = '999px';
    close.style.padding = '6px 14px';
    close.style.fontSize = '13px';
    close.style.fontWeight = '600';
    close.textContent = 'Close';
    close.onclick = function () {
      _backdrop.classList.remove('open');
      _backdrop.style.display = 'none';
    };
    head.appendChild(title);
    head.appendChild(close);
    panel.appendChild(head);

    _noticeEl = doc.createElement('div');
    _noticeEl.className = 'nx-ig-notice';
    _noticeEl.style.display = 'none';
    panel.appendChild(_noticeEl);

    // Feed & Navigation
    var secFeed = doc.createElement('div');
    secFeed.className = 'nx-ig-section';
    var tFeed = doc.createElement('div');
    tFeed.className = 'nx-ig-section-title';
    tFeed.textContent = 'Feed & Navigation';
    styleSection(secFeed, tFeed);
    secFeed.appendChild(tFeed);
    secFeed.appendChild(toggleRow('Show Reels tab', 'Hide/restore Reels nav entry', prefs.showReelsTab, function (v) {
      ns.updatePrefs({ showReelsTab: v });
    }));
    secFeed.appendChild(toggleRow('Show Stories', 'Hide/restore Home Stories tray', prefs.showStories, function (v) {
      ns.updatePrefs({ showStories: v });
    }));
    if (prefs.showFollowingShortcut) {
      var folBtn = doc.createElement('button');
      folBtn.type = 'button';
      folBtn.className = 'nx-ig-btn';
      folBtn.textContent = 'Open Official Following Feed';
      styleBtn(folBtn, 'primary');
      folBtn.onclick = function () {
        var res = ns.openFollowingFeed();
        if (!res.ok && _noticeEl) {
          _noticeEl.textContent = res.message;
          _noticeEl.style.display = 'block';
        } else {
          _backdrop.classList.remove('open');
          _backdrop.style.display = 'none';
        }
      };
      secFeed.appendChild(folBtn);

      var homeBtn = doc.createElement('button');
      homeBtn.type = 'button';
      homeBtn.className = 'nx-ig-btn secondary';
      homeBtn.textContent = 'Return to Home Feed';
      styleBtn(homeBtn, 'secondary');
      homeBtn.onclick = function () {
        var res = ns.openHomeFeed();
        if (!res.ok && _noticeEl) {
          _noticeEl.textContent = res.message;
          _noticeEl.style.display = 'block';
        } else {
          _backdrop.classList.remove('open');
          _backdrop.style.display = 'none';
        }
      };
      secFeed.appendChild(homeBtn);
    }
    panel.appendChild(secFeed);

    // Reels & Comments (Experimental)
    var secReels = doc.createElement('div');
    secReels.className = 'nx-ig-section';
    var tReels = doc.createElement('div');
    tReels.className = 'nx-ig-section-title';
    tReels.textContent = 'Reels & Comments (Experimental)';
    styleSection(secReels, tReels);
    secReels.appendChild(tReels);
    secReels.appendChild(toggleRow(
      'Reels 2x speed gestures',
      'Double-tap corner or hold+drag down/up',
      prefs.reelsSpeedGestures,
      function (v) { ns.updatePrefs({ reelsSpeedGestures: v }); }
    ));
    var speedBtn = doc.createElement('button');
    speedBtn.type = 'button';
    speedBtn.className = 'nx-ig-btn secondary';
    speedBtn.textContent = prefs.reels2xLocked
      ? '2x Speed: LOCKED (Tap to restore 1x)'
      : 'Manual 2x Speed Toggle (Fallback)';
    styleBtn(speedBtn, 'secondary');
    speedBtn.onclick = function () {
      var res = ns.toggleManual2xSpeed ? ns.toggleManual2xSpeed() : { ok: false, message: 'Unavailable' };
      if (_noticeEl && res.message) {
        _noticeEl.textContent = res.message;
        _noticeEl.style.display = 'block';
      }
      speedBtn.textContent = ns.getPrefs().reels2xLocked
        ? '2x Speed: LOCKED (Tap to restore 1x)'
        : 'Manual 2x Speed Toggle (Fallback)';
    };
    secReels.appendChild(speedBtn);
    secReels.appendChild(selectRow(
      'Gesture corner',
      [
        { value: 'top-right', label: 'Top Right' },
        { value: 'top-left', label: 'Top Left' },
        { value: 'bottom-right', label: 'Bottom Right' },
        { value: 'bottom-left', label: 'Bottom Left' }
      ],
      prefs.gestureCorner,
      function (v) { ns.updatePrefs({ gestureCorner: v }); }
    ));
    secReels.appendChild(toggleRow(
      'Show video and comments together',
      'Split layout while Reel plays (best-effort)',
      prefs.commentsSplitLayout,
      function (v) {
        var res = ns.applyCommentsLayout(ns.updatePrefs({ commentsSplitLayout: v }));
        if (v && !res.active && _noticeEl) {
          _noticeEl.textContent = 'Open a Reel and tap Comments first; split layout activates automatically when both video and comments dialog are present.';
          _noticeEl.style.display = 'block';
        }
      }
    ));
    panel.appendChild(secReels);

    // Appearance & Controls
    var secUi = doc.createElement('div');
    secUi.className = 'nx-ig-section';
    var tUi = doc.createElement('div');
    tUi.className = 'nx-ig-section-title';
    tUi.textContent = 'Appearance & Controls';
    styleSection(secUi, tUi);
    secUi.appendChild(tUi);
    secUi.appendChild(toggleRow('Compact interface', null, prefs.compactMode, function (v) {
      ns.updatePrefs({ compactMode: v });
    }));
    secUi.appendChild(toggleRow('Larger text', null, prefs.largeText, function (v) {
      ns.updatePrefs({ largeText: v });
    }));
    secUi.appendChild(toggleRow('Reduced visual clutter', null, prefs.reduceClutter, function (v) {
      ns.updatePrefs({ reduceClutter: v });
    }));
    secUi.appendChild(toggleRow('Hide install-app prompts', null, prefs.hideInstallPrompts, function (v) {
      ns.updatePrefs({ hideInstallPrompts: v });
    }));
    secUi.appendChild(selectRow(
      'Appearance',
      [
        { value: 'auto', label: 'Follow NEXORA' },
        { value: 'dark', label: 'Dark' },
        { value: 'light', label: 'Light' }
      ],
      prefs.appearance,
      function (v) { ns.updatePrefs({ appearance: v }); }
    ));
    secUi.appendChild(selectRow(
      'Floating button position',
      [
        { value: 'bottom-right', label: 'Bottom Right' },
        { value: 'bottom-left', label: 'Bottom Left' },
        { value: 'top-right', label: 'Top Right' },
        { value: 'top-left', label: 'Top Left' }
      ],
      prefs.controlPosition,
      function (v) { ns.updatePrefs({ controlPosition: v, dragX: null, dragY: null }); }
    ));

    var resetBtn = doc.createElement('button');
    resetBtn.type = 'button';
    resetBtn.className = 'nx-ig-btn danger';
    resetBtn.textContent = 'Reset Customization';
    styleBtn(resetBtn, 'danger');
    resetBtn.onclick = function () {
      ns.resetAllPrefs();
      renderPanelBody(panel);
    };
    secUi.appendChild(resetBtn);
    panel.appendChild(secUi);
  }

  var _dragging = false;
  var _didDrag = false;
  var _dragStartX = 0;
  var _dragStartY = 0;
  var _fabStartLeft = 0;
  var _fabStartTop = 0;

  var _lastOpenAt = 0;

  function openNxPanel() {
    var now = Date.now();
    if (now - _lastOpenAt < 250) return;
    _lastOpenAt = now;
    if (!_backdrop) return;
    _backdrop.style.display = 'flex';
    _backdrop.style.opacity = '1';
    _backdrop.style.pointerEvents = 'auto';
    _backdrop.classList.add('open');
    try {
      renderPanelBody(_backdrop.firstChild);
    } catch (err) {
      var p = _backdrop.firstChild;
      if (p) {
        p.textContent = 'NX Panel Error: ' + (err && err.message ? err.message : String(err));
      }
    }
  }

  function applyFabPosition(prefs) {
    if (!_fab) return;
    if (typeof prefs.dragX === 'number' && typeof prefs.dragY === 'number') {
      _fab.removeAttribute('data-pos');
      _fab.style.left = prefs.dragX + 'px';
      _fab.style.top = prefs.dragY + 'px';
      _fab.style.right = 'auto';
      _fab.style.bottom = 'auto';
    } else {
      var pos = prefs.controlPosition || 'bottom-right';
      _fab.setAttribute('data-pos', pos);
      _fab.style.left = (pos === 'bottom-left' || pos === 'top-left') ? '12px' : 'auto';
      _fab.style.right = (pos === 'bottom-right' || pos === 'top-right') ? '12px' : 'auto';
      _fab.style.top = (pos === 'top-left' || pos === 'top-right') ? '56px' : 'auto';
      _fab.style.bottom = (pos === 'bottom-left' || pos === 'bottom-right') ? '68px' : 'auto';
    }
  }

  function ensurePanelUi(prefs) {
    var doc = global.document;
    if (!doc || !doc.body) return;
    if (!_fab || !_fab.isConnected) {
      _fab = doc.createElement('button');
      _fab.type = 'button';
      _fab.id = 'nx-ig-fab';
      _fab.className = 'nx-ig-fab';
      _fab.setAttribute('aria-label', 'NEXORA Instagram Settings');
      _fab.textContent = 'NX';
      // Inline baseline styles so NX button stays visible even if page CSP blocks <style>.
      _fab.style.position = 'fixed';
      _fab.style.zIndex = '2147483640';
      _fab.style.width = '42px';
      _fab.style.height = '42px';
      _fab.style.borderRadius = '999px';
      _fab.style.border = '1px solid rgba(255,255,255,0.28)';
      _fab.style.background = 'linear-gradient(135deg, #4f46e5, #7c3aed)';
      _fab.style.color = '#ffffff';
      _fab.style.font = '700 13px/1 system-ui, sans-serif';
      _fab.style.display = 'flex';
      _fab.style.alignItems = 'center';
      _fab.style.justifyContent = 'center';
      _fab.style.boxShadow = '0 6px 18px rgba(0,0,0,0.45)';
      _fab.addEventListener('pointerdown', function (e) {
        if (e.stopPropagation) e.stopPropagation();
        _dragging = true;
        _didDrag = false;
        _dragStartX = e.clientX || 0;
        _dragStartY = e.clientY || 0;
        var rect = _fab.getBoundingClientRect();
        _fabStartLeft = rect.left;
        _fabStartTop = rect.top;
      });
      _fab.addEventListener('pointermove', function (e) {
        if (!_dragging) return;
        var dx = (e.clientX || 0) - _dragStartX;
        var dy = (e.clientY || 0) - _dragStartY;
        if (Math.abs(dx) > 6 || Math.abs(dy) > 6) {
          _didDrag = true;
          var maxW = (global.innerWidth || 360) - 48;
          var maxH = (global.innerHeight || 640) - 48;
          var nx = Math.max(6, Math.min(maxW, Math.round(_fabStartLeft + dx)));
          var ny = Math.max(6, Math.min(maxH, Math.round(_fabStartTop + dy)));
          _fab.removeAttribute('data-pos');
          _fab.style.left = nx + 'px';
          _fab.style.top = ny + 'px';
          _fab.style.right = 'auto';
          _fab.style.bottom = 'auto';
        }
      });
      _fab.addEventListener('pointerup', function (e) {
        if (e && e.stopPropagation) e.stopPropagation();
        var wasDrag = _didDrag;
        if (_dragging && wasDrag) {
          var rect = _fab.getBoundingClientRect();
          ns.updatePrefs({ dragX: Math.round(rect.left), dragY: Math.round(rect.top) });
        }
        _dragging = false;
        _didDrag = false;
        if (!wasDrag) {
          openNxPanel();
        }
      });
      _fab.addEventListener('pointercancel', function () { _dragging = false; _didDrag = false; });
      _fab.onclick = function (e) {
        if (e && e.stopPropagation) e.stopPropagation();
        if (e && e.preventDefault) e.preventDefault();
        openNxPanel();
      };
      doc.body.appendChild(_fab);
    }
    applyFabPosition(prefs);

    if (!_backdrop || !_backdrop.isConnected) {
      _backdrop = doc.createElement('div');
      _backdrop.id = 'nx-ig-backdrop';
      _backdrop.className = 'nx-ig-backdrop';
      _backdrop.setAttribute('role', 'dialog');
      _backdrop.setAttribute('aria-label', 'NEXORA Instagram Customization Panel');
      _backdrop.style.position = 'fixed';
      _backdrop.style.inset = '0';
      _backdrop.style.zIndex = '2147483646';
      _backdrop.style.background = 'rgba(5, 7, 14, 0.62)';
      _backdrop.style.display = 'none';
      _backdrop.style.alignItems = 'flex-end';
      _backdrop.style.justifyContent = 'center';

      var panel = doc.createElement('div');
      panel.className = 'nx-ig-panel';
      panel.style.width = '100%';
      panel.style.maxWidth = '460px';
      panel.style.maxHeight = '82dvh';
      panel.style.overflowY = 'auto';
      panel.style.background = '#141826';
      panel.style.color = '#f4f6fb';
      panel.style.borderTopLeftRadius = '20px';
      panel.style.borderTopRightRadius = '20px';
      panel.style.padding = '16px 16px 24px';
      panel.style.fontFamily = 'system-ui, -apple-system, sans-serif';
      panel.style.boxSizing = 'border-box';
      _backdrop.appendChild(panel);
      _backdrop.onclick = function (e) {
        if (e.target === _backdrop) {
          _backdrop.classList.remove('open');
          _backdrop.style.display = 'none';
        }
      };
      doc.body.appendChild(_backdrop);
    }
  }

  if (typeof ns.subscribeApply === 'function') {
    ns.subscribeApply(function (prefs) {
      ensurePanelUi(prefs);
    });
  }

  function bootstrap() {
    if (typeof ns.initCore === 'function') ns.initCore();
    if (typeof ns.initReels === 'function') ns.initReels();
    ensurePanelUi(ns.getPrefs());
    // Re-check after initial React hydration settles.
    setTimeout(function () {
      if (global.document && global.document.body && (!_fab || !_fab.isConnected)) {
        ensurePanelUi(ns.getPrefs());
      }
    }, 900);
  }

  if (global.document && global.document.readyState === 'loading') {
    global.document.addEventListener('DOMContentLoaded', bootstrap);
  } else if (global.document) {
    bootstrap();
  }
})(typeof window !== 'undefined' ? window : globalThis);
