/*
 * NEXORA Instagram v1.2.7 — Continuous Explore Discovery Viewer
 *
 * Captures ONLY real `/p/<id>/` and `/reel/<id>/` links already present in
 * the user's own loaded Explore grid DOM (zero invented/mocked posts).
 * Adds a lightweight Prev / Next / Back to Explore bar so Explore posts and
 * Reels support continuous vertical discovery without losing grid scrollY.
 */
(function (global) {
  'use strict';

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};
  var QUEUE_KEY = 'nexora_ig_explore_queue_v1';
  var _barEl = null;
  var _clickBound = false;

  function normalizeItemHref(href) {
    if (!href) return null;
    try {
      var u = new global.URL(href, 'https://www.instagram.com');
      if (u.hostname.indexOf('instagram.com') === -1) return null;
      var p = u.pathname;
      if (/^\/(p|reel|reels)\/[A-Za-z0-9_-]+\/?/.test(p)) {
        return p.endsWith('/') ? p : (p + '/');
      }
    } catch (_) {}
    return null;
  }

  function isExploreRoute(pathname) {
    return String(pathname || '').indexOf('/explore') === 0;
  }

  function isItemRoute(pathname) {
    return /^\/(p|reel|reels)\/[A-Za-z0-9_-]+/.test(String(pathname || ''));
  }

  function loadQueue() {
    try {
      var raw = global.sessionStorage && global.sessionStorage.getItem(QUEUE_KEY);
      if (!raw) return null;
      var data = JSON.parse(raw);
      if (!data || !Array.isArray(data.items) || data.items.length === 0) return null;
      return data;
    } catch (_) {
      return null;
    }
  }

  function saveQueue(data) {
    try {
      if (global.sessionStorage) {
        global.sessionStorage.setItem(QUEUE_KEY, JSON.stringify(data));
      }
    } catch (_) {}
  }

  function captureExploreQueueFromDom(clickedHref) {
    var doc = global.document;
    if (!doc) return null;
    var anchors = doc.querySelectorAll('main a[href*="/p/"], main a[href*="/reel/"], main a[href*="/reels/"]');
    var seen = Object.create(null);
    var items = [];
    for (var i = 0; i < anchors.length && items.length < 60; i++) {
      var norm = normalizeItemHref(anchors[i].getAttribute('href'));
      if (norm && !seen[norm]) {
        seen[norm] = true;
        items.push(norm);
      }
    }
    if (items.length === 0) return null;
    var scrollY = 0;
    try {
      scrollY = global.scrollY || (doc.documentElement && doc.documentElement.scrollTop) || 0;
    } catch (_) {}
    var idx = clickedHref ? items.indexOf(clickedHref) : 0;
    if (idx < 0) idx = 0;
    var payload = {
      originPath: global.location ? (global.location.pathname + global.location.search) : '/explore/',
      scrollY: scrollY,
      index: idx,
      items: items,
      capturedAt: Date.now()
    };
    saveQueue(payload);
    return payload;
  }

  function removeBar() {
    if (_barEl && _barEl.parentNode) {
      _barEl.parentNode.removeChild(_barEl);
    }
    _barEl = null;
  }

  function navigateTo(path) {
    try {
      if (global.location) {
        global.location.assign('https://www.instagram.com' + path);
      }
    } catch (_) {}
  }

  function updateDiscoveryBar() {
    var doc = global.document;
    var loc = global.location;
    if (!doc || !doc.body || !loc) return;

    var curPath = normalizeItemHref(loc.pathname) || loc.pathname;
    if (isExploreRoute(loc.pathname)) {
      removeBar();
      return;
    }
    if (!isItemRoute(loc.pathname)) {
      removeBar();
      return;
    }

    var q = loadQueue();
    if (!q || !q.items || q.items.length < 2) {
      removeBar();
      return;
    }

    var idx = q.items.indexOf(curPath);
    if (idx >= 0) {
      q.index = idx;
      saveQueue(q);
    } else {
      removeBar();
      return;
    }

    if (!_barEl || !_barEl.isConnected) {
      _barEl = doc.createElement('div');
      _barEl.id = 'nx-ig-discovery-bar';
      _barEl.className = 'nx-ig-discovery-bar';
      doc.body.appendChild(_barEl);
    }
    _barEl.textContent = '';

    var backBtn = doc.createElement('button');
    backBtn.type = 'button';
    backBtn.textContent = 'Explore';
    backBtn.onclick = function (e) {
      if (e && e.stopPropagation) e.stopPropagation();
      var target = q.originPath || '/explore/';
      try {
        global.sessionStorage.setItem('nexora_ig_restore_explore_y', String(q.scrollY || 0));
      } catch (_) {}
      navigateTo(target);
    };

    var prevBtn = doc.createElement('button');
    prevBtn.type = 'button';
    prevBtn.textContent = 'Prev';
    prevBtn.disabled = idx <= 0;
    prevBtn.onclick = function (e) {
      if (e && e.stopPropagation) e.stopPropagation();
      if (idx > 0) navigateTo(q.items[idx - 1]);
    };

    var counter = doc.createElement('span');
    counter.className = 'nx-ig-discovery-count';
    counter.textContent = (idx + 1) + '/' + q.items.length;

    var nextBtn = doc.createElement('button');
    nextBtn.type = 'button';
    nextBtn.textContent = 'Next';
    nextBtn.disabled = idx >= q.items.length - 1;
    nextBtn.onclick = function (e) {
      if (e && e.stopPropagation) e.stopPropagation();
      if (idx < q.items.length - 1) navigateTo(q.items[idx + 1]);
    };

    _barEl.appendChild(backBtn);
    _barEl.appendChild(prevBtn);
    _barEl.appendChild(counter);
    _barEl.appendChild(nextBtn);
  }

  function restoreExploreScrollIfPending() {
    var loc = global.location;
    if (!loc || !isExploreRoute(loc.pathname)) return;
    try {
      var raw = global.sessionStorage && global.sessionStorage.getItem('nexora_ig_restore_explore_y');
      if (!raw) return;
      var y = parseInt(raw, 10);
      global.sessionStorage.removeItem('nexora_ig_restore_explore_y');
      if (isFinite(y) && y > 0) {
        setTimeout(function () {
          try { global.scrollTo({ top: y, behavior: 'instant' }); } catch (_) {}
        }, 120);
      }
    } catch (_) {}
  }

  function bindExploreCapture() {
    if (_clickBound || !global.document) return;
    _clickBound = true;
    global.document.addEventListener('click', function (e) {
      if (!global.location || !isExploreRoute(global.location.pathname)) return;
      var t = e.target;
      var anchor = t && t.closest ? t.closest('a[href*="/p/"], a[href*="/reel/"], a[href*="/reels/"]') : null;
      if (!anchor) return;
      var norm = normalizeItemHref(anchor.getAttribute('href'));
      if (norm) captureExploreQueueFromDom(norm);
    }, true);
  }

  ns.normalizeItemHref = normalizeItemHref;
  ns.captureExploreQueueFromDom = captureExploreQueueFromDom;
  ns.updateDiscoveryBar = updateDiscoveryBar;
  ns.initDiscovery = function () {
    bindExploreCapture();
    restoreExploreScrollIfPending();
    updateDiscoveryBar();
  };

  if (typeof ns.subscribeApply === 'function') {
    ns.subscribeApply(function () {
      bindExploreCapture();
      updateDiscoveryBar();
    });
  }
})(typeof window !== 'undefined' ? window : globalThis);
