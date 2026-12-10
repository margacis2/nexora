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
})();
