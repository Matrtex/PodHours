// 液态玻璃组件交互增强引擎：分段透镜滑块定位、滑块进度填充同步与底部玻璃 Toast 通知。

import { localeEvent } from './locale.js';
import { viewEvent } from './navigation.js';

const lensControllers = new WeakMap();
const trackedSegments = new Set();
const trackedRanges = new WeakSet();
let installed = false;
let toastStack = null;

function findActiveSegmentButton(container) {
  return container.querySelector(
    'button[aria-pressed="true"]:not([hidden]), button[aria-selected="true"]:not([hidden])'
  );
}

function attachSegmentedLens(container) {
  if (!(container instanceof HTMLElement) || lensControllers.has(container)) return;

  const lens = document.createElement('span');
  lens.className = 'segmented-lens';
  lens.setAttribute('aria-hidden', 'true');
  container.prepend(lens);

  let positioned = false;
  let rafId = 0;

  const update = (instant = false) => {
    const active = findActiveSegmentButton(container);
    if (!active || !active.offsetWidth || !active.offsetHeight) {
      container.classList.remove('has-lens');
      lens.classList.remove('is-ready');
      return;
    }

    const useInstant = instant || !positioned;
    if (useInstant) lens.classList.add('is-instant');

    container.classList.add('has-lens');
    lens.style.inlineSize = `${active.offsetWidth}px`;
    lens.style.blockSize = `${active.offsetHeight}px`;
    lens.style.borderRadius = getComputedStyle(active).borderRadius || '9999px';
    lens.style.transform = `translate3d(${active.offsetLeft}px, ${active.offsetTop}px, 0)`;
    lens.classList.add('is-ready');
    positioned = true;

    if (useInstant) {
      // 强制下一帧恢复过渡曲线，避免首次展示或隐藏恢复时从左上角飞入。
      requestAnimationFrame(() => lens.classList.remove('is-instant'));
    }
  };

  const scheduleUpdate = (instant = false) => {
    if (rafId) cancelAnimationFrame(rafId);
    rafId = requestAnimationFrame(() => {
      rafId = 0;
      update(instant);
    });
  };

  const mutObserver = new MutationObserver(() => scheduleUpdate(false));
  mutObserver.observe(container, {
    subtree: true,
    childList: true,
    attributes: true,
    attributeFilter: ['aria-pressed', 'aria-selected', 'hidden'],
  });

  const resizeObserver = new ResizeObserver(() => scheduleUpdate(!positioned));
  resizeObserver.observe(container);
  for (const btn of container.querySelectorAll('button')) {
    resizeObserver.observe(btn);
  }

  const controller = { update, scheduleUpdate };
  lensControllers.set(container, controller);
  trackedSegments.add(container);
  scheduleUpdate(true);
}

export function refreshSegmentedLenses(instant = false) {
  for (const container of trackedSegments) {
    if (!container.isConnected) {
      trackedSegments.delete(container);
      continue;
    }
    lensControllers.get(container)?.scheduleUpdate(instant);
  }
}

export function syncRangeProgress(input) {
  if (!(input instanceof HTMLInputElement) || input.type !== 'range') return;
  const min = Number.isFinite(Number(input.min)) && input.min !== '' ? Number(input.min) : 0;
  const max = Number.isFinite(Number(input.max)) && input.max !== '' ? Number(input.max) : 100;
  const val = Number.isFinite(Number(input.value)) ? Number(input.value) : min;
  const ratio = max > min ? Math.max(0, Math.min(1, (val - min) / (max - min))) : 0;
  input.style.setProperty('--range-pct', `${(ratio * 100).toFixed(2)}%`);
}

function attachRange(input) {
  if (!(input instanceof HTMLInputElement) || input.type !== 'range' || trackedRanges.has(input)) return;
  trackedRanges.add(input);
  syncRangeProgress(input);
  input.addEventListener('input', () => syncRangeProgress(input));
  input.addEventListener('change', () => syncRangeProgress(input));
}

export function enhanceLiquidControls(root = document) {
  if (!root || typeof root.querySelectorAll !== 'function') return;
  for (const seg of root.querySelectorAll('.segmented')) {
    attachSegmentedLens(seg);
  }
  for (const range of root.querySelectorAll('input[type="range"]')) {
    attachRange(range);
  }
}

