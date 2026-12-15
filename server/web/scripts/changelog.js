// 在线更新日志弹窗与版本检查（优先读取服务端，失败自动回退 GitHub 与内置目录）。

import { element, find } from './elements.js';
import { inAndroidApp, inHarmonyApp, inNativeApp } from './audio-devices.js';
import { showGlassToast } from './liquid-ui.js';
import { locale, localeEvent, t } from './locale.js';
import { changelogData } from './changelog-data.js';
import {
  formatStage,
  isMajorVersion,
  parseReleaseBulletsForLocale,
  pickDirectInstallerAsset,
  sanitizeReleaseAssets,
  smartDownloadRelease,
} from './release-download.js';

const repoSlug = 'Matrtex/PodHours-PodsStats';
const repoBase = `https://github.com/${repoSlug}`;
const githubReleasesApi = `https://api.github.com/repos/${repoSlug}/releases?per_page=20`;
const CACHE_TTL_MS = 10 * 60 * 1000;
const AUTO_CHECK_KEY = 'podhours.web.autoCheckUpdates';
const DISMISSED_UPDATE_KEY = 'podhours.web.dismissedUpdate';

const inDesktopApp =
  Boolean(window.podHoursDesktop) || location.protocol === 'podhours:' || /Electron/i.test(navigator.userAgent);

function isAppShell() {
  return inNativeApp || inDesktopApp;
}

function isAutoCheckEnabled() {
  try {
    const raw = localStorage.getItem(AUTO_CHECK_KEY);
    return raw === null ? true : raw === 'true';
  } catch {
    return true;
  }
}

function setAutoCheckEnabled(enabled) {
  try {
    localStorage.setItem(AUTO_CHECK_KEY, String(Boolean(enabled)));
  } catch {
    // 隐私模式忽略本地存储
  }
}

function isNewerVersion(remote, installed) {
  const a = normalizeVersion(remote)
    .split('.')
    .map((n) => Number.parseInt(n, 10) || 0);
  const b = normalizeVersion(installed)
    .split('.')
    .map((n) => Number.parseInt(n, 10) || 0);
  const len = Math.max(a.length, b.length);
  for (let i = 0; i < len; i += 1) {
    const va = a[i] || 0;
    const vb = b[i] || 0;
    if (va !== vb) return va > vb;
  }
  return false;
}

const rawApiOrigin = (document.querySelector('meta[name="podhours-api-origin"]')?.getAttribute('content') || '')
  .trim()
  .replace(/\/+$/, '');
const rawFallbackOrigin = (document.querySelector('meta[name="podhours-api-fallback"]')?.getAttribute('content') || '')
  .trim()
  .replace(/\/+$/, '');
const primaryApiOrigin = rawApiOrigin && rawApiOrigin !== location.origin ? rawApiOrigin : '';
const fallbackApiOrigin = rawFallbackOrigin && rawFallbackOrigin !== location.origin ? rawFallbackOrigin : '';

let onlineReleases = [];
let onlineSource = 'bundled'; // 'server' | 'github' | 'bundled'
let lastFetchedAt = 0;
let pendingFetch = null;

function currentVersion() {
  const text = document.querySelector('.footer-version')?.textContent?.trim();
  return text ? text.replace(/^v/i, '') : '3.2.0';
}

function detectPlatformLabel() {
  if (inHarmonyApp) return 'HarmonyOS';
  if (inAndroidApp) return 'Android';
  if (inDesktopApp) {
    return /Mac/i.test(navigator.platform || navigator.userAgent) ? 'Desktop (macOS)' : 'Desktop (Electron)';
  }
  return 'Web';
}

function localizedField(map, fallbackKey = 'en') {
  return map[locale] ?? map[fallbackKey] ?? map['zh-CN'];
}

function normalizeVersion(tag) {
  return String(tag || '')
    .trim()
    .replace(/^v/i, '');
}

function serverReleaseEndpoints() {
  const urls = [];
  if (primaryApiOrigin) {
    urls.push({ url: `${primaryApiOrigin}/api/v2/releases`, crossOrigin: true });
  } else {
    urls.push({ url: '/api/v2/releases', crossOrigin: false });
  }
  if (fallbackApiOrigin && fallbackApiOrigin !== primaryApiOrigin) {
    urls.push({ url: `${fallbackApiOrigin}/api/v2/releases`, crossOrigin: true });
  }
  return urls;
}

