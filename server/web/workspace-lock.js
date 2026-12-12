import { locale, localeEvent, formatNumber } from './locale.js';
import { inAndroidApp } from './audio-devices.js';
import { newPinSalt, pinVerifier, platformUnlockAvailable, registerUnlockCredential, verifyUnlockCredential } from './device-unlock.js';

const key = 'podhours.workspace.lock.v1';
const publicRoutes = new Set(['#catalog', '#tools', '#leaderboard']);
const backgroundOptions = [0, 30, 60, 300, 900, -1];
const sessionOptions = [0, 60, 300, 900, 1800, 3600];
const copy = {
  settings: ['应用锁', 'App lock', '應用程式鎖'],
  unlock: ['解锁 PodHours', 'Unlock PodHours', '解鎖 PodHours'],
  pin: ['四位数字 PIN', 'Four-digit PIN', '四位數 PIN'],
  confirm: ['确认 PIN', 'Confirm PIN', '確認 PIN'],
  unlockPin: ['解锁', 'Unlock', '解鎖'],
  save: ['保存 PIN', 'Save PIN', '儲存 PIN'],
  remove: ['移除 PIN', 'Remove PIN', '移除 PIN'],
  device: ['系统身份验证', 'Device authentication', '裝置身分驗證'],
  addDevice: ['启用系统身份验证', 'Enable device authentication', '啟用裝置身分驗證'],
  removeDevice: ['关闭系统身份验证', 'Disable device authentication', '停用裝置身分驗證'],
  scope: ['保护范围', 'Protection scope', '保護範圍'],
  all: ['整个应用', 'Entire app', '整個應用程式'],
  workspace: ['仅聆听工作台', 'Listening workspace only', '僅聆聽工作台'],
  background: ['后台重新上锁', 'Relock after time in background', '背景重新上鎖'],
  session: ['单次解锁时长', 'Unlock duration', '單次解鎖時長'],
  now: ['立即锁定', 'Lock now', '立即鎖定'],
  immediate: ['立即', 'Immediately', '立即'],
  cold: ['仅冷启动', 'Cold launch only', '僅冷啟動'],
  unlimited: ['不限', 'Unlimited', '不限'],
  tools: ['打开耳机工具', 'Open headphone tools', '開啟耳機工具'],
  close: ['关闭', 'Close', '關閉'],
  badPIN: ['PIN 不正确。', 'Incorrect PIN.', 'PIN 不正確。'],
  mismatch: ['请输入两次相同的四位数字。', 'Enter the same four digits twice.', '請輸入兩次相同的四位數。'],
  badDevice: ['系统身份验证未完成。', 'Device authentication did not complete.', '裝置身分驗證未完成。'],
  storage: ['暂时无法读取或保存应用锁设置。', 'Could not read or save app lock settings.', '暫時無法讀取或儲存應用程式鎖設定。'],
  seconds: ['{n} 秒', '{n} s', '{n} 秒'],
  minutes: ['{n} 分钟', '{n} min', '{n} 分鐘'],
  wait: ['{n} 秒后可重试', 'Try again in {n} s', '{n} 秒後可重試'],
};

const msg = (key, number) => copy[key][locale === 'zh-CN' ? 0 : locale === 'zh-TW' ? 2 : 1]
  .replace('{n}', number === undefined ? '' : formatNumber(number));
const isPin = (text) => /^[0-9]{4}$/.test(text);

