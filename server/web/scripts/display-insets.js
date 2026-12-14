// 异形屏刘海/挖孔与圆角安全区自动探针及手动边距微调。

import { localeEvent, t } from './locale.js';

const STORAGE_KEY = 'podhours.web.displayInsets.v1';

const PRESETS = {
  standard: { auto: true, top: 0, bottom: 0, side: 0, corner: 0 },
  cutout: { auto: true, top: 12, bottom: 4, side: 12, corner: 8 },
  rcorner: { auto: true, top: 6, bottom: 10, side: 14, corner: 16 },
  compact: { auto: false, top: 6, bottom: 6, side: 6, corner: 6 },
};

function clampPx(value, max) {
  const num = Number(value);
  if (!Number.isFinite(num)) return 0;
  return Math.max(0, Math.min(max, Math.round(num)));
}

function readSavedConfig() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return { ...PRESETS.standard, preset: 'standard' };
    const parsed = JSON.parse(raw);
    const auto = parsed?.auto !== false;
    const top = clampPx(parsed?.top, 48);
    const bottom = clampPx(parsed?.bottom, 40);
    const side = clampPx(parsed?.side, 44);
    const corner = clampPx(parsed?.corner, 32);
    const preset = typeof parsed?.preset === 'string' ? parsed.preset : 'custom';
    return { auto, top, bottom, side, corner, preset };
  } catch {
    return { ...PRESETS.standard, preset: 'standard' };
  }
}

function writeSavedConfig(config) {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(config));
  } catch {
    // 隐私模式禁用存储时保留当前会话设置
  }
}

function detectMatchingPreset(config) {
  for (const [name, p] of Object.entries(PRESETS)) {
    if (
      p.auto === config.auto &&
      p.top === config.top &&
      p.bottom === config.bottom &&
      p.side === config.side &&
      p.corner === config.corner
    ) {
      return name;
    }
  }
  return 'custom';
}

