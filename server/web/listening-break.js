import { localeEvent, t } from './locale.js';
import { viewEvent } from './navigation.js';

// 静音休息只跟踪本次页面里的截止时间，切换页面或锁屏后无需在后台逐秒运行。
export function installListeningBreak() {
  const panel = document.getElementById('listening-break');
  const toggle = document.getElementById('break-toggle');
  const reset = document.getElementById('break-reset');
  const time = document.getElementById('break-time');
  const action = document.getElementById('break-action');
  const status = document.getElementById('break-status');
  const duration = 60_000;
  let remaining = duration;
  let deadline = null;
  let timer;

  function render() {
    clearTimeout(timer);
    if (document.hidden || panel.closest('.app-view').hidden) return;
    if (deadline !== null) {
      remaining = Math.max(0, deadline - Date.now());
      if (!remaining) {
        deadline = null;
        status.textContent = t('休息结束');
      } else {
        timer = setTimeout(render, remaining % 1000 || 1000);
      }
    }
    const running = deadline !== null;
    const idle = remaining === duration && !running;
    const seconds = Math.ceil(remaining / 1000);
    panel.classList.toggle('is-running', running);
    panel.classList.toggle('is-idle', idle);
    panel.style.setProperty('--elapsed', `${(1 - remaining / duration) * 360}deg`);
    time.textContent = idle ? '' : `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`;
    reset.hidden = idle || !remaining;
    const label = running ? '暂停' : remaining === 0 ? '再休息一分钟' : idle ? '休息一分钟' : '继续';
    const localized = t(label);
    action.textContent = localized;
    toggle.setAttribute('aria-pressed', String(running));
    toggle.setAttribute('aria-label', time.textContent ? `${localized} ${time.textContent}` : localized);
  }

  toggle.addEventListener('click', () => {
    status.textContent = '';
    if (deadline === null) {
      deadline = Date.now() + (remaining || duration);
    } else {
      remaining = Math.max(0, deadline - Date.now());
      deadline = null;
    }
    render();
  });
  reset.addEventListener('click', () => {
    deadline = null;
    remaining = duration;
    render();
    toggle.focus({ preventScroll: true });
  });
  document.addEventListener('visibilitychange', render);
  window.addEventListener(viewEvent, render);
  window.addEventListener(localeEvent, render);
  panel.hidden = false;
  render();
}
