// Web/桌面工作区应用锁：4 位 PIN 加盐哈希与 WebAuthn 生物认证解锁。

import { closeActiveSelect, enhanceControls } from './form-controls.js';
import { currentViewId, navigateTo, viewEvent } from './navigation.js';
import { locale, localeEvent, formatNumber } from './locale.js';
import { inAndroidApp } from './audio-devices.js';
import {
  newPinSalt,
  pinVerifier,
  platformUnlockAvailable,
  registerUnlockCredential,
  verifyUnlockCredential,
} from './device-unlock.js';

const key = 'podhours.workspace.lock.v1';
const lockSignalKey = 'podhours.workspace.lock.signal';
const backgroundOptions = [0, 30, 60, 300, 900, -1];
const sessionOptions = [0, 60, 300, 900, 1800, 3600];
const allTabs = ['import', 'report', 'catalog', 'tools', 'leaderboard', 'downloads'];
const tabCopyKeys = {
  import: 'tabImport',
  report: 'tabReport',
  catalog: 'tabCatalog',
  tools: 'tabTools',
  leaderboard: 'tabLeaderboard',
  downloads: 'tabDownloads',
};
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
  scopeHint: [
    '按顶部标签页自由勾选；全部勾选时锁定整个应用（至少保留一项）。',
    'Choose which tabs to protect. Selecting all locks the entire app (keep at least one).',
    '依頂部分頁自由勾選；全部勾選時鎖定整個應用程式（至少保留一項）。',
  ],
  minOneTab: [
    '请至少保留一个受保护的标签页。',
    'Keep at least one protected tab selected.',
    '請至少保留一個受保護的分頁。',
  ],
  tabImport: ['工作台', 'Workbench', '工作台'],
  tabReport: ['报告', 'Report', '報告'],
  tabCatalog: ['设备目录', 'Catalog', '裝置目錄'],
  tabTools: ['耳机工具', 'Headphone tools', '耳機工具'],
  tabLeaderboard: ['排行榜', 'Leaderboard', '排行榜'],
  tabDownloads: ['下载', 'Downloads', '下載'],
  openTab: ['前往「{n}」', 'Open {n}', '前往「{n}」'],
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
  storage: [
    '暂时无法读取或保存应用锁设置。',
    'Could not read or save app lock settings.',
    '暫時無法讀取或儲存應用程式鎖設定。',
  ],
  seconds: ['{n} 秒', '{n} s', '{n} 秒'],
  minutes: ['{n} 分钟', '{n} min', '{n} 分鐘'],
  wait: ['{n} 秒后可重试', 'Try again in {n} s', '{n} 秒後可重試'],
};

const msg = (copyKey, value) =>
  copy[copyKey][locale === 'zh-CN' ? 0 : locale === 'zh-TW' ? 2 : 1].replace(
    '{n}',
    value === undefined ? '' : typeof value === 'number' ? formatNumber(value) : String(value)
  );
const isPin = (text) => /^[0-9]{4}$/.test(text);