function sanitizeReleases(list) {
  if (!Array.isArray(list)) return [];
  return list
    .filter((item) => item && typeof item === 'object' && !item.draft && !item.prerelease && item.tag_name)
    .map((item) => ({
      tag_name: String(item.tag_name).trim(),
      name: String(item.name || '').trim(),
      body: String(item.body || ''),
      published_at: String(item.published_at || '').trim(),
      html_url: String(item.html_url || '').trim(),
      assets: sanitizeReleaseAssets(item.assets),
    }));
}

async function fetchWithTimeout(url, options, timeoutMs = 8000) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, { ...options, signal: controller.signal });
  } finally {
    clearTimeout(timer);
  }
}

/** 优先从服务器 /api/v2/releases 拉取，不可达时直连 GitHub Releases API 兜底，最后回退本地内置目录。 */
async function refreshOnlineReleases(force = false) {
  if (!force && onlineReleases.length > 0 && Date.now() - lastFetchedAt < CACHE_TTL_MS) {
    return onlineSource;
  }
  if (pendingFetch) return pendingFetch;

  pendingFetch = (async () => {
    // 1) 优先从 PodHours 服务器读取（服务端已聚合缓存 GitHub Releases）
    for (const target of serverReleaseEndpoints()) {
      try {
        const res = await fetchWithTimeout(
          target.url,
          {
            cache: 'no-store',
            mode: target.crossOrigin ? 'cors' : 'same-origin',
            credentials: 'omit',
            headers: { Accept: 'application/json' },
          },
          7000
        );
        if (!res.ok) continue;
        const payload = await res.json();
        const items = sanitizeReleases(Array.isArray(payload) ? payload : payload?.releases);
        if (items.length > 0) {
          onlineReleases = items;
          onlineSource = payload?.source === 'github' ? 'github' : 'server';
          lastFetchedAt = Date.now();
          return onlineSource;
        }
      } catch {
        // 服务器不可用时尝试下一节点或直连 GitHub 兜底
      }
    }

    // 2) 服务器不可用时，直连 GitHub Releases API 兜底
    try {
      const ghRes = await fetchWithTimeout(
        githubReleasesApi,
        {
          cache: 'no-store',
          mode: 'cors',
          credentials: 'omit',
          headers: { Accept: 'application/vnd.github+json' },
        },
        9000
      );
      if (ghRes.ok) {
        const raw = await ghRes.json();
        const items = sanitizeReleases(raw);
        if (items.length > 0) {
          onlineReleases = items;
          onlineSource = 'github';
          lastFetchedAt = Date.now();
          return onlineSource;
        }
      }
    } catch {
      // 纯离线环境自动回退内置日志
    }

    if (onlineReleases.length === 0) onlineSource = 'bundled';
    return onlineSource;
  })();

  try {
    return await pendingFetch;
  } finally {
    pendingFetch = null;
  }
}

function buildMergedEntries() {
  const builtInByVersion = new Map(changelogData.map((item) => [item.version, item]));
  const seenVersions = new Set();
  const entries = [];

  // 优先展示在线获取到的版本与正文（在线优先）
  for (const rel of onlineReleases) {
    const version = normalizeVersion(rel.tag_name);
    if (!version || seenVersions.has(version)) continue;
    seenVersions.add(version);
    const seed = builtInByVersion.get(version);
    const parsedBullets = parseReleaseBulletsForLocale(rel.body, locale);
    const fallbackTitle = seed ? localizedField(seed.titles) : `PodHours v${version}`;
    const title = rel.name && !/^podhours\s*\/?\s*podsstats\s*v?[\d.]+$/i.test(rel.name) ? rel.name : fallbackTitle;
    const items = parsedBullets.length > 0 ? parsedBullets : seed ? localizedField(seed.items) : [];
    entries.push({
      version,
      tagName: rel.tag_name,
      stage: formatStage(rel.published_at) || seed?.stage || 'GitHub',
      major: isMajorVersion(version),
      title,
      items,
      url: rel.html_url || `${repoBase}/releases/tag/${rel.tag_name}`,
      assets: Array.isArray(rel.assets) ? rel.assets : [],
      isOnline: true,
    });
  }

  // 补充在线列表未包含的历史早期版本，或离线时作为兜底目录
  for (const seed of changelogData) {
    if (seenVersions.has(seed.version)) continue;
    entries.push({
      version: seed.version,
      tagName: `v${seed.version}`,
      stage: seed.stage,
      major: isMajorVersion(seed.version),
      title: localizedField(seed.titles),
      items: localizedField(seed.items),
      url: `${repoBase}/releases/tag/v${seed.version}`,
      assets: [],
      isOnline: false,
    });
  }
  return entries;
}