export function installWorkspaceLock() {
  const header = document.querySelector('.header-actions');
  const control = document.createElement('button');
  control.type = 'button';
  control.className = 'button button-secondary button-small workspace-lock-command';
  control.innerHTML = '<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><rect x="5" y="10" width="14" height="11" rx="3"/><path d="M8 10V7a4 4 0 1 1 8 0v3m-4 4v3"/></svg>';
  const updateControl = () => {
    control.title = msg('settings');
    control.setAttribute('aria-label', msg('settings'));
  };
  updateControl();
  window.addEventListener(localeEvent, updateControl);
  const stylesheet = document.createElement('link');
  stylesheet.rel = 'stylesheet';
  stylesheet.href = '/assets/workspace-lock.css';
  document.head.append(stylesheet);
  if (inAndroidApp) {
    if (window.PodHoursAppLock?.postMessage) {
      header.append(control);
      control.addEventListener('click', () => window.PodHoursAppLock.postMessage('settings'));
    }
    return;
  }
  if (!window.crypto?.subtle || typeof HTMLDialogElement === 'undefined') return;
  header.append(control);

  const dialog = document.createElement('dialog');
  dialog.className = 'poster-dialog workspace-lock';
  dialog.setAttribute('aria-labelledby', 'workspace-lock-title');
  dialog.innerHTML = '<header><h2 id="workspace-lock-title"></h2><button class="button button-secondary" type="button">×</button></header><div class="workspace-lock-content"></div>';
  document.body.append(dialog);
  const title = dialog.querySelector('h2');
  const close = dialog.querySelector('header button');
  const content = dialog.querySelector('.workspace-lock-content');
  let configuration = {};
  let unavailable = false;
  try {
    const raw = localStorage.getItem(key);
    if (raw) {
      const saved = JSON.parse(raw);
      if (!saved || typeof saved !== 'object' || Array.isArray(saved)) throw new Error('Invalid lock settings');
      configuration = saved;
    }
  } catch {
    unavailable = true;
  }
  let unlockedAt = null;
  let hiddenAt = document.hidden ? Date.now() : null;
  let mode;
  let error;
  let timer;
  let waitTimer;
  let pending;
  let available = false;
  const enabled = () => Boolean(configuration.pin || configuration.device);
  const locked = () => enabled() && unlockedAt === null;

  function save(updated) {
    try {
      localStorage.setItem(key, JSON.stringify(updated));
      configuration = updated;
      return true;
    } catch {
      error = 'storage';
      return false;
    }
  }

  function startSession() {
    unlockedAt = Date.now();
    if (document.hidden) hiddenAt = unlockedAt;
    error = undefined;
    if (mode === 'unlock') dialog.close();
    sync();
  }

  function lock() {
    pending?.abort();
    pending = undefined;
    unlockedAt = null;
    error = undefined;
    if (dialog.open) dialog.close();
    sync();
  }

  function sync() {
    clearTimeout(timer);
    const timeout = configuration.session ?? 0;
    const elapsed = unlockedAt === null ? 0 : Date.now() - unlockedAt;
    if (enabled() && unlockedAt !== null && timeout > 0) {
      if (elapsed >= timeout * 1000) {
        lock();
        return;
      }
      timer = setTimeout(sync, timeout * 1000 - elapsed);
    }
    const restricted = unavailable || locked();
    const partial = configuration.scope === 'workspace';
    const wasRestricted = document.documentElement.classList.contains('workspace-restricted');
    document.documentElement.classList.toggle('workspace-restricted', restricted);
    if (restricted && !wasRestricted) window.dispatchEvent(new Event('podhours:workspace-locked'));
    document.documentElement.classList.toggle('workspace-screen-hidden', enabled() && document.hidden);
    const blocking = restricted && (unavailable || !partial || !publicRoutes.has(location.hash));
    document.documentElement.classList.toggle('workspace-blocking', blocking);
    if (blocking && (!dialog.open || mode !== 'unlock')) open('unlock');
    if (!blocking && dialog.open && mode === 'unlock') dialog.close();
  }

  function open(view) {
    clearInterval(waitTimer);
    mode = view;
    render();
    if (!dialog.open) dialog.showModal();
  }

  function button(label, handler, primary = false) {
    const action = document.createElement('button');
    action.type = 'button';
    action.className = `button ${primary ? 'button-primary' : 'button-secondary'}`;
    action.textContent = msg(label);
    action.addEventListener('click', handler);
    return action;
  }

  function pinInput(label) {
    const input = document.createElement('input');
    input.type = 'password';
    input.inputMode = 'numeric';
    input.autocomplete = 'off';
    input.maxLength = 4;
    input.required = true;
    input.pattern = '[0-9]{4}';
    input.placeholder = msg(label);
    input.setAttribute('aria-label', msg(label));
    input.addEventListener('input', () => { input.value = input.value.replace(/[^0-9]/g, '').slice(0, 4); });
    return input;
  }

  function picker(label, name, values) {
    const row = document.createElement('label');
    row.textContent = msg(label);
    const select = document.createElement('select');
    values.forEach(([value, text]) => select.add(new Option(text, value)));
    select.value = String(configuration[name] ?? values[0][0]);
    select.addEventListener('change', () => {
      const choice = values.find(([value]) => String(value) === select.value)[0];
      if (!save({ ...configuration, [name]: choice })) render();
      sync();
    });
    row.append(select);
    return row;
  }

  function duration(seconds, indefinite) {
    if (seconds < 0) return msg('cold');
    if (seconds === 0) return msg(indefinite ? 'unlimited' : 'immediate');
    return seconds < 60 ? msg('seconds', seconds) : msg('minutes', seconds / 60);
  }

  async function attempt(operation, failure) {
    if (pending) return;
    const active = new AbortController();
    pending = active;
    error = undefined;
    try {
      await operation(active.signal);
    } catch {
      if (pending === active) error = failure;
    } finally {
      if (pending === active) {
        pending = undefined;
        if (dialog.open) render();
      }
    }
  }

  function setPinForm(setting) {
    const form = document.createElement('form');
    const pin = pinInput('pin');
    const confirmation = pinInput('confirm');
    const submit = button(setting ? 'save' : 'unlockPin', () => {}, true);
    submit.type = 'submit';
    form.append(pin);
    if (setting) form.append(confirmation);
    form.append(submit);
    form.addEventListener('submit', (event) => {
      event.preventDefault();
      const value = pin.value;
      if (!isPin(value) || (setting && value !== confirmation.value)) {
        error = 'mismatch';
        render();
        return;
      }
      void attempt(async (signal) => {
        if (!setting && configuration.retry > Date.now()) return;
        const salt = setting ? newPinSalt() : configuration.pin.salt;
        const verifier = await pinVerifier(value, salt);
        if (signal.aborted) return;
        if (setting || verifier === configuration.pin.verifier) {
          if (save({ ...configuration, pin: { salt, verifier }, failures: 0, retry: 0 })) startSession();
        } else {
          const failures = Math.min(20, (configuration.failures || 0) + 1);
          const delay = failures >= 10 ? 300_000 : failures >= 5 ? 30_000 : 0;
          if (save({ ...configuration, failures, retry: Date.now() + delay })) error = 'badPIN';
        }
      }, 'storage');
      pin.value = '';
      confirmation.value = '';
    });
    return form;
  }

  function render() {
    clearInterval(waitTimer);
    title.textContent = msg(mode === 'unlock' ? 'unlock' : 'settings');
    close.hidden = mode === 'unlock' && (unavailable || configuration.scope !== 'workspace'
      || !publicRoutes.has(location.hash));
    close.setAttribute('aria-label', msg('close'));
    content.replaceChildren();
    const status = document.createElement('p');
    status.className = 'status-message';
    status.setAttribute('role', 'status');
    if (unavailable || error) status.textContent = msg(unavailable ? 'storage' : error);
    if (mode === 'unlock') {
      if (configuration.device) {
        content.append(button('device', () => void attempt(async (signal) => {
          const valid = await verifyUnlockCredential(configuration.device, signal);
          if (!signal.aborted && valid) startSession();
          else if (!signal.aborted) error = 'badDevice';
        }, 'badDevice'), true));
      }
      if (configuration.pin && configuration.retry > Date.now()) {
        const countdown = document.createElement('p');
        const tick = () => {
          const seconds = Math.ceil((configuration.retry - Date.now()) / 1000);
          if (seconds <= 0) render();
          else countdown.textContent = msg('wait', seconds);
        };
        content.append(countdown);
        waitTimer = setInterval(tick, 500);
        tick();
      } else if (configuration.pin) {
        content.append(setPinForm(false));
      }
      if (configuration.scope === 'workspace') {
        content.append(button('tools', () => {
          location.hash = 'tools';
          sync();
        }));
      }
    } else {
      content.append(setPinForm(true));
      if (configuration.pin) content.append(button('remove', () => {
        save({ ...configuration, pin: null, failures: 0, retry: 0 });
        render();
        sync();
      }));
      if (available || configuration.device) content.append(button(configuration.device ? 'removeDevice' : 'addDevice', () => {
        if (configuration.device) {
          save({ ...configuration, device: null });
          render();
          sync();
        } else {
          void attempt(async (signal) => {
            const device = await registerUnlockCredential(signal);
            if (!signal.aborted && save({ ...configuration, device })) startSession();
          }, 'badDevice');
        }
      }));
      if (enabled()) {
        content.append(
          picker('scope', 'scope', [['all', msg('all')], ['workspace', msg('workspace')]]),
          picker('background', 'background', backgroundOptions.map((seconds) => [seconds, duration(seconds, false)])),
          picker('session', 'session', sessionOptions.map((seconds) => [seconds, duration(seconds, true)])),
          button('now', lock),
        );
      }
    }
    content.append(status);
  }

  close.addEventListener('click', () => dialog.close());
  dialog.addEventListener('cancel', (event) => {
    if (close.hidden) event.preventDefault();
  });
  dialog.addEventListener('close', () => {
    if (dialog.open) return;
    clearInterval(waitTimer);
    pending?.abort();
    pending = undefined;
  });
  control.addEventListener('click', () => {
    error = undefined;
    open(locked() || unavailable ? 'unlock' : 'settings');
  });
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) {
      hiddenAt = Date.now();
    } else {
      const grace = configuration.background ?? 0;
      if (enabled() && hiddenAt !== null && grace >= 0 && Date.now() - hiddenAt >= grace * 1000) lock();
      hiddenAt = null;
    }
    sync();
  });
  window.addEventListener('hashchange', sync);
  window.addEventListener('pageshow', sync);
  window.addEventListener(localeEvent, () => { if (dialog.open) render(); });
  void platformUnlockAvailable().then((supported) => {
    available = supported;
    if (dialog.open && mode === 'settings') render();
  }).catch(() => {});
  sync();
}
