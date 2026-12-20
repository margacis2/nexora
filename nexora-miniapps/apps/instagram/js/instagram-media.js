/*
 * NEXORA Instagram Customization — Network & Hardware-Aware Media Quality Optimizer
 *
 * - Provides Auto / Low / Medium / High / Max quality modes.
 * - Auto mode reads Network Information API (`navigator.connection`) + hardware
 *   (`deviceMemory`, `hardwareConcurrency`) to pick an appropriate tier.
 * - Reduces Reels scroll lag by pausing off-screen <video> elements and lowering
 *   background preload + image decode/srcset pressure.
 * - Honest scope: Instagram Web controls server-side ABR video bitrate.
 */
(function (global) {
  'use strict';

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};
  var _videoObserver = null;
  var _observedVideos = typeof WeakSet !== 'undefined' ? new WeakSet() : null;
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

  function ensureVideoObserver() {
    if (_videoObserver || typeof global.IntersectionObserver !== 'function') return;
    _videoObserver = new global.IntersectionObserver(function (entries) {
      var tier = resolveMediaQuality(ns.getPrefs());
      var allVideos = global.document ? global.document.querySelectorAll('video') : [];
      for (var i = 0; i < entries.length; i++) {
        var entry = entries[i];
        var v = entry.target;
        if (!v) continue;
        if (entry.intersectionRatio < 0.2) {
          // Off-screen video: pause, release GPU compositor layer, and drop preload.
          v.removeAttribute('data-nx-active-video');
          try {
            if (!v.paused) v.pause();
          } catch (_) {}
          v.preload = 'none';
        } else if (entry.intersectionRatio >= 0.5) {
          // Active Reel/video: promote to GPU compositor layer & preload next item only.
          v.setAttribute('data-nx-active-video', '1');
          v.preload = (tier === 'low') ? 'metadata' : 'auto';
          for (var k = 0; k < allVideos.length; k++) {
            if (allVideos[k] === v) {
              var next = allVideos[k + 1];
              if (next && next.preload === 'none') {
                next.preload = 'metadata';
              }
              break;
            }
          }
        } else {
          v.preload = (tier === 'low') ? 'none' : 'metadata';
        }
      }
    }, { threshold: [0, 0.2, 0.5] });
  }

  function applyMediaTweaks(prefs) {
    var doc = global.document;
    if (!doc) return;
    var tier = resolveMediaQuality(prefs);
    var maxW = maxWidthForTier(tier);

    // 1. Observe videos to prevent background multi-stream decode lag during Reel scrolling.
    ensureVideoObserver();
    var videos = doc.querySelectorAll('video');
    for (var i = 0; i < videos.length; i++) {
      var v = videos[i];
      v.setAttribute('playsinline', '');
      if (v.paused && v.getAttribute('data-nx-active-video') !== '1') {
        v.preload = (tier === 'low' || tier === 'medium') ? 'none' : 'metadata';
      }
      if (_videoObserver && _observedVideos && !_observedVideos.has(v)) {
        _observedVideos.add(v);
        _videoObserver.observe(v);
      }
    }

    // 2. Cap image decode / srcset selection width only when image count or route changed.
    if (maxW > 0) {
      var path = global.location ? String(global.location.pathname || '') : '';
      var imgs = doc.querySelectorAll('img');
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
