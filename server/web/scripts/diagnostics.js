// 运行诊断日志中心、隐私声明与许可弹窗交互控制器。

import { find, element } from './elements.js';
import { localeEvent, t } from './locale.js';

const entries = [];
const maxEntries = 200;
const metrics = {
  lastImportMs: 0,
  lastSampleCount: 0,
  catalogLoadMs: 0,
  isSample: false,
};

export function logDiag(level, category, message) {
  entries.push({
    ts: new Date().toISOString(),
    level,
    category,
    message,
  });
  if (entries.length > maxEntries) entries.shift();
}

export function setDiagMetric(patch) {
  Object.assign(metrics, patch);
}

function estimateStorageBytes() {
  try {
    let total = 0;
    for (let i = 0; i < localStorage.length; i += 1) {
      const k = localStorage.key(i) || '';
      const v = localStorage.getItem(k) || '';
      total += (k.length + v.length) * 2;
    }
    return total;
  } catch {
    return 0;
  }
}

export function buildDiagnosticSnapshot() {
  const bytes = estimateStorageBytes();
  const minimal = document.documentElement.dataset.minimalEffects === 'true';
  const mem = performance?.memory?.usedJSHeapSize
    ? `${(performance.memory.usedJSHeapSize / 1048576).toFixed(1)} MB`
    : 'N/A';
  const safeUrl = `${location.origin}${location.pathname}`;
  const lines = [
    '=== PodHours Web 诊断报告 ===',
    `时间: ${new Date().toISOString()}`,
    `地址: ${safeUrl}`,
    `设备屏幕: ${window.innerWidth}×${window.innerHeight} @ DPR ${window.devicePixelRatio || 1}`,
    `内核UA: ${navigator.userAgent}`,
    `WebAudio: ${typeof window.AudioContext === 'function' ? '支持' : '不支持'} | WebAuthn: ${typeof window.PublicKeyCredential === 'function' ? '支持' : '不支持'}`,
    `JS堆内存: ${mem} | LocalStorage占用: ${(bytes / 1024).toFixed(1)} KB`,
    `省电极简模式: ${minimal ? '已开启' : '关闭'}`,
    `最近报告解析: ${metrics.lastSampleCount} 条 (${metrics.lastImportMs} ms, ${metrics.isSample ? '示例数据' : '真实文件'}) | 目录加载: ${metrics.catalogLoadMs} ms`,
    '----------------------------------------',
    ...entries.map((e) => `[${e.ts}] [${e.level}] [${e.category}] ${e.message}`),
  ];
  return lines.join('\n');
}

export function buildDiagnosticExcerpt(maxLength = 1200) {
  const minimal = document.documentElement.dataset.minimalEffects === 'true';
  const header = [
    `Render: ${minimal ? 'Minimal' : 'Standard'} | Samples: ${metrics.lastSampleCount} (${metrics.lastImportMs}ms)`,
    `Catalog: ${metrics.catalogLoadMs}ms | Logs: ${entries.length}`,
  ].join('\n');
  const recent = entries.slice(-12).map((e) => `[${e.ts.slice(11, 19)}] [${e.level}] ${e.category}: ${e.message}`);
  const combined = ['```text', header, ...recent, '```'].join('\n');
  if (combined.length <= maxLength) return combined;
  return `${combined.slice(0, Math.max(0, maxLength - 8))}\n...\n\`\`\``;
}