export async function getReleaseOverview(force = false) {
  await refreshOnlineReleases(force);
  const merged = buildMergedEntries();
  return {
    source: onlineSource,
    installed: currentVersion(),
    latest: merged[0] || null,
    recent: merged.slice(0, 3),
  };
}

function sourceLabelText() {
  if (onlineSource === 'server') return t('在线 · 服务器');
  if (onlineSource === 'github') return t('在线 · GitHub');
  return t('离线内置');
}

export function installChangelogUI() {
  const dialog = find('changelog-dialog');
  if (!dialog) return;

  const list = find('changelog-list');
  const empty = find('changelog-empty');
  const searchInput = find('changelog-search');
  const filterAllBtn = find('changelog-filter-all');
  const filterMajorBtn = find('changelog-filter-major');
  const envSummary = find('changelog-env-summary');
  const statusEl = find('changelog-status');
  const triggers = [find('open-changelog'), find('open-changelog-badge'), find('open-changelog-btn')].filter(Boolean);

  let mode = 'all';

  function updateSummary() {
    if (!envSummary) return;
    envSummary.textContent = `v${currentVersion()} · PodHours ${detectPlatformLabel()} · ${sourceLabelText()}`;
  }

  function render() {
    if (!list) return;
    updateSummary();
    const installed = currentVersion();
    const query = (searchInput?.value || '').trim().toLowerCase();
    const merged = buildMergedEntries();

    const filtered = merged.filter((entry) => {
      if (mode === 'major' && !entry.major) return false;
      if (!query) return true;
      const title = entry.title.toLowerCase();
      const items = entry.items.join(' ').toLowerCase();
      return (
        entry.version.toLowerCase().includes(query) ||
        `v${entry.version}`.toLowerCase().includes(query) ||
        title.includes(query) ||
        items.includes(query)
      );
    });

    list.replaceChildren(
      ...filtered.map((entry) => {
        const isCurrent = entry.version === installed;
        const card = element('article', undefined, `changelog-card${isCurrent ? ' is-current' : ''}`);

        const head = element('div', undefined, 'changelog-card-head');
        const left = element('div', undefined, 'changelog-card-left');
        left.append(element('span', `v${entry.version}`, 'changelog-ver-pill'));
        if (isCurrent) {
          left.append(element('span', t('当前版本'), 'changelog-tag-pill is-current'));
        } else {
          left.append(element('span', t(entry.major ? '大版本' : '维护修复'), 'changelog-tag-pill'));
        }

        const right = element('div', undefined, 'changelog-card-right');
        right.append(element('span', entry.stage, 'changelog-stage'));
        const tagLink = element('a', undefined, 'changelog-tag-link');
        tagLink.href = entry.url;
        tagLink.target = '_blank';
        tagLink.rel = 'noopener noreferrer';
        tagLink.setAttribute('aria-label', t('在 GitHub 查看此版本'));
        tagLink.title = t('在 GitHub 查看此版本');
        tagLink.textContent = '↗';
        right.append(tagLink);

        head.append(left, right);

        const title = element('h3', entry.title, 'changelog-card-title');
        const ul = element('ul', undefined, 'changelog-bullets');
        for (const item of entry.items) {
          ul.append(element('li', item));
        }

        const cardFoot = element('div', undefined, 'changelog-card-foot');
        const copyBtn = element('button', t('复制更新摘要'), 'button button-quiet button-small changelog-copy-btn');
        copyBtn.type = 'button';
        copyBtn.addEventListener('click', async () => {
          const text = `PodHours v${entry.version} (${entry.stage})\n${entry.title}\n${entry.items.map((x) => `- ${x}`).join('\n')}`;
          try {
            await navigator.clipboard.writeText(text);
            const okMsg = t('已复制更新摘要');
            showGlassToast(okMsg);
            if (statusEl) statusEl.textContent = okMsg;
          } catch {
            if (statusEl) statusEl.textContent = t('复制受限，可直接前往 GitHub 查看');
          }
        });
        cardFoot.append(copyBtn);
        if (entry.isOnline && pickDirectInstallerAsset(entry)) {
          const dlBtn = element('button', t('下载安装包'), 'button button-secondary button-small');
          dlBtn.type = 'button';
          dlBtn.addEventListener('click', () => {
            void triggerSmartDownload(entry, dlBtn);
          });
          cardFoot.append(dlBtn);
        }

        card.append(head, title, ul, cardFoot);
        return card;
      })
    );

    if (empty) empty.hidden = filtered.length > 0;
  }

  function setFilter(nextMode) {
    mode = nextMode;
    filterAllBtn?.setAttribute('aria-pressed', String(nextMode === 'all'));
    filterMajorBtn?.setAttribute('aria-pressed', String(nextMode === 'major'));
    render();
  }

  let latestUpdateEntry = null;
  let lastFocused = null;
  let updateControlsMounted = false;
  let autoCheckLabelSpan = null;
  let checkUpdateBtn = null;
  let downloadUpdateBtn = null;

  async function triggerSmartDownload(entry, btn) {
    if (!entry) return;
    if (btn) btn.disabled = true;
    const probingText = t('正在探测 GitHub 直连…');
    if (statusEl) statusEl.textContent = probingText;
    try {
      const outcome = await smartDownloadRelease(entry);
      const msg =
        outcome?.mode === 'direct' ? t('已开始直连 GitHub 下载安装包') : t('未能直连 GitHub 下载，已跳转 Release 页面');
      if (statusEl) statusEl.textContent = msg;
      showGlassToast(msg);
    } catch {
      window.open(entry.url || `${repoBase}/releases`, '_blank', 'noopener,noreferrer');
    } finally {
      if (btn) btn.disabled = false;
    }
  }

  function syncUpdateControlsLocale() {
    if (autoCheckLabelSpan) autoCheckLabelSpan.textContent = t('进入应用自动检查更新');
    if (checkUpdateBtn) checkUpdateBtn.textContent = t('检查更新');
    if (downloadUpdateBtn) downloadUpdateBtn.textContent = t('下载新版本');
  }

  function ensureUpdateControls() {
    if (updateControlsMounted) return;
    const body = dialog.querySelector('.changelog-body');
    const envBox = dialog.querySelector('.feedback-env-box');
    if (!body || !envBox) return;
    updateControlsMounted = true;

    const appShell = isAppShell();
    const bar = element('div', undefined, 'changelog-update-bar');
    bar.style.display = 'flex';
    bar.style.flexWrap = 'wrap';
    bar.style.alignItems = 'center';
    bar.style.justifyContent = appShell ? 'space-between' : 'flex-end';
    bar.style.gap = '10px';
    bar.style.marginBottom = '10px';

    const actions = element('div');
    actions.style.display = 'flex';
    actions.style.gap = '8px';

    downloadUpdateBtn = element('button', t('下载新版本'), 'button button-primary button-small');
    downloadUpdateBtn.type = 'button';
    downloadUpdateBtn.hidden = true;
    downloadUpdateBtn.addEventListener('click', () => {
      if (latestUpdateEntry) void triggerSmartDownload(latestUpdateEntry, downloadUpdateBtn);
    });

    checkUpdateBtn = element('button', t('检查更新'), 'button button-secondary button-small');
    checkUpdateBtn.type = 'button';
    checkUpdateBtn.addEventListener('click', () => {
      void runUpdateCheck(true);
    });

    actions.append(downloadUpdateBtn, checkUpdateBtn);
    // 仅桌面与原生应用壳提供开机自动检查更新开关，纯网页端每次打开即为最新资源无需此选项。
    if (appShell) {
      const label = document.createElement('label');
      label.className = 'tool-checkbox';
      const cb = document.createElement('input');
      cb.type = 'checkbox';
      cb.checked = isAutoCheckEnabled();
      cb.addEventListener('change', () => setAutoCheckEnabled(cb.checked));
      autoCheckLabelSpan = element('span', t('进入应用自动检查更新'));
      label.append(cb, autoCheckLabelSpan);
      bar.append(label, actions);
    } else {
      autoCheckLabelSpan = null;
      bar.append(actions);
    }
    envBox.after(bar);
  }

  async function runUpdateCheck(userInitiated) {
    ensureUpdateControls();
    if (userInitiated) {
      if (!dialog.open) {
        render();
        dialog.showModal();
      }
      if (statusEl) statusEl.textContent = t('正在检查更新…');
    }
    await refreshOnlineReleases(true);
    const installed = currentVersion();
    const latest = onlineReleases[0];
    const latestVersion = latest ? normalizeVersion(latest.tag_name) : '';
    render();
    if (latestVersion && isNewerVersion(latestVersion, installed)) {
      latestUpdateEntry = buildMergedEntries().find((item) => item.version === latestVersion) || {
        version: latestVersion,
        tagName: latest.tag_name,
        url: latest.html_url || `${repoBase}/releases/tag/${latest.tag_name}`,
        assets: latest.assets || [],
        isOnline: true,
      };
      if (downloadUpdateBtn) downloadUpdateBtn.hidden = false;
      if (!userInitiated) {
        try {
          if (localStorage.getItem(DISMISSED_UPDATE_KEY) === latestVersion) return;
        } catch {}
        if (!dialog.open) dialog.showModal();
      }
      if (statusEl) {
        statusEl.textContent = t(
          '发现新版本 v{latest}（当前 v{current}），可点击上方「下载新版本」自动直连下载或前往 Release。',
          {
            latest: latestVersion,
            current: installed,
          }
        );
      }
      try {
        if (!userInitiated) localStorage.setItem(DISMISSED_UPDATE_KEY, latestVersion);
      } catch {}
    } else {
      latestUpdateEntry = null;
      if (downloadUpdateBtn) downloadUpdateBtn.hidden = true;
      if (userInitiated && statusEl) {
        statusEl.textContent =
          onlineSource === 'bundled'
            ? t('未能联网检查更新，请稍后重试。')
            : t('当前 v{current} 已是最新版本（{source}）。', {
                current: installed,
                source: sourceLabelText(),
              });
      }
    }
  }

  function openChangelog() {
    ensureUpdateControls();
    lastFocused = document.activeElement instanceof HTMLElement ? document.activeElement : null;
    render();
    if (!dialog.open) dialog.showModal();
    if (onlineReleases.length === 0 && statusEl) {
      statusEl.textContent = t('正在同步在线更新日志…');
    }
    void refreshOnlineReleases().then(() => {
      if (statusEl && statusEl.textContent === t('正在同步在线更新日志…')) {
        statusEl.textContent = '';
      }
      render();
    });
  }

  // 允许桌面客户端菜单或外部桥接直接呼出应用内更新日志与检查更新
  window.podHoursOpenChangelog = openChangelog;
  window.podHoursCheckUpdates = () => {
    void runUpdateCheck(true);
  };

  if (isAppShell() && isAutoCheckEnabled()) {
    setTimeout(() => {
      void runUpdateCheck(false);
    }, 1800);
  }

  for (const trigger of triggers) {
    trigger.addEventListener('click', openChangelog);
  }
  searchInput?.addEventListener('input', render);
  filterAllBtn?.addEventListener('click', () => setFilter('all'));
  filterMajorBtn?.addEventListener('click', () => setFilter('major'));
  dialog.addEventListener('close', () => {
    if (statusEl) statusEl.textContent = '';
    if (lastFocused?.isConnected) lastFocused.focus({ preventScroll: true });
    lastFocused = null;
  });
  window.addEventListener(localeEvent, () => {
    syncUpdateControlsLocale();
    render();
  });

  render();
}
