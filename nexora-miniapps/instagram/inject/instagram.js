/*
 * NEXORA Instagram Webapp History & Scroll Helper
 *
 * Strictly limited to smooth popstate/scroll-restoration behavior.
 * Does NOT intercept credentials, scrape data, or call private APIs.
 */
(function () {
  if (window.__nexoraIgHistoryInit) return;
  window.__nexoraIgHistoryInit = true;

  try {
    if ('scrollRestoration' in window.history) {
      window.history.scrollRestoration = 'auto';
    }
  } catch (_) {}

  var scrollMap = Object.create(null);
  function routeKey() {
    return window.location.pathname + window.location.search;
  }

  function saveScroll() {
    try {
      scrollMap[routeKey()] = window.scrollY || document.documentElement.scrollTop || 0;
    } catch (_) {}
  }

  var origPushState = window.history.pushState;
  if (typeof origPushState === 'function') {
    window.history.pushState = function () {
      saveScroll();
      return origPushState.apply(this, arguments);
    };
  }

  window.addEventListener('popstate', function () {
    var targetY = scrollMap[routeKey()];
    if (typeof targetY === 'number' && targetY > 0) {
      requestAnimationFrame(function () {
        setTimeout(function () {
          window.scrollTo({ top: targetY, behavior: 'instant' });
        }, 60);
      });
    }
  });
})();
