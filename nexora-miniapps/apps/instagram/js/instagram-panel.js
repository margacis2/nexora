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

    var left = doc.createElement('span');
    left.textContent = labelText;
    if (subText) {
      var sm = doc.createElement('small');
      sm.textContent = subText;
      left.appendChild(sm);
    }

    var input = doc.createElement('input');
    input.type = 'checkbox';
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

    var left = doc.createElement('span');
    left.textContent = labelText;

    var sel = doc.createElement('select');
    sel.className = 'nx-ig-select';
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

  function renderPanelBody(panel) {
    var doc = global.document;
    var prefs = ns.getPrefs();
    panel.innerHTML = '';

    var head = doc.createElement('div');
    head.className = 'nx-ig-panel-head';
    var title = doc.createElement('h2');
    title.className = 'nx-ig-panel-title';
    title.textContent = 'NEXORA Instagram Controls';
    var close = doc.createElement('button');
    close.type = 'button';
    close.className = 'nx-ig-close-btn';
    close.textContent = 'Close';
    close.onclick = function () { _backdrop.classList.remove('open'); };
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
      folBtn.onclick = function () {
        var res = ns.openFollowingFeed();
        if (!res.ok && _noticeEl) {
          _noticeEl.textContent = res.message;
          _noticeEl.style.display = 'block';
        } else {
          _backdrop.classList.remove('open');
        }
      };
      secFeed.appendChild(folBtn);

      var homeBtn = doc.createElement('button');
      homeBtn.type = 'button';
      homeBtn.className = 'nx-ig-btn secondary';
      homeBtn.textContent = 'Return to Home Feed';
      homeBtn.onclick = function () {
        var res = ns.openHomeFeed();
        if (!res.ok && _noticeEl) {
          _noticeEl.textContent = res.message;
          _noticeEl.style.display = 'block';
        } else {
          _backdrop.classList.remove('open');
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

  function applyFabPosition(prefs) {
    if (!_fab) return;
    if (typeof prefs.dragX === 'number' && typeof prefs.dragY === 'number') {
      _fab.removeAttribute('data-pos');
      _fab.style.left = prefs.dragX + 'px';
      _fab.style.top = prefs.dragY + 'px';
      _fab.style.right = 'auto';
      _fab.style.bottom = 'auto';
    } else {
      _fab.style.left = '';
      _fab.style.top = '';
      _fab.style.right = '';
      _fab.style.bottom = '';
      _fab.setAttribute('data-pos', prefs.controlPosition || 'bottom-right');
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
      _fab.addEventListener('pointerdown', function (e) {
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
      _fab.addEventListener('pointerup', function () {
        if (_dragging && _didDrag) {
          var rect = _fab.getBoundingClientRect();
          ns.updatePrefs({ dragX: Math.round(rect.left), dragY: Math.round(rect.top) });
        }
        _dragging = false;
      });
      _fab.addEventListener('pointercancel', function () { _dragging = false; });
      _fab.onclick = function () {
        if (_didDrag) {
          _didDrag = false;
          return;
        }
        if (!_backdrop) return;
        renderPanelBody(_backdrop.firstChild);
        _backdrop.classList.add('open');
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
      var panel = doc.createElement('div');
      panel.className = 'nx-ig-panel';
      _backdrop.appendChild(panel);
      _backdrop.onclick = function (e) {
        if (e.target === _backdrop) _backdrop.classList.remove('open');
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
  }

  if (global.document && global.document.readyState === 'loading') {
    global.document.addEventListener('DOMContentLoaded', bootstrap);
  } else if (global.document) {
    bootstrap();
  }
})(typeof window !== 'undefined' ? window : globalThis);