export function installWorkspaceLock() {
  const header = document.querySelector('.header-actions');
  const control = document.createElement('button');
  control.type = 'button';
  control.className = 'button button-secondary button-small workspace-lock-command';
  control.innerHTML =
    '<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round"><rect x="5" y="10" width="14" height="11" rx="3"/><path d="M8 10V7a4 4 0 1 1 8 0v3m-4 4v3"/></svg>';
  const updateControl = () => {
    control.title = msg('settings');
    control.setAttribute('aria-label', msg('settings'));
  };
  updateControl();
  window.addEventListener(localeEvent, updateControl);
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
  dialog.innerHTML =
    '<header><h2 id="workspace-lock-title"></h2><button class="button button-secondary" type="button">×</button></header><div class="workspace-lock-content"></div>';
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

  function getProtectedTabs() {
    if (configuration.scope === 'all') return allTabs.slice();
    if (Array.isArray(configuration.protectedTabs)) {
      const valid = allTabs.filter((id) => configuration.protectedTabs.includes(id));
      if (valid.length > 0) return valid;
    }
    if (configuration.scope === 'workspace') return ['import', 'report'];
    return allTabs.slice();
  }

  function isCurrentTabProtected() {
    return getProtectedTabs().includes(currentViewId());
  }

  function firstUnlockedPublicTab() {
    const protectedSet = new Set(getProtectedTabs());
    const preferredOrder = ['tools', 'catalog', 'leaderboard', 'downloads', 'import', 'report'];
    for (const id of preferredOrder) {
      if (protectedSet.has(id)) continue;
      const navLink = document.getElementById(`${id}-nav`);
      if (!navLink || !navLink.hidden) return id;
    }
    return null;
  }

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

  function lock(broadcast = true) {
    pending?.abort();
    pending = undefined;
    unlockedAt = null;
    error = undefined;
    if (dialog.open) dialog.close();
    if (broadcast && enabled()) {
      try {
        localStorage.setItem(lockSignalKey, String(Date.now()));
      } catch {
        // 忽略受限存储环境
      }
    }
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
    const wasRestricted = document.documentElement.classList.contains('workspace-restricted');
    document.documentElement.classList.toggle('workspace-restricted', restricted);
    document.documentElement.classList.toggle('workspace-screen-hidden', enabled() && document.hidden);
    const blocking = restricted && (unavailable || isCurrentTabProtected());
    document.documentElement.classList.toggle('workspace-blocking', blocking);
    if (restricted !== wasRestricted) {
      window.dispatchEvent(new Event(restricted ? 'podhours:workspace-locked' : 'podhours:workspace-unlocked'));
    }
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
    input.addEventListener('input', () => {
      input.value = input.value.replace(/[^0-9]/g, '').slice(0, 4);
    });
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

  function renderScopeTabs() {
    const wrapper = document.createElement('fieldset');
    wrapper.className = 'workspace-lock-scope';
    const legend = document.createElement('legend');
    legend.textContent = msg('scope');
    const hint = document.createElement('p');
    hint.className = 'workspace-lock-scope-hint';
    hint.textContent = msg('scopeHint');
    const grid = document.createElement('div');
    grid.className = 'workspace-lock-tabs';
    const selected = new Set(getProtectedTabs());

    for (const tabId of allTabs) {
      const item = document.createElement('label');
      item.className = 'workspace-lock-tab-item';
      const box = document.createElement('input');
      box.type = 'checkbox';
      box.value = tabId;
      box.checked = selected.has(tabId);
      box.addEventListener('change', () => {
        const nextSet = new Set(getProtectedTabs());
        if (box.checked) {
          nextSet.add(tabId);
        } else {
          if (nextSet.size <= 1) {
            box.checked = true;
            error = 'minOneTab';
            render();
            return;
          }
          nextSet.delete(tabId);
        }
        error = undefined;
        const nextList = allTabs.filter((id) => nextSet.has(id));
        const nextScope = nextList.length === allTabs.length ? 'all' : 'workspace';
        if (!save({ ...configuration, protectedTabs: nextList, scope: nextScope })) render();
        sync();
      });
      const text = document.createElement('span');
      text.textContent = msg(tabCopyKeys[tabId]);
      item.append(box, text);
      grid.append(item);
    }
    wrapper.append(legend, hint, grid);
    return wrapper;
  }

  function render() {
    clearInterval(waitTimer);
    title.textContent = msg(mode === 'unlock' ? 'unlock' : 'settings');
    close.hidden = mode === 'unlock' && (unavailable || isCurrentTabProtected());
    close.setAttribute('aria-label', msg('close'));
    closeActiveSelect();
    content.replaceChildren();
    const status = document.createElement('p');
    status.className = 'status-message';
    status.setAttribute('role', 'status');
    if (unavailable || error) status.textContent = msg(unavailable ? 'storage' : error);
    if (mode === 'unlock') {
      if (configuration.device) {
        content.append(
          button(
            'device',
            () =>
              void attempt(async (signal) => {
                const valid = await verifyUnlockCredential(configuration.device, signal);
                if (!signal.aborted && valid) startSession();
                else if (!signal.aborted) error = 'badDevice';
              }, 'badDevice'),
            true
          )
        );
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
      const openTabId = firstUnlockedPublicTab();
      if (openTabId && isCurrentTabProtected()) {
        const jumpBtn = document.createElement('button');
        jumpBtn.type = 'button';
        jumpBtn.className = 'button button-secondary';
        jumpBtn.textContent = msg('openTab', msg(tabCopyKeys[openTabId]));
        jumpBtn.addEventListener('click', () => {
          navigateTo(openTabId);
          sync();
        });
        content.append(jumpBtn);
      }
    } else {
      content.append(setPinForm(true));
      if (configuration.pin)
        content.append(
          button('remove', () => {
            save({ ...configuration, pin: null, failures: 0, retry: 0 });
            render();
            sync();
          })
        );
      if (available || configuration.device)
        content.append(
          button(configuration.device ? 'removeDevice' : 'addDevice', () => {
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
          })
        );
      if (enabled()) {
        content.append(
          renderScopeTabs(),
          picker(
            'background',
            'background',
            backgroundOptions.map((seconds) => [seconds, duration(seconds, false)])
          ),
          picker(
            'session',
            'session',
            sessionOptions.map((seconds) => [seconds, duration(seconds, true)])
          ),
          button('now', () => lock(true))
        );
      }
    }
    content.append(status);
    enhanceControls(content);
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
  window.addEventListener('storage', (event) => {
    if (event.storageArea !== localStorage) return;
    if (event.key === lockSignalKey) {
      if (enabled()) lock(false);
      return;
    }
    if (event.key !== key && event.key !== null) return;
    const prevEnabled = enabled();
    const prevPin = JSON.stringify(configuration.pin || null);
    const prevDevice = JSON.stringify(configuration.device || null);
    try {
      const raw = localStorage.getItem(key);
      if (!raw) {
        configuration = {};
      } else {
        const saved = JSON.parse(raw);
        if (!saved || typeof saved !== 'object' || Array.isArray(saved)) throw new Error('Invalid lock settings');
        configuration = saved;
      }
      unavailable = false;
    } catch {
      unavailable = true;
      lock(false);
      return;
    }
    const nextEnabled = enabled();
    const credChanged =
      JSON.stringify(configuration.pin || null) !== prevPin ||
      JSON.stringify(configuration.device || null) !== prevDevice;
    if (nextEnabled && (!prevEnabled || credChanged)) {
      // 其他标签页开启锁或修改凭据时，本标签页立即落锁，防止多页签绕过
      lock(false);
      return;
    }
    if (!nextEnabled) {
      unlockedAt = null;
      if (dialog.open && mode === 'unlock') dialog.close();
    }
    if (dialog.open && mode === 'settings') render();
    sync();
  });
  window.addEventListener(viewEvent, sync);
  window.addEventListener('pageshow', sync);
  window.addEventListener(localeEvent, () => {
    if (dialog.open) render();
  });
  void platformUnlockAvailable()
    .then((supported) => {
      available = supported;
      if (dialog.open && mode === 'settings') render();
    })
    .catch(() => {});
  sync();
}
