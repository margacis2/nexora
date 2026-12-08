(function () {
  var focusSeconds = 25 * 60;
  var breakSeconds = 5 * 60;
  var isFocus = true;
  var remaining = focusSeconds;
  var timerId = null;
  var completed = 0;

  var clockEl = document.getElementById('clock');
  var modeEl = document.getElementById('mode-label');
  var toggleBtn = document.getElementById('toggle-btn');
  var resetBtn = document.getElementById('reset-btn');
  var modeBtn = document.getElementById('mode-btn');
  var countEl = document.getElementById('sessions-count');
  var clearBtn = document.getElementById('clear-stats-btn');

  function formatTime(sec) {
    var m = Math.floor(sec / 60);
    var s = sec % 60;
    return String(m).padStart(2, '0') + ':' + String(s).padStart(2, '0');
  }

  function render() {
    clockEl.textContent = formatTime(remaining);
    modeEl.textContent = isFocus ? 'Focus Session' : 'Short Break';
    modeBtn.textContent = isFocus ? 'Switch to Break' : 'Switch to Focus';
    toggleBtn.textContent = timerId ? 'Pause' : 'Start';
    countEl.textContent = String(completed);
  }

  async function initHost() {
    if (!window.Nexora) return;
    try {
      var theme = await window.Nexora.theme.get();
      if (theme && theme.brightness === 'light') {
        document.body.classList.add('light');
      }
      var saved = await window.Nexora.storage.get('completed_sessions');
      if (saved) {
        completed = parseInt(saved, 10) || 0;
        render();
      }
    } catch (_) {}
  }

  async function onSessionComplete() {
    clearInterval(timerId);
    timerId = null;
    if (isFocus) {
      completed += 1;
      if (window.Nexora) {
        try { await window.Nexora.storage.set('completed_sessions', String(completed)); } catch (_) {}
        try {
          await window.Nexora.notifications.request({
            title: 'Focus session complete',
            body: 'Take a 5 minute break. Total completed: ' + completed
          });
        } catch (_) {}
      }
    }
    remaining = isFocus ? breakSeconds : focusSeconds;
    isFocus = !isFocus;
    render();
  }

  toggleBtn.addEventListener('click', function () {
    if (timerId) {
      clearInterval(timerId);
      timerId = null;
    } else {
      timerId = setInterval(function () {
        remaining -= 1;
        if (remaining <= 0) {
          onSessionComplete();
        } else {
          render();
        }
      }, 1000);
    }
    render();
  });

  resetBtn.addEventListener('click', function () {
    clearInterval(timerId);
    timerId = null;
    remaining = isFocus ? focusSeconds : breakSeconds;
    render();
  });

  modeBtn.addEventListener('click', function () {
    clearInterval(timerId);
    timerId = null;
    isFocus = !isFocus;
    remaining = isFocus ? focusSeconds : breakSeconds;
    render();
  });

  clearBtn.addEventListener('click', async function () {
    completed = 0;
    render();
    if (window.Nexora) {
      try { await window.Nexora.storage.set('completed_sessions', '0'); } catch (_) {}
    }
  });

  render();
  initHost();
})();
