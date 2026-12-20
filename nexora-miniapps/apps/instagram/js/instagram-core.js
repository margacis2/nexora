/*
 * NEXORA Instagram Customization — Core Runtime, Debounced Observer & Selectors
 */
(function (global) {
  'use strict';

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};

  // Centralized semantic selectors (avoid unstable obfuscated class names).
  ns.SELECTORS = {
    reelsNav: [
      'nav a[href="/reels/"]',
      'nav a[href^="/reels"]',
      'a[role="link"][href="/reels/"]',
      '[role="navigation"] a[aria-label*="Reels" i]',
      '[role="navigation"] [aria-label="Reels" i]'
    ],
    storiesTray: [
      'div[role="menu"] + div ul',
      'section main div[role="presentation"] ul',
      'div[aria-label*="Stories" i]',
      'div[data-pagelet="story_tray"]'
    ],
    commentDialog: [
      'div[role="dialog"]',
      'section[role="dialog"]'
    ]
  };

  var _listeners = [];
  var _observer = null;
  var _debounceTimer = null;
  var _prefs = null;

  ns.getPrefs = function () {
    if (!_prefs) _prefs = ns.loadPrefs();
    return _prefs;
  };

  ns.updatePrefs = function (patch) {
    var current = ns.getPrefs();
    var merged = {};
    for (var k in current) merged[k] = current[k];
    for (var p in patch) merged[p] = patch[p];
    _prefs = ns.savePrefs(merged);
    ns.applyAll();
    return _prefs;
  };

  ns.resetAllPrefs = function () {
    _prefs = ns.resetPrefs();
    ns.applyAll();
    return _prefs;
  };

  ns.subscribeApply = function (fn) {
    if (typeof fn === 'function' && _listeners.indexOf(fn) === -1) {
      _listeners.push(fn);
    }
  };

  ns.isAuthOrSecurityContext = function (doc, loc) {
    var d = doc || global.document;
    var l = loc || global.location;
    if (l) {
      var host = String(l.hostname || '').toLowerCase();
      var path = String(l.pathname || '').toLowerCase();
      if (host.indexOf('facebook.com') !== -1 ||
          host.indexOf('recaptcha.net') !== -1 ||
          host.indexOf('google.com') !== -1) {
        return true;
      }
      if (path.indexOf('/accounts/') === 0 ||
          path.indexOf('/challenge') === 0 ||
          path.indexOf('/consent') === 0) {
        return true;
      }
    }
    if (d && d.querySelector) {
      if (d.querySelector('input[type="password"], iframe[src*="recaptcha"]')) {
        return true;
      }
    }
    return false;
  };

  ns.applyAppearanceAttributes = function (prefs, doc) {
    var d = doc || global.document;
    if (!d || !d.documentElement) return;
    var root = d.documentElement;
    if (ns.isAuthOrSecurityContext(d)) {
      root.removeAttribute('data-nx-compact');
      root.removeAttribute('data-nx-large-text');
      root.removeAttribute('data-nx-reduce-clutter');
      root.removeAttribute('data-nx-hide-reels');
      root.removeAttribute('data-nx-hide-stories');
      root.removeAttribute('data-nx-appearance');
      return;
    }
    root.setAttribute('data-nx-compact', prefs.compactMode ? '1' : '0');
    root.setAttribute('data-nx-large-text', prefs.largeText ? '1' : '0');
    root.setAttribute('data-nx-reduce-clutter', prefs.reduceClutter ? '1' : '0');
    root.setAttribute('data-nx-hide-install', prefs.hideInstallPrompts ? '1' : '0');
    root.setAttribute('data-nx-hide-reels', prefs.showReelsTab ? '0' : '1');
    root.setAttribute('data-nx-hide-stories', prefs.showStories ? '0' : '1');
    root.setAttribute('data-nx-quality', prefs.mediaQuality || 'auto');
    if (prefs.appearance === 'dark' || prefs.appearance === 'light') {
      root.setAttribute('data-nx-appearance', prefs.appearance);
    } else {
      root.removeAttribute('data-nx-appearance');
    }
  };

  ns.applyAll = function () {
    var prefs = ns.getPrefs();
    ns.applyAppearanceAttributes(prefs);
    for (var i = 0; i < _listeners.length; i++) {
      try { _listeners[i](prefs); } catch (_) {}
    }
  };

  var _isScrolling = false;
  var _scrollTimer = null;
  var _lastApplyAt = 0;

  function scheduleApply() {
    if (_isScrolling) return;
    if (_debounceTimer) return;
    var onReels = !!(global.location && String(global.location.pathname || '').indexOf('/reel') === 0);
    var minGap = onReels ? 1200 : 520;
    var elapsed = Date.now() - _lastApplyAt;
    var delay = elapsed < minGap ? (minGap - elapsed) : (onReels ? 450 : 220);
    _debounceTimer = setTimeout(function () {
      _debounceTimer = null;
      if (_isScrolling) return;
      var run = function () {
        _lastApplyAt = Date.now();
        ns.applyAll();
      };
      if (typeof global.requestAnimationFrame === 'function') {
        global.requestAnimationFrame(run);
      } else {
        run();
      }
    }, delay);
  }

  ns.startObserver = function () {
    if (_observer || typeof MutationObserver === 'undefined' || !global.document) return;
    var target = global.document.body || global.document.documentElement;
    if (!target) return;
    _observer = new MutationObserver(function (mutations) {
      for (var i = 0; i < mutations.length; i++) {
        var t = mutations[i].target;
        if (!t) continue;
        if (t.tagName === 'VIDEO' || t.tagName === 'PROGRESS') continue;
        if (t.classList && String(t.className || '').indexOf('nx-ig-') !== -1) {
          continue;
        }
        scheduleApply();
        break;
      }
    });
    _observer.observe(target, { childList: true, subtree: true });
  };

  ns.stopObserver = function () {
    if (_debounceTimer) {
      clearTimeout(_debounceTimer);
      _debounceTimer = null;
    }
    if (_observer) {
      _observer.disconnect();
      _observer = null;
    }
  };

  ns.initCore = function () {
    if (global.__nexoraIgCoreInit) {
      ns.applyAll();
      return;
    }
    global.__nexoraIgCoreInit = true;
    if (global.addEventListener) {
      var markScrolling = function () {
        _isScrolling = true;
        if (_scrollTimer) clearTimeout(_scrollTimer);
        _scrollTimer = setTimeout(function () {
          _isScrolling = false;
        }, 260);
      };
      global.addEventListener('scroll', markScrolling, { passive: true, capture: true });
    }
    ns.applyAll();
    ns.startObserver();
  };
})(typeof window !== 'undefined' ? window : globalThis);