function ensureToastStack() {
  if (toastStack && toastStack.isConnected) return toastStack;
  toastStack = document.createElement('div');
  toastStack.className = 'glass-toast-stack';
  toastStack.setAttribute('aria-live', 'polite');
  toastStack.setAttribute('aria-atomic', 'false');
  document.body.append(toastStack);
  return toastStack;
}

export function showGlassToast(message, { tone = 'ok', duration = 2600 } = {}) {
  const text = String(message || '').trim();
  if (!text) return;
  const stack = ensureToastStack();
  while (stack.childElementCount >= 3) {
    stack.firstElementChild?.remove();
  }

  const toast = document.createElement('div');
  toast.className = 'glass-toast';
  toast.dataset.tone = tone;
  toast.setAttribute('role', 'status');

  const dot = document.createElement('span');
  dot.className = 'glass-toast-dot';
  dot.setAttribute('aria-hidden', 'true');

  const label = document.createElement('span');
  label.textContent = text;
  toast.append(dot, label);
  stack.append(toast);

  let timer = 0;
  let remaining = Math.max(1200, duration);
  let startedAt = Date.now();

  const dismiss = () => {
    if (!toast.isConnected) return;
    toast.classList.add('is-leaving');
    setTimeout(() => toast.remove(), 220);
  };

  const scheduleDismiss = () => {
    startedAt = Date.now();
    timer = setTimeout(dismiss, remaining);
  };

  toast.addEventListener('pointerenter', () => {
    if (timer) {
      clearTimeout(timer);
      timer = 0;
      remaining = Math.max(500, remaining - (Date.now() - startedAt));
    }
  });
  toast.addEventListener('pointerleave', scheduleDismiss);
  toast.addEventListener('click', dismiss);
  scheduleDismiss();
}

export function installLiquidUI() {
  if (installed) {
    enhanceLiquidControls(document);
    return;
  }
  installed = true;
  enhanceLiquidControls(document);

  // 监听通过脚本编程修改的 range 重置操作（如外观菜单点击预设或恢复默认）。
  const rangeResetTargets = ['display-top-range', 'display-bottom-range', 'display-side-range', 'display-corner-range'];
  const syncAllRanges = () => {
    for (const range of document.querySelectorAll('input[type="range"]')) {
      syncRangeProgress(range);
    }
  };
  document.addEventListener(
    'click',
    (event) => {
      const target = event.target instanceof Element ? event.target : null;
      if (
        target?.closest(
          '[data-display-preset], #display-reset-btn, [data-glass-preset], #glass-opacity-reset, [data-sound-preset], #tools'
        )
      ) {
        requestAnimationFrame(syncAllRanges);
      }
      if (target?.closest('button, a')) {
        requestAnimationFrame(() => refreshSegmentedLenses(false));
      }
    },
    true
  );

  // 弹窗打开时补扫并重算弹窗内分段透镜（例如更新日志弹窗）。
  const dialogObserver = new MutationObserver((records) => {
    for (const rec of records) {
      if (rec.target instanceof HTMLDialogElement && rec.target.open) {
        enhanceLiquidControls(rec.target);
        requestAnimationFrame(() => refreshSegmentedLenses(true));
      }
    }
  });
  for (const dialog of document.querySelectorAll('dialog')) {
    dialogObserver.observe(dialog, { attributes: true, attributeFilter: ['open'] });
  }

  window.addEventListener(viewEvent, () => {
    requestAnimationFrame(() => {
      refreshSegmentedLenses(true);
      syncAllRanges();
    });
  });
  window.addEventListener(localeEvent, () => {
    requestAnimationFrame(() => refreshSegmentedLenses(true));
  });
  window.addEventListener('resize', () => refreshSegmentedLenses(true), { passive: true });

  // 供调试或其他轻量模块在外观面板展开时刷新滑块位置。
  document.getElementById('display-insets-collapse')?.addEventListener('toggle', () => {
    for (const id of rangeResetTargets) {
      syncRangeProgress(document.getElementById(id));
    }
  });
}
