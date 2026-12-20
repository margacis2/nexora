/*
 * NEXORA Instagram Customization — Versioned Preferences Store
 * Stores ONLY UI customization preferences in localStorage (`nexora_ig_prefs_v1`).
 * Never stores passwords, session cookies, or authentication tokens.
 */
(function (global) {
  'use strict';

  var STORAGE_KEY = 'nexora_ig_prefs_v1';
  var SCHEMA_VERSION = 1;

  var DEFAULT_PREFS = {
    schemaVersion: SCHEMA_VERSION,
    showReelsTab: true,
    showStories: true,
    showFollowingShortcut: true,
    reelsSpeedGestures: true,
    reels2xLocked: false,
    reelsPlaybackRate: 1.0,
    showReelsSpeedPill: true,
    mediaQuality: 'auto', // 'auto' | 'low' | 'medium' | 'high' | 'max'
    gestureCorner: 'top-right',
    gestureSensitivityPx: 28,
    commentsSplitLayout: false,
    commentSheetEnabled: true,
    openHomeReelsInViewer: true,
    compactMode: false,
    largeText: false,
    reduceClutter: false,
    hideInstallPrompts: true,
    fullscreenMode: true,
    appearance: 'auto', // 'auto' | 'dark' | 'light'
    controlPosition: 'bottom-right', // 'bottom-right' | 'bottom-left' | 'top-right' | 'top-left'
    dragX: null,
    dragY: null
  };

  var VALID_CORNERS = { 'top-right': 1, 'top-left': 1, 'bottom-right': 1, 'bottom-left': 1 };
  var VALID_APPEARANCE = { 'auto': 1, 'dark': 1, 'light': 1 };
  var VALID_QUALITY = { 'auto': 1, 'low': 1, 'medium': 1, 'high': 1, 'max': 1 };

  function cloneDefaults() {
    var out = {};
    for (var k in DEFAULT_PREFS) {
      if (Object.prototype.hasOwnProperty.call(DEFAULT_PREFS, k)) {
        out[k] = DEFAULT_PREFS[k];
      }
    }
    return out;
  }

  function sanitizePrefs(raw) {
    var out = cloneDefaults();
    if (!raw || typeof raw !== 'object') return out;
    out.showReelsTab = typeof raw.showReelsTab === 'boolean' ? raw.showReelsTab : out.showReelsTab;
    out.showStories = typeof raw.showStories === 'boolean' ? raw.showStories : out.showStories;
    out.showFollowingShortcut = typeof raw.showFollowingShortcut === 'boolean' ? raw.showFollowingShortcut : out.showFollowingShortcut;
    out.reelsSpeedGestures = typeof raw.reelsSpeedGestures === 'boolean' ? raw.reelsSpeedGestures : out.reelsSpeedGestures;
    out.reels2xLocked = typeof raw.reels2xLocked === 'boolean' ? raw.reels2xLocked : out.reels2xLocked;
    if (typeof raw.reelsPlaybackRate === 'number' && isFinite(raw.reelsPlaybackRate)) {
      if (raw.reelsPlaybackRate < 0.75) {
        out.reelsPlaybackRate = 0.5;
      } else if (raw.reelsPlaybackRate < 1.25) {
        out.reelsPlaybackRate = 1.0;
      } else if (raw.reelsPlaybackRate < 1.75) {
        out.reelsPlaybackRate = 1.5;
      } else {
        out.reelsPlaybackRate = 2.0;
      }
      out.reels2xLocked = out.reelsPlaybackRate === 2.0;
    } else if (out.reels2xLocked) {
      out.reelsPlaybackRate = 2.0;
    }
    out.showReelsSpeedPill = typeof raw.showReelsSpeedPill === 'boolean' ? raw.showReelsSpeedPill : out.showReelsSpeedPill;
    if (typeof raw.mediaQuality === 'string' && VALID_QUALITY[raw.mediaQuality]) {
      out.mediaQuality = raw.mediaQuality;
    }
    out.commentsSplitLayout = typeof raw.commentsSplitLayout === 'boolean' ? raw.commentsSplitLayout : out.commentsSplitLayout;
    out.commentSheetEnabled = typeof raw.commentSheetEnabled === 'boolean' ? raw.commentSheetEnabled : out.commentSheetEnabled;
    out.openHomeReelsInViewer = typeof raw.openHomeReelsInViewer === 'boolean' ? raw.openHomeReelsInViewer : out.openHomeReelsInViewer;
    out.compactMode = typeof raw.compactMode === 'boolean' ? raw.compactMode : out.compactMode;
    out.largeText = typeof raw.largeText === 'boolean' ? raw.largeText : out.largeText;
    out.reduceClutter = typeof raw.reduceClutter === 'boolean' ? raw.reduceClutter : out.reduceClutter;
    out.hideInstallPrompts = typeof raw.hideInstallPrompts === 'boolean' ? raw.hideInstallPrompts : out.hideInstallPrompts;
    out.fullscreenMode = typeof raw.fullscreenMode === 'boolean' ? raw.fullscreenMode : out.fullscreenMode;

    if (typeof raw.gestureCorner === 'string' && VALID_CORNERS[raw.gestureCorner]) {
      out.gestureCorner = raw.gestureCorner;
    }
    if (typeof raw.controlPosition === 'string' && VALID_CORNERS[raw.controlPosition]) {
      out.controlPosition = raw.controlPosition;
    }
    if (typeof raw.appearance === 'string' && VALID_APPEARANCE[raw.appearance]) {
      out.appearance = raw.appearance;
    }
    if (typeof raw.gestureSensitivityPx === 'number' && isFinite(raw.gestureSensitivityPx)) {
      out.gestureSensitivityPx = Math.max(14, Math.min(80, Math.round(raw.gestureSensitivityPx)));
    }
    if (typeof raw.dragX === 'number' && isFinite(raw.dragX) &&
        typeof raw.dragY === 'number' && isFinite(raw.dragY)) {
      out.dragX = Math.max(4, Math.round(raw.dragX));
      out.dragY = Math.max(4, Math.round(raw.dragY));
    }
    out.schemaVersion = SCHEMA_VERSION;
    return out;
  }

  function loadPrefs(storage) {
    var store = storage;
    if (!store) {
      try { store = global.localStorage; } catch (_) { store = null; }
    }
    if (!store) return cloneDefaults();
    try {
      var raw = store.getItem(STORAGE_KEY);
      if (!raw) return cloneDefaults();
      return sanitizePrefs(JSON.parse(raw));
    } catch (_) {
      return cloneDefaults();
    }
  }

  function savePrefs(prefs, storage) {
    var clean = sanitizePrefs(prefs);
    var store = storage;
    if (!store) {
      try { store = global.localStorage; } catch (_) { store = null; }
    }
    if (store) {
      try { store.setItem(STORAGE_KEY, JSON.stringify(clean)); } catch (_) {}
    }
    return clean;
  }

  function resetPrefs(storage) {
    return savePrefs(cloneDefaults(), storage);
  }

  var ns = global.NexoraInstagram = global.NexoraInstagram || {};
  ns.STORAGE_KEY = STORAGE_KEY;
  ns.DEFAULT_PREFS = cloneDefaults();
  ns.sanitizePrefs = sanitizePrefs;
  ns.loadPrefs = loadPrefs;
  ns.savePrefs = savePrefs;
  ns.resetPrefs = resetPrefs;
})(typeof window !== 'undefined' ? window : globalThis);
