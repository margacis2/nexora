/*
 * NEXORA Instagram v1.2.7 — 3-State Draggable Comment Bottom Sheet
 *
 * States:
 *   - 'collapsed' : ~56dvh bottom sheet (original post/Reel visible above)
 *   - 'expanded'  : ~92dvh expanded reading/composer sheet
 *   - 'closed'    : closes Instagram's real dialog and restores exact scrollY
 *
 * Features:
 *   - Smooth pointer-drag handle (drag up -> expand, drag down -> collapse/close)
 *   - Tap handle to toggle collapsed <-> expanded
 *   - Android soft-keyboard awareness via window.visualViewport
 *   - Independent comment list scrolling with saved feed scroll position
 *   - Zero duplicated or fake comments — enhances Instagram's real dialog only.
 */
(function (global) {
  'use strict';

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};
  var _handleBar = null;
  var _activeDialog = null;
  var _sheetState = 'collapsed'; // 'collapsed' | 'expanded' | 'closed'
  var _savedScrollY = 0;
  var _bodyScrollLocked = false;
  var _dragging = false;
  var _dragStartY = 0;
  var _dragStartHeightPx = 0;
  var _dragMoved = false;
  var _viewportBound = false;

  var COLLAPSED_VH = 56;
  var EXPANDED_VH = 92;

  function findCommentDialog(doc) {
    var d = doc || global.document;
    if (!d) return null;
    var dialogs = d.querySelectorAll('div[role="dialog"], section[role="dialog"]');
    for (var i = 0; i < dialogs.length; i++) {
      var el = dialogs[i];
      if (el.id === 'nx-ig-backdrop') continue;
      if (el.classList && el.classList.contains('nx-ig-backdrop')) continue;
      if (el.querySelector('ul, form textarea, input[placeholder*="comment" i], [aria-label*="comment" i], textarea[placeholder*="comment" i]')) {
        return el;
      }
    }
    return null;
  }

  function currentViewportHeight() {
    if (global.visualViewport && global.visualViewport.height > 0) {
      return global.visualViewport.height;
    }
    return global.innerHeight || 720;
  }

  function isKeyboardOpen() {
    if (!global.visualViewport || !global.innerHeight) return false;
    return (global.innerHeight - global.visualViewport.height) > 120;
  }

  function lockFeedScroll() {
    if (_bodyScrollLocked) return;
    var doc = global.document;
    if (!doc || !doc.documentElement) return;
    try {
      _savedScrollY = global.scrollY || doc.documentElement.scrollTop || 0;
    } catch (_) {
      _savedScrollY = 0;
    }
    _bodyScrollLocked = true;
    doc.documentElement.classList.add('nx-ig-split-active');
  }

  function unlockFeedScroll() {
    if (!_bodyScrollLocked) return;
    _bodyScrollLocked = false;
    var doc = global.document;
    if (doc && doc.documentElement) {
      doc.documentElement.classList.remove('nx-ig-split-active');
    }
    var restoreY = _savedScrollY;
    if (restoreY > 0 && typeof global.scrollTo === 'function') {
      setTimeout(function () {
        try { global.scrollTo({ top: restoreY, behavior: 'instant' }); } catch (_) {}
      }, 40);
    }
  }

  function applySheetGeometry(dialog, state, overridePx) {
    if (!dialog || !dialog.style) return;
    var vh = currentViewportHeight();
    var targetPx;
    if (typeof overridePx === 'number' && isFinite(overridePx)) {
      targetPx = Math.max(180, Math.min(vh * 0.96, overridePx));
    } else if (isKeyboardOpen()) {
      targetPx = Math.max(220, vh * 0.92);
    } else if (state === 'expanded') {
      targetPx = vh * (EXPANDED_VH / 100);
    } else {
      targetPx = vh * (COLLAPSED_VH / 100);
    }

    var topPx = Math.max(0, Math.round(vh - targetPx));
    dialog.style.setProperty('position', 'fixed', 'important');
    dialog.style.setProperty('left', '0px', 'important');
    dialog.style.setProperty('right', '0px', 'important');
    dialog.style.setProperty('bottom', '0px', 'important');
    dialog.style.setProperty('top', topPx + 'px', 'important');
    dialog.style.setProperty('height', Math.round(targetPx) + 'px', 'important');
    dialog.style.setProperty('max-height', Math.round(targetPx) + 'px', 'important');
    dialog.style.setProperty('overflow-y', 'auto', 'important');
    dialog.style.setProperty('border-top-left-radius', '20px', 'important');
    dialog.style.setProperty('border-top-right-radius', '20px', 'important');
    dialog.style.setProperty('overscroll-behavior', 'contain', 'important');
    dialog.style.setProperty('transition', _dragging ? 'none' : 'top 0.18s ease, height 0.18s ease', 'important');
    dialog.setAttribute('data-nx-sheet-state', state);

    if (_handleBar && _handleBar.style) {
      _handleBar.style.top = Math.max(0, topPx - 2) + 'px';
      _handleBar.style.transition = _dragging ? 'none' : 'top 0.18s ease';
    }
  }

  function clearSheetInlineStyles(dialog) {
    if (!dialog || !dialog.style) return;
    var props = [
      'position', 'left', 'right', 'bottom', 'top', 'height', 'max-height',
      'overflow-y', 'border-top-left-radius', 'border-top-right-radius',
      'overscroll-behavior', 'transition'
    ];
    for (var i = 0; i < props.length; i++) {
      dialog.style.removeProperty(props[i]);
    }
    dialog.removeAttribute('data-nx-sheet-state');
  }

  function closeRealDialog() {
    var d = _activeDialog;
    if (d) {
      var closeBtn = d.querySelector(
        '[aria-label="Close" i], [aria-label="Back" i], svg[aria-label="Close" i]'
      );
      if (closeBtn) {
        var clickable = closeBtn.closest ? (closeBtn.closest('button, [role="button"]') || closeBtn) : closeBtn;
        try { clickable.click(); return; } catch (_) {}
      }
    }
    try {
      if (global.history && global.history.length > 1) {
        global.history.back();
      }
    } catch (_) {}
  }

  // Pure state transition helper (exported for unit tests).
  function resolveSheetSnap(currentState, deltaY) {
    if (deltaY <= -60) return 'expanded';
    if (deltaY >= 110) {
      return currentState === 'expanded' ? 'collapsed' : 'closed';
    }
    if (deltaY >= 55 && currentState === 'expanded') return 'collapsed';
    return currentState;
  }

  function removeHandleBar() {
    if (_handleBar && _handleBar.parentNode) {
      _handleBar.parentNode.removeChild(_handleBar);
    }
    _handleBar = null;
  }

  function ensureHandleBar(doc) {
    if (_handleBar && _handleBar.isConnected) return _handleBar;
    var bar = doc.createElement('div');
    bar.id = 'nx-ig-sheet-handle';
    bar.className = 'nx-ig-sheet-handle';
    bar.setAttribute('role', 'slider');
    bar.setAttribute('aria-label', 'Resize comments sheet');

    var pill = doc.createElement('div');
    pill.className = 'nx-ig-sheet-pill';

    var actions = doc.createElement('div');
    actions.className = 'nx-ig-sheet-actions';

    var toggleBtn = doc.createElement('button');
    toggleBtn.type = 'button';
    toggleBtn.textContent = _sheetState === 'expanded' ? 'Half' : 'Full';
    toggleBtn.onclick = function (e) {
      if (e && e.stopPropagation) e.stopPropagation();
      _sheetState = _sheetState === 'expanded' ? 'collapsed' : 'expanded';
      toggleBtn.textContent = _sheetState === 'expanded' ? 'Half' : 'Full';
      applySheetGeometry(_activeDialog, _sheetState);
    };

    var closeBtn = doc.createElement('button');
    closeBtn.type = 'button';
    closeBtn.textContent = 'Close';
    closeBtn.onclick = function (e) {
      if (e && e.stopPropagation) e.stopPropagation();
      closeRealDialog();
    };

    actions.appendChild(toggleBtn);
    actions.appendChild(closeBtn);
    bar.appendChild(pill);
    bar.appendChild(actions);

    bar.addEventListener('pointerdown', function (e) {
      if (e.target && e.target.tagName === 'BUTTON') return;
      _dragging = true;
      _dragMoved = false;
      _dragStartY = e.clientY || 0;
      _dragStartHeightPx = _activeDialog ? _activeDialog.getBoundingClientRect().height : currentViewportHeight() * 0.56;
      try { bar.setPointerCapture(e.pointerId); } catch (_) {}
    });

    bar.addEventListener('pointermove', function (e) {
      if (!_dragging || !_activeDialog) return;
      var dy = (e.clientY || 0) - _dragStartY;
      if (Math.abs(dy) > 6) _dragMoved = true;
      applySheetGeometry(_activeDialog, _sheetState, _dragStartHeightPx - dy);
    });

    var endDrag = function (e) {
      if (!_dragging) return;
      _dragging = false;
      if (!_dragMoved) {
        _sheetState = _sheetState === 'expanded' ? 'collapsed' : 'expanded';
        toggleBtn.textContent = _sheetState === 'expanded' ? 'Half' : 'Full';
        applySheetGeometry(_activeDialog, _sheetState);
        return;
      }
      var dy = (e.clientY || _dragStartY) - _dragStartY;
      var next = resolveSheetSnap(_sheetState, dy);
      if (next === 'closed') {
        closeRealDialog();
      } else {
        _sheetState = next;
        toggleBtn.textContent = _sheetState === 'expanded' ? 'Half' : 'Full';
        applySheetGeometry(_activeDialog, _sheetState);
      }
    };
    bar.addEventListener('pointerup', endDrag);
    bar.addEventListener('pointercancel', endDrag);

    doc.body.appendChild(bar);
    _handleBar = bar;
    return bar;
  }

  function bindViewport() {
    if (_viewportBound || !global.visualViewport) return;
    _viewportBound = true;
    global.visualViewport.addEventListener('resize', function () {
      var doc = global.document;
      if (doc && doc.documentElement) {
        doc.documentElement.setAttribute('data-nx-kb', isKeyboardOpen() ? '1' : '0');
      }
      if (_activeDialog) {
        applySheetGeometry(_activeDialog, _sheetState);
      }
    });
  }

  function applyCommentsLayout(prefs, root) {
    var doc = root || global.document;
    if (!doc || !doc.documentElement) return { active: false, reason: 'no_dom' };
    bindViewport();

    var enabled = prefs && (prefs.commentSheetEnabled !== false || prefs.commentsSplitLayout);
    if (!enabled) {
      if (_activeDialog) clearSheetInlineStyles(_activeDialog);
      _activeDialog = null;
      removeHandleBar();
      unlockFeedScroll();
      return { active: false, reason: 'disabled' };
    }

    var dialog = findCommentDialog(doc);
    if (!dialog) {
      if (_activeDialog) clearSheetInlineStyles(_activeDialog);
      _activeDialog = null;
      removeHandleBar();
      unlockFeedScroll();
      return { active: false, reason: 'no_comment_dialog' };
    }

    if (dialog !== _activeDialog) {
      if (_activeDialog) clearSheetInlineStyles(_activeDialog);
      _activeDialog = dialog;
      _sheetState = 'collapsed';
      lockFeedScroll();
    }

    ensureHandleBar(doc);
    applySheetGeometry(dialog, _sheetState);
    return { active: true, state: _sheetState, reason: 'ok' };
  }

  ns.resolveSheetSnap = resolveSheetSnap;
  ns.applyCommentsLayout = applyCommentsLayout;
  ns.getCommentSheetState = function () { return _sheetState; };
  ns.cleanupCommentsLayout = function () {
    if (_activeDialog) clearSheetInlineStyles(_activeDialog);
    _activeDialog = null;
    removeHandleBar();
    unlockFeedScroll();
  };

  if (typeof ns.subscribeApply === 'function') {
    ns.subscribeApply(function (prefs) {
      applyCommentsLayout(prefs);
    });
  }
})(typeof window !== 'undefined' ? window : globalThis);
