/**
 * NEXORA Mini-App SDK v1.0.0
 *
 * Bridges sandboxed HTML/CSS/JS mini-apps to NEXORA's permission-gated
 * native host capabilities via `window.NexoraBridge` (injected by the host
 * runtime only for verified local mini-app origins).
 */
(function (global) {
  'use strict';

  var pendingRequests = Object.create(null);
  var nextRequestId = 1;

  function createRequestId() {
    var id = 'req_' + Date.now() + '_' + (nextRequestId++);
    return id;
  }

  function invokeHost(method, params) {
    return new Promise(function (resolve, reject) {
      if (!global.NexoraBridge || typeof global.NexoraBridge.postMessage !== 'function') {
        reject(new Error('NEXORA host bridge unavailable in this context.'));
        return;
      }

      var id = createRequestId();
      pendingRequests[id] = { resolve: resolve, reject: reject };

      try {
        var payload = JSON.stringify({
          id: id,
          token: global.__NEXORA_SESSION_TOKEN__ || '',
          method: method,
          params: params || {}
        });
        global.NexoraBridge.postMessage(payload);
      } catch (err) {
        delete pendingRequests[id];
        reject(err);
      }
    });
  }

  // Host resolves/rejects pending Promises through this callback.
  global.__nexoraResolveBridgeCall = function (responseJson) {
    try {
      var res = typeof responseJson === 'string' ? JSON.parse(responseJson) : responseJson;
      var entry = pendingRequests[res.id];
      if (!entry) return;
      delete pendingRequests[res.id];
      if (res.ok) {
        entry.resolve(res.data);
      } else {
        var err = new Error(res.error || 'NEXORA bridge call rejected');
        err.code = res.code || 'BRIDGE_ERROR';
        entry.reject(err);
      }
    } catch (_) {
      // Ignore malformed payloads
    }
  };

  var Nexora = {
    sdkVersion: '1.0.0',

    app: {
      getInfo: function () {
        return invokeHost('app.getInfo');
      }
    },

    storage: {
      get: function (key) {
        return invokeHost('storage.get', { key: String(key) });
      },
      set: function (key, value) {
        return invokeHost('storage.set', {
          key: String(key),
          value: typeof value === 'string' ? value : JSON.stringify(value)
        });
      },
      remove: function (key) {
        return invokeHost('storage.remove', { key: String(key) });
      },
      keys: function () {
        return invokeHost('storage.keys');
      }
    },

    navigation: {
      open: function (target) {
        return invokeHost('navigation.open', { target: String(target) });
      },
      close: function () {
        return invokeHost('navigation.close');
      }
    },

    files: {
      pick: function (options) {
        return invokeHost('files.pick', options || {});
      }
    },

    share: {
      open: function (payload) {
        return invokeHost('share.open', payload || {});
      }
    },

    clipboard: {
      read: function () {
        return invokeHost('clipboard.read');
      },
      write: function (text) {
        return invokeHost('clipboard.write', { text: String(text) });
      }
    },

    theme: {
      get: function () {
        return invokeHost('theme.get');
      }
    },

    notifications: {
      request: function (payload) {
        return invokeHost('notifications.request', payload || {});
      }
    }
  };

  global.Nexora = Nexora;
})(typeof window !== 'undefined' ? window : globalThis);
