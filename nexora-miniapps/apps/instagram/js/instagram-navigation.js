/*
 * NEXORA Instagram Customization — Navigation, Reels/Stories Visibility & Following Shortcut
 */
(function (global) {
  'use strict';

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};

  function initScrollRestoration() {
    if (global.__nexoraIgScrollInit) return;
    global.__nexoraIgScrollInit = true;
    try {
      if (global.history && 'scrollRestoration' in global.history) {
        global.history.scrollRestoration = 'auto';
      }
    } catch (_) {}

    var scrollMap = Object.create(null);
    function routeKey() {
      return global.location ? (global.location.pathname + global.location.search) : '/';
    }
    function saveScroll() {
      try {
        scrollMap[routeKey()] = global.scrollY || (global.document && global.document.documentElement.scrollTop) || 0;
      } catch (_) {}
    }

    if (global.history && typeof global.history.pushState === 'function') {
      var origPush = global.history.pushState;
      global.history.pushState = function () {
        saveScroll();
        return origPush.apply(this, arguments);
      };
    }

    if (typeof global.addEventListener === 'function') {
      global.addEventListener('popstate', function () {
        var targetY = scrollMap[routeKey()];
        if (typeof targetY === 'number' && targetY > 0) {
          setTimeout(function () {
            try { global.scrollTo({ top: targetY, behavior: 'instant' }); } catch (_) {}
          }, 60);
        }
        if (typeof ns.applyAll === 'function') ns.applyAll();
      });
    }
  }

  function safeQueryFirst(selectors, root) {
    var doc = root || global.document;
    if (!doc) return null;
    for (var i = 0; i < selectors.length; i++) {
      try {
        var el = doc.querySelector(selectors[i]);
        if (el) return el;
      } catch (_) {}
    }
    return null;
  }

  function applyReelsVisibility(prefs, root) {
    var doc = root || global.document;
    if (!doc) return { matched: false };
    var prev = doc.querySelectorAll('[data-nx-reels-hidden="1"]');
    for (var i = 0; i < prev.length; i++) {
      if (prefs.showReelsTab || (ns.isAuthOrSecurityContext && ns.isAuthOrSecurityContext(doc))) {
        prev[i].removeAttribute('data-nx-reels-hidden');
      }
    }
    if (prefs.showReelsTab) return { matched: true };
    if (ns.isAuthOrSecurityContext && ns.isAuthOrSecurityContext(doc)) {
      return { matched: false };
    }

    var target = safeQueryFirst(ns.SELECTORS.reelsNav, doc);
    if (!target) return { matched: false };
    // Never hide an entire <nav> container or profile content.
    if (target.tagName === 'NAV' || target.getAttribute('role') === 'navigation') {
      return { matched: false };
    }
    target.setAttribute('data-nx-reels-hidden', '1');
    return { matched: true };
  }

  function applyStoriesVisibility(prefs, root) {
    var doc = root || global.document;
    if (!doc) return { matched: false };
    var prev = doc.querySelectorAll('[data-nx-stories-hidden="1"]');
    for (var i = 0; i < prev.length; i++) {
      if (prefs.showStories || (ns.isAuthOrSecurityContext && ns.isAuthOrSecurityContext(doc))) {
        prev[i].removeAttribute('data-nx-stories-hidden');
      }
    }
    if (prefs.showStories) return { matched: true };
    if (ns.isAuthOrSecurityContext && ns.isAuthOrSecurityContext(doc)) {
      return { matched: false };
    }

    // Only apply on home feed routes; never hide profile grids or highlights.
    var path = global.location ? global.location.pathname : '/';
    if (path !== '/' && path !== '') return { matched: false };

    var tray = safeQueryFirst(ns.SELECTORS.storiesTray, doc);
    if (!tray) return { matched: false };
    // Guard: ensure it is not an <article> feed post container.
    if (tray.closest && tray.closest('article')) return { matched: false };
    tray.setAttribute('data-nx-stories-hidden', '1');
    return { matched: true };
  }

  function openFollowingFeed() {
    try {
      // Instagram Web's supported Following feed URL parameter.
      var target = 'https://www.instagram.com/?variant=following';
      if (global.location) {
        global.location.assign(target);
        return { ok: true, url: target };
      }
    } catch (_) {}
    return {
      ok: false,
      message: 'Official Following feed could not be opened automatically. On Instagram Home, tap the Instagram logo at the top and choose "Following".'
    };
  }

  function openHomeFeed() {
    try {
      var target = 'https://www.instagram.com/';
      if (global.location) {
        global.location.assign(target);
        return { ok: true, url: target };
      }
    } catch (_) {}
    return { ok: false, message: 'Could not navigate to Instagram Home feed.' };
  }

  ns.applyReelsVisibility = applyReelsVisibility;
  ns.applyStoriesVisibility = applyStoriesVisibility;
  ns.openFollowingFeed = openFollowingFeed;
  ns.openHomeFeed = openHomeFeed;

  if (typeof ns.subscribeApply === 'function') {
    ns.subscribeApply(function (prefs) {
      applyReelsVisibility(prefs);
      applyStoriesVisibility(prefs);
    });
  }

  initScrollRestoration();
})(typeof window !== 'undefined' ? window : globalThis);
