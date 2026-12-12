/*
 * NEXORA Instagram Customization — Experimental Simultaneous Reel & Comments Layout
 *
 * Keeps the active Reel video visible and playing while Instagram's real
 * comment dialog scrolls independently in a split/stacked pane.
 * Never duplicates comments or removes Instagram's native controls.
 */
(function (global) {
  'use strict';

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};
  var _barEl = null;
  var _compactSplit = true;

  function findCommentDialog(doc) {
    var d = doc || global.document;
    if (!d) return null;
    var dialogs = d.querySelectorAll('div[role="dialog"], section[role="dialog"]');
    for (var i = 0; i < dialogs.length; i++) {
      var el = dialogs[i];
      if (el.classList && el.classList.contains('nx-ig-backdrop')) continue;
      if (el.querySelector('ul, form textarea, input[placeholder*="comment" i], [aria-label*="comment" i]')) {
        return el;
      }
    }
    return null;
  }

  function removeBar() {
    if (_barEl && _barEl.parentNode) {
      _barEl.parentNode.removeChild(_barEl);
    }
    _barEl = null;
  }

  function applyCommentsLayout(prefs, root) {
    var doc = root || global.document;
    if (!doc || !doc.documentElement) return { active: false, reason: 'no_dom' };
    var rootEl = doc.documentElement;

    if (!prefs.commentsSplitLayout) {
      rootEl.classList.remove('nx-ig-split-active');
      removeBar();
      return { active: false, reason: 'disabled' };
    }

    var dialog = findCommentDialog(doc);
    var hasVideo = !!doc.querySelector('video');
    if (!dialog || !hasVideo) {
      rootEl.classList.remove('nx-ig-split-active');
      removeBar();
      return { active: false, reason: 'no_active_reel_and_comments' };
    }

    rootEl.classList.add('nx-ig-split-active');
    if (!_barEl && doc.body) {
      _barEl = doc.createElement('div');
      _barEl.className = 'nx-ig-split-bar';

      var modeBtn = doc.createElement('button');
      modeBtn.type = 'button';
      modeBtn.textContent = _compactSplit ? 'Compact Split' : 'Full Comments';
      modeBtn.onclick = function () {
        _compactSplit = !_compactSplit;
        if (_compactSplit) {
          rootEl.classList.add('nx-ig-split-active');
          modeBtn.textContent = 'Compact Split';
        } else {
          rootEl.classList.remove('nx-ig-split-active');
          modeBtn.textContent = 'Restore Split';
        }
      };

      var closeBtn = doc.createElement('button');
      closeBtn.type = 'button';
      closeBtn.textContent = 'Close Split';
      closeBtn.onclick = function () {
        ns.updatePrefs({ commentsSplitLayout: false });
      };

      _barEl.appendChild(modeBtn);
      _barEl.appendChild(closeBtn);
      doc.body.appendChild(_barEl);
    }

    return { active: true, reason: 'ok' };
  }

  ns.applyCommentsLayout = applyCommentsLayout;
  ns.cleanupCommentsLayout = function () {
    if (global.document && global.document.documentElement) {
      global.document.documentElement.classList.remove('nx-ig-split-active');
    }
    removeBar();
  };

  if (typeof ns.subscribeApply === 'function') {
    ns.subscribeApply(function (prefs) {
      applyCommentsLayout(prefs);
    });
  }
})(typeof window !== 'undefined' ? window : globalThis);
