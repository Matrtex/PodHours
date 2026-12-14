// 问题反馈表单与预填 GitHub Issues 链接生成器。

import { find } from './elements.js';
import { inAndroidApp } from './audio-devices.js';
import { buildDiagnosticExcerpt } from './diagnostics.js';
import { locale, localeEvent, t } from './locale.js';

const issueBaseURL = 'https://github.com/Matrtex/PodHours-PodsStats/issues/new';
const issueTemplate = 'feedback.yml';
const maxFeedbackParamLength = 2400;

const feedbackKindLabels = {
  bug: '问题报错 (Bug) / Bug Report',
  feature: '功能建议 / Feature Request',
  catalog: '设备型号缺失 / 识别错误 (Device Catalog)',
  ui: '界面与体验优化 / UI & UX Polish',
};

const feedbackTitlePrefixes = {
  bug: '[Bug / 问题报错] ',
  feature: '[Feature / 功能建议] ',
  catalog: '[Device / 设备目录] ',
  ui: '[UI / 界面优化] ',
};

function currentVersion() {
  const versionText = document.querySelector('.footer-version')?.textContent?.trim();
  return versionText || 'v3.1.0';
}

function detectCarrier() {
  if (inAndroidApp) return 'PodHours Android';
  if (/Electron/i.test(navigator.userAgent)) {
    return /Mac/i.test(navigator.platform || navigator.userAgent)
      ? 'PodHours Desktop (macOS)'
      : 'PodHours Desktop (Electron)';
  }
  return 'PodHours Web';
}

function detectBrowserHint() {
  const ua = navigator.userAgent;
  if (/Edg\//i.test(ua)) return 'Edge';
  if (/Firefox\//i.test(ua)) return 'Firefox';
  if (/Chrome\//i.test(ua)) return 'Chrome';
  if (/Safari\//i.test(ua)) return 'Safari';
  return 'Browser';
}

export function buildEnvironmentSummary() {
  const carrier = detectCarrier();
  const ver = currentVersion();
  const browser = carrier === 'PodHours Web' ? ` / ${detectBrowserHint()}` : '';
  const theme = document.documentElement.dataset.theme || 'system';
  const viewport = `${window.innerWidth}x${window.innerHeight}`;
  return `${carrier} ${ver}${browser} · ${viewport} · ${locale} · ${theme}`;
}

export function buildFeedbackIssueURL({ kindKey, subject, detail, includeDiagnostics }) {
  const kindOption = feedbackKindLabels[kindKey] ?? feedbackKindLabels.bug;
  const environment = buildEnvironmentSummary();
  const trimmedSubject = (subject || '').trim();
  const titlePrefix = feedbackTitlePrefixes[kindKey] ?? feedbackTitlePrefixes.bug;
  const title = trimmedSubject ? `${titlePrefix}${trimmedSubject}` : titlePrefix;

  let body = (detail || '').trim();
  if (includeDiagnostics) {
    const excerpt = buildDiagnosticExcerpt(1200);
    body = body ? `${body}\n\n${excerpt}` : excerpt;
  }
  if (body.length > maxFeedbackParamLength) {
    body = `${body.slice(0, maxFeedbackParamLength - 32)}\n…（已按链接长度限制截断）`;
  }

  const params = new URLSearchParams({
    template: issueTemplate,
    title,
    kind: kindOption,
    environment,
    feedback: body,
  });
  return `${issueBaseURL}?${params.toString()}`;
}

export function buildFeedbackCopyText({ kindKey, subject, detail, includeDiagnostics }) {
  const kindOption = feedbackKindLabels[kindKey] ?? feedbackKindLabels.bug;
  const parts = [
    `### ${kindOption}${subject ? `: ${subject.trim()}` : ''}`,
    `- Environment: ${buildEnvironmentSummary()}`,
    '',
    (detail || '').trim() || '（请填写具体现象或建议）',
  ];
  if (includeDiagnostics) {
    parts.push('', buildDiagnosticExcerpt(2200));
  }
  return parts.join('\n');
}

export function installFeedbackUI() {
  const dialog = find('feedback-dialog');
  const openBtn = find('open-feedback');
  const diagDialog = find('diagnostics-dialog');
  const diagToFeedbackBtn = find('diag-to-feedback');
  const envPreview = find('feedback-env-preview');
  const kindSelect = find('feedback-kind');
  const subjectInput = find('feedback-subject');
  const detailInput = find('feedback-detail');
  const includeDiagCheck = find('feedback-include-diag');
  const copyBtn = find('feedback-copy');
  const submitLink = find('feedback-submit');
  const statusEl = find('feedback-status');
  if (!dialog || !submitLink) return;

  function syncLinkAndPreview() {
    if (envPreview) envPreview.textContent = buildEnvironmentSummary();
    submitLink.href = buildFeedbackIssueURL({
      kindKey: kindSelect?.value || 'bug',
      subject: subjectInput?.value || '',
      detail: detailInput?.value || '',
      includeDiagnostics: Boolean(includeDiagCheck?.checked),
    });
  }

  let lastFocused = null;
  function openFeedback({ withDiagnostics = false } = {}) {
    lastFocused = document.activeElement instanceof HTMLElement ? document.activeElement : null;
    if (includeDiagCheck && withDiagnostics) {
      includeDiagCheck.checked = true;
    }
    if (statusEl) statusEl.textContent = '';
    syncLinkAndPreview();
    dialog.showModal();
  }

  dialog.addEventListener('close', () => {
    if (lastFocused?.isConnected) lastFocused.focus({ preventScroll: true });
    lastFocused = null;
  });

  openBtn?.addEventListener('click', () => openFeedback({ withDiagnostics: false }));

  diagToFeedbackBtn?.addEventListener('click', () => {
    if (diagDialog?.open) diagDialog.close();
    openFeedback({ withDiagnostics: true });
  });

  for (const el of [kindSelect, subjectInput, detailInput, includeDiagCheck]) {
    el?.addEventListener('input', syncLinkAndPreview);
    el?.addEventListener('change', syncLinkAndPreview);
  }

  copyBtn?.addEventListener('click', async () => {
    const text = buildFeedbackCopyText({
      kindKey: kindSelect?.value || 'bug',
      subject: subjectInput?.value || '',
      detail: detailInput?.value || '',
      includeDiagnostics: Boolean(includeDiagCheck?.checked),
    });
    try {
      await navigator.clipboard.writeText(text);
      if (statusEl) statusEl.textContent = t('已复制反馈内容');
      setTimeout(() => {
        if (statusEl?.textContent === t('已复制反馈内容')) statusEl.textContent = '';
      }, 2000);
    } catch {
      if (statusEl) statusEl.textContent = t('复制受限，可直接点击右侧按钮前往 GitHub 填写');
    }
  });

  submitLink.addEventListener('click', () => {
    syncLinkAndPreview();
  });

  window.addEventListener('podhours:workspace-locked', () => {
    if (dialog.open) dialog.close();
  });
  window.addEventListener(localeEvent, () => {
    if (dialog.open) syncLinkAndPreview();
  });
}
