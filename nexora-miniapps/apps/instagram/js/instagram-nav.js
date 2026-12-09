/**
 * NEXORA Instagram Web Navigation Helper
 *
 * Official web UX enhancer only: preserves scroll positions across SPA
 * history navigation (feed -> reel/post/comments/profile -> back) without
 * touching credentials, private APIs, or scraping data.
 */
(function () {
  'use strict';

  var scrollPositions = Object.create(null);

  function currentKey() {
    return window.location.pathname + window.location.search;
  }

  function saveScrollForCurrentRoute() {
    try {
      scrollPositions[currentKey()] = window.scrollY || window.pageYOffset || 0;
    } catch (_) {}
  }

  function restoreScrollForCurrentRoute() {
    try {
      var saved = scrollPositions[currentKey()];
      if (typeof saved === 'number' && saved > 0) {
        window.requestAnimationFrame(function () {
          window.scrollTo(0, saved);
        });
      }
    } catch (_) {}
  }

  // Record feed/profile scroll offset prior to SPA pushState/replaceState transitions.
  var origPushState = window.history.pushState;
  window.history.pushState = function () {
    saveScrollForCurrentRoute();
    return origPushState.apply(window.history, arguments);
  };

  window.addEventListener('popstate', function () {
    setTimeout(restoreScrollForCurrentRoute, 60);
  });

  // Prevent anchor clicks carrying custom app schemes from triggering store banners.
  document.addEventListener(
    'click',
    function (event) {
      var target = event.target;
      while (target && target.tagName !== 'A') {
        target = target.parentElement;
      }
      if (!target || !target.href) return;
      var href = target.href.toLowerCase();
      if (
        href.indexOf('intent:') === 0 ||
        href.indexOf('instagram:') === 0 ||
        href.indexOf('market:') === 0 ||
        href.indexOf('play.google.com/store/apps/details?id=com.instagram.android') !== -1
      ) {
        event.preventDefault();
        event.stopPropagation();
      }
    },
    true
  );
})();
