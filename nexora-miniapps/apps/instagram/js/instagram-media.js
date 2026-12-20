/*
 * NEXORA Instagram v1.2.9 — Lightweight Media & Decoder Optimizer
 *
 * Eliminates 5+ Reel lag/hang/stalls on Android WebView:
 * - Zero O(N^2) querySelectorAll('video') inside IntersectionObserver callbacks.
 * - Never fights Instagram's MSE/blob preload state repeatedly during flings.
 * - Pauses off-screen videos cleanly & unobserves detached nodes (zero leaks).
 * - Skips image srcset/decoding scans on /reels/ entirely.
 */
(function (global) {
  'use strict';

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};
  var _videoObserver = null;
  var _observedVideos = typeof WeakSet !== 'undefined' ? new WeakSet() : null;
  var _trackedCount = 0;
  var _lastImgCount = -1;
  var _lastImgPath = '';

  function detectDeviceProfile() {
    var nav = global.navigator || {};
    var conn = nav.connection || nav.mozConnection || nav.webkitConnection || null;
    var effectiveType = conn && conn.effectiveType ? String(conn.effectiveType) : '4g';
    var downlink = (conn && typeof conn.downlink === 'number' && isFinite(conn.downlink)) ? conn.downlink : 10;
    var saveData = !!(conn && conn.saveData);
    var mem = (typeof nav.deviceMemory === 'number' && isFinite(nav.deviceMemory)) ? nav.deviceMemory : 4;
    var cores = (typeof nav.hardwareConcurrency === 'number' && isFinite(nav.hardwareConcurrency)) ? nav.hardwareConcurrency : 4;

    var recommended = 'high';
    if (saveData || effectiveType === 'slow-2g' || effectiveType === '2g' || downlink < 1.5 || mem <= 2 || cores <= 4) {
      recommended = 'low';
    } else if (effectiveType === '3g' || downlink < 5 || mem <= 4) {
      recommended = 'medium';
    }

    return {
      effectiveType: effectiveType,
      downlink: downlink,
      saveData: saveData,
      deviceMemory: mem,
      hardwareConcurrency: cores,
      recommended: recommended
    };
  }

  function resolveMediaQuality(prefs) {
    var mode = (prefs && prefs.mediaQuality) || 'auto';
    if (mode === 'auto') {
      return detectDeviceProfile().recommended;
    }
    return mode;
  }

  function maxWidthForTier(tier) {
    if (tier === 'low') return 480;
    if (tier === 'medium') return 720;
    if (tier === 'high') return 1080;
    return 0; // max / uncapped
  }

  function isReelsPath() {
    return !!(global.location && String(global.location.pathname || '').indexOf('/reel') === 0);
  }

  function ensureVideoObserver() {
    if (_videoObserver || typeof global.IntersectionObserver !== 'function') return;
    _videoObserver = new global.IntersectionObserver(function (entries) {
      for (var i = 0; i < entries.length; i++) {
        var entry = entries[i];
        var v = entry.target;
        if (!v) continue;
        // Release detached video nodes immediately so references never leak across 5+ Reels.
        if (!v.isConnected) {
          try { _videoObserver.unobserve(v); } catch (_) {}
          if (_trackedCount > 0) _trackedCount--;
          continue;
        }
        if (entry.intersectionRatio === 0) {
          try {
            if (!v.paused) v.pause();
          } catch (_) {}
          // Drop any active ratechange listener from far off-screen videos.
          if (v.__nxRateListener) {
            try { v.removeEventListener('ratechange', v.__nxRateListener); } catch (_) {}
            v.__nxRateListener = null;
          }
        }
      }
    }, { threshold: [0, 0.25] });
  }

  function applyMediaTweaks(prefs) {
    var doc = global.document;
    if (!doc) return;
    var tier = resolveMediaQuality(prefs);
    var onReels = isReelsPath();

    // 1. Register new videos once (no repeated preload mutations fighting MSE/blob).
    ensureVideoObserver();
    var videos = doc.getElementsByTagName ? doc.getElementsByTagName('video') : doc.querySelectorAll('video');
    for (var i = 0; i < videos.length; i++) {
      var v = videos[i];
      if (!v.hasAttribute('playsinline')) v.setAttribute('playsinline', '');
      if (tier === 'low' && v.preload === 'auto' && v.paused) {
        v.preload = 'metadata';
      }
      if (_videoObserver && _observedVideos && !_observedVideos.has(v)) {
        _observedVideos.add(v);
        _videoObserver.observe(v);
        _trackedCount++;
      }
    }

    // 2. Skip image scans completely on Reels pages to keep scrolling smooth.
    if (onReels) return;
    var maxW = maxWidthForTier(tier);
    if (maxW > 0) {
      var path = global.location ? String(global.location.pathname || '') : '';
      var imgs = doc.getElementsByTagName ? doc.getElementsByTagName('img') : doc.querySelectorAll('img');
      if (imgs.length !== _lastImgCount || path !== _lastImgPath) {
        _lastImgCount = imgs.length;
        _lastImgPath = path;
        for (var j = 0; j < imgs.length; j++) {
          var img = imgs[j];
          if (!img.decoding) img.decoding = 'async';
          if (!img.loading) img.loading = 'lazy';
          if (img.srcset && img.getAttribute('data-nx-sized') !== tier) {
            img.sizes = maxW + 'px';
            img.setAttribute('data-nx-sized', tier);
          }
        }
      }
    }
  }

  ns.detectDeviceProfile = detectDeviceProfile;
  ns.resolveMediaQuality = resolveMediaQuality;
  ns.applyMediaTweaks = applyMediaTweaks;

  if (typeof ns.subscribeApply === 'function') {
    ns.subscribeApply(function (prefs) {
      applyMediaTweaks(prefs);
    });
  }
})(typeof window !== 'undefined' ? window : globalThis);