// 管理全端统一异形屏（刘海 / 挖孔 / R 角）自动安全区接收、手动调节及安全框实时预览。
export function installDisplayInsets({ announceA11y } = {}) {
  const root = document.documentElement;
  const collapse = document.getElementById('display-insets-collapse');
  const collapseSummary = collapse?.querySelector('summary');
  const badgeNode = document.getElementById('display-insets-badge');
  const probeNode = document.getElementById('display-insets-probe');
  const autoToggle = document.getElementById('display-auto-toggle');
  const presetBtns = [...document.querySelectorAll('[data-display-preset]')];
  const topRange = document.getElementById('display-top-range');
  const bottomRange = document.getElementById('display-bottom-range');
  const sideRange = document.getElementById('display-side-range');
  const cornerRange = document.getElementById('display-corner-range');
  const topVal = document.getElementById('display-top-val');
  const bottomVal = document.getElementById('display-bottom-val');
  const sideVal = document.getElementById('display-side-val');
  const cornerVal = document.getElementById('display-corner-val');
  const previewBtn = document.getElementById('display-preview-btn');
  const resetBtn = document.getElementById('display-reset-btn');
  const previewFrame = document.getElementById('safe-area-preview-frame');

  let config = readSavedConfig();
  let nativeInfo = {
    source: '',
    top: 0,
    right: 0,
    bottom: 0,
    left: 0,
    corner: 0,
    cutout: false,
  };
  let previewTimer = 0;

  function flashPreview(durationMs = 1600) {
    if (!previewFrame) return;
    previewFrame.hidden = false;
    clearTimeout(previewTimer);
    previewTimer = window.setTimeout(() => {
      previewFrame.hidden = true;
    }, durationMs);
  }

  function applyVars() {
    root.dataset.safeAuto = String(config.auto);
    root.style.setProperty('--manual-safe-top', `${config.top}px`);
    root.style.setProperty('--manual-safe-bottom', `${config.bottom}px`);
    root.style.setProperty('--manual-safe-left', `${config.side}px`);
    root.style.setProperty('--manual-safe-right', `${config.side}px`);
    root.style.setProperty('--manual-corner-pad', `${config.corner}px`);

    root.style.setProperty('--native-safe-top', `${nativeInfo.top}px`);
    root.style.setProperty('--native-safe-right', `${nativeInfo.right}px`);
    root.style.setProperty('--native-safe-bottom', `${nativeInfo.bottom}px`);
    root.style.setProperty('--native-safe-left', `${nativeInfo.left}px`);
    root.style.setProperty('--native-corner-pad', `${nativeInfo.corner}px`);
  }

  function renderProbeStatus() {
    if (!probeNode) return;
    if (!config.auto) {
      probeNode.textContent = t('已关闭自动适配，仅应用手动设定的安全边距');
      return;
    }
    if (nativeInfo.source) {
      const hasMetrics =
        nativeInfo.top > 0 ||
        nativeInfo.bottom > 0 ||
        nativeInfo.left > 0 ||
        nativeInfo.right > 0 ||
        nativeInfo.corner > 0;
      if (hasMetrics) {
        const sideMax = Math.max(nativeInfo.left, nativeInfo.right);
        probeNode.textContent = t('{source} · 上 {top} / 下 {bottom} / 侧 {side} / R角 {corner} px', {
          source: t(nativeInfo.source),
          top: nativeInfo.top,
          bottom: nativeInfo.bottom,
          side: sideMax,
          corner: nativeInfo.corner,
        });
        return;
      }
      probeNode.textContent = t('{source} · 已启用自适应安全区', { source: t(nativeInfo.source) });
      return;
    }
    probeNode.textContent = t('已启用系统自动安全区与 R 角避让');
  }

  function syncUI() {
    const matched = detectMatchingPreset(config);
    config.preset = matched;
    autoToggle?.setAttribute('aria-pressed', String(config.auto));
    if (topRange) topRange.value = String(config.top);
    if (bottomRange) bottomRange.value = String(config.bottom);
    if (sideRange) sideRange.value = String(config.side);
    if (cornerRange) cornerRange.value = String(config.corner);

    if (topVal) topVal.textContent = `${config.top} px`;
    if (bottomVal) bottomVal.textContent = `${config.bottom} px`;
    if (sideVal) sideVal.textContent = `${config.side} px`;
    if (cornerVal) cornerVal.textContent = `${config.corner} px`;

    for (const btn of presetBtns) {
      btn.setAttribute('aria-pressed', String(btn.dataset.displayPreset === matched));
    }

    if (badgeNode) {
      const hasExtra = config.top > 0 || config.bottom > 0 || config.side > 0 || config.corner > 0;
      if (!config.auto) badgeNode.textContent = t('手动');
      else if (hasExtra) badgeNode.textContent = t('自动+微调');
      else badgeNode.textContent = t('自动');
    }
    renderProbeStatus();
  }

  function commit(withPreview = true) {
    applyVars();
    syncUI();
    writeSavedConfig(config);
    if (withPreview) flashPreview();
  }

  function setNativeInsets(raw) {
    let payload = raw;
    if (typeof payload === 'string') {
      try {
        payload = JSON.parse(payload);
      } catch {
        return;
      }
    }
    if (!payload || typeof payload !== 'object') return;
    nativeInfo = {
      source: typeof payload.source === 'string' ? payload.source : nativeInfo.source,
      top: clampPx(payload.top, 120),
      right: clampPx(payload.right, 120),
      bottom: clampPx(payload.bottom, 120),
      left: clampPx(payload.left, 120),
      corner: clampPx(payload.corner, 48),
      cutout: Boolean(payload.cutout),
    };
    applyVars();
    renderProbeStatus();
  }

  // 暴露跨端标准入口供 Android WebView、HarmonyOS ArkWeb 与桌面 Electron 直接注入异形屏几何数据。
  window.PodHoursDisplay = {
    setNativeInsets,
    getConfig: () => ({ ...config }),
    flashPreview,
    onmessage: (event) => setNativeInsets(event?.data ?? event),
  };

  window.addEventListener('podhours:display-insets', (event) => {
    setNativeInsets(event?.detail);
  });

  if (typeof window.podHoursDesktop?.onDisplayInsets === 'function') {
    window.podHoursDesktop.onDisplayInsets((payload) => setNativeInsets(payload));
  }
  if (typeof window.podHoursDesktop?.probeDisplayInsets === 'function') {
    void window.podHoursDesktop
      .probeDisplayInsets()
      .then((payload) => {
        if (payload) setNativeInsets(payload);
      })
      .catch(() => {});
  }

  collapse?.addEventListener('toggle', () => {
    collapseSummary?.setAttribute('aria-expanded', String(collapse.open));
  });

  autoToggle?.addEventListener('click', () => {
    config.auto = !config.auto;
    commit(true);
    announceA11y?.(`${t('自动适配刘海/挖孔/R角')} · ${t(config.auto ? '已开启' : '已关闭')}`);
  });

  for (const btn of presetBtns) {
    btn.addEventListener('click', () => {
      const key = btn.dataset.displayPreset;
      const preset = PRESETS[key];
      if (!preset) return;
      config = { ...preset, preset: key };
      commit(true);
      announceA11y?.(`${t('异形屏与边距')} · ${btn.textContent.trim()}`);
    });
  }

  const bindRange = (input, key, max) => {
    input?.addEventListener('input', () => {
      config[key] = clampPx(input.value, max);
      commit(true);
    });
  };
  bindRange(topRange, 'top', 48);
  bindRange(bottomRange, 'bottom', 40);
  bindRange(sideRange, 'side', 44);
  bindRange(cornerRange, 'corner', 32);

  previewBtn?.addEventListener('click', () => {
    flashPreview(2200);
    announceA11y?.(t('正在预览屏幕安全区边界'));
  });

  resetBtn?.addEventListener('click', () => {
    config = { ...PRESETS.standard, preset: 'standard' };
    commit(true);
    announceA11y?.(`${t('异形屏与边距')} · ${t('恢复默认')}`);
  });

  window.addEventListener(localeEvent, () => syncUI());

  applyVars();
  syncUI();
}