export function installDiagnosticsUI() {
  const openBtn = find('open-diagnostics');
  const dialog = find('diagnostics-dialog');
  const summary = find('diag-summary');
  const list = find('diag-list');
  const copyBtn = find('diag-copy');
  const downloadBtn = find('diag-download');
  const clearBtn = find('diag-clear');
  if (!openBtn || !dialog) return;

  logDiag('INFO', 'Boot', `Web 工作台初始化完成 (${window.innerWidth}x${window.innerHeight})`);

  function render() {
    const bytes = estimateStorageBytes();
    const minimal = document.documentElement.dataset.minimalEffects === 'true';
    const items = [
      [t('运行模式'), t(minimal ? '省电极简模式' : '液态玻璃标准')],
      [t('最近分析耗时'), metrics.lastImportMs ? `${metrics.lastImportMs} ms` : '—'],
      [t('LocalStorage 占用'), `${(bytes / 1024).toFixed(1)} KB`],
      [t('日志条数'), `${entries.length}`],
    ];
    summary.replaceChildren(
      ...items.map(([k, v]) => {
        const box = element('div', undefined, 'diag-stat-box');
        box.append(element('dt', k), element('dd', v));
        return box;
      })
    );

    if (!entries.length) {
      list.replaceChildren(element('p', t('暂无诊断日志。'), 'muted'));
      return;
    }
    list.replaceChildren(
      ...entries
        .slice()
        .reverse()
        .map((e) => {
          const row = element('div', undefined, 'diag-log-row');
          const head = element('div', undefined, 'diag-log-head');
          head.append(
            element('span', e.level, `diag-badge is-${e.level.toLowerCase()}`),
            element('strong', e.category),
            element('small', e.ts.slice(11, 19), 'muted')
          );
          row.append(head, element('p', e.message));
          return row;
        })
    );
  }

  let lastDiagTrigger = null;
  openBtn.addEventListener('click', () => {
    lastDiagTrigger = document.activeElement instanceof HTMLElement ? document.activeElement : openBtn;
    render();
    dialog.showModal();
  });
  dialog.addEventListener('close', () => {
    if (lastDiagTrigger?.isConnected) lastDiagTrigger.focus({ preventScroll: true });
    lastDiagTrigger = null;
  });

  copyBtn?.addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(buildDiagnosticSnapshot());
      copyBtn.textContent = t('已复制诊断文本');
      setTimeout(() => {
        copyBtn.textContent = t('复制诊断日志');
      }, 1800);
    } catch {
      copyBtn.textContent = t('复制受限，请直接导出 .log');
    }
  });

  downloadBtn?.addEventListener('click', () => {
    const blob = new Blob([buildDiagnosticSnapshot()], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = element('a');
    a.href = url;
    a.download = 'PodHours-Web-Diagnostics.log';
    a.click();
    setTimeout(() => URL.revokeObjectURL(url), 10_000);
  });

  clearBtn?.addEventListener('click', () => {
    entries.length = 0;
    logDiag('INFO', 'System', '用户已手动清空 Web 诊断日志');
    render();
  });

  window.addEventListener('podhours:workspace-locked', () => {
    if (dialog.open) dialog.close();
  });
  window.addEventListener(localeEvent, () => {
    if (dialog.open) render();
  });

  const licensesBtn = find('open-licenses');
  const licensesDialog = find('licenses-dialog');
  if (licensesBtn && licensesDialog) {
    let lastLicenseTrigger = null;
    licensesBtn.addEventListener('click', () => {
      lastLicenseTrigger = document.activeElement instanceof HTMLElement ? document.activeElement : licensesBtn;
      licensesDialog.showModal();
    });
    licensesDialog.addEventListener('close', () => {
      if (lastLicenseTrigger?.isConnected) lastLicenseTrigger.focus({ preventScroll: true });
      lastLicenseTrigger = null;
    });
    window.addEventListener('podhours:workspace-locked', () => {
      if (licensesDialog.open) licensesDialog.close();
    });
  }

  const privacyBtn = find('open-privacy');
  const privacyDialog = find('privacy-dialog');
  if (privacyDialog) {
    let lastPrivacyTrigger = null;
    const openPrivacy = () => {
      lastPrivacyTrigger = document.activeElement instanceof HTMLElement ? document.activeElement : privacyBtn;
      if (!privacyDialog.open) privacyDialog.showModal();
    };
    privacyBtn?.addEventListener('click', openPrivacy);
    window.podHoursOpenPrivacy = openPrivacy;
    privacyDialog.addEventListener('close', () => {
      if (lastPrivacyTrigger?.isConnected) lastPrivacyTrigger.focus({ preventScroll: true });
      lastPrivacyTrigger = null;
    });
    window.addEventListener('podhours:workspace-locked', () => {
      if (privacyDialog.open) privacyDialog.close();
    });
  }
}
