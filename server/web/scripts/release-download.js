// 版本安装包匹配、智能直连下载与 Release 正文多语言解析。

import { inAndroidApp } from './audio-devices.js';

const REPO_SLUG = 'Matrtex/PodHours-PodsStats';
const RELEASES_BASE = `https://github.com/${REPO_SLUG}/releases`;

export function isMajorVersion(version) {
  const parts = String(version || '').split('.');
  return parts.length >= 2 && parts[1] === '0' && (parts.length < 3 || parts[2] === '0');
}

export function formatStage(publishedAt) {
  const raw = String(publishedAt || '').trim();
  return raw.length >= 7 ? raw.slice(0, 7) : 'GitHub';
}

function cleanMarkdownLine(line) {
  return line
    .replace(/^[-*•]\s+/, '')
    .replace(/^\d+\.\s+/, '')
    .replace(/\*\*(.+?)\*\*/g, '$1')
    .replace(/`([^`]+)`/g, '$1')
    .trim();
}

// 按当前界面语种优先抽取 GitHub Release 正文中对应的多语言分节，避免混排中英文。
export function parseReleaseBulletsForLocale(body, currentLang) {
  const raw = String(body || '')
    .replace(/\r\n/g, '\n')
    .trim();
  if (!raw) return [];

  const sections = [];
  let activeHeading = '';
  let activeLines = [];
  for (const line of raw.split('\n')) {
    const trimmed = line.trim();
    if (/^###\s+/.test(trimmed)) {
      if (activeLines.length) sections.push({ heading: activeHeading, lines: activeLines });
      activeHeading = trimmed
        .replace(/^###\s+/, '')
        .trim()
        .toLowerCase();
      activeLines = [];
    } else {
      activeLines.push(trimmed);
    }
  }
  if (activeLines.length) sections.push({ heading: activeHeading, lines: activeLines });

  const namedSections = sections.filter((s) => s.heading);
  let chosenLines = raw.split('\n').map((x) => x.trim());
  if (namedSections.length >= 2) {
    const isZh = String(currentLang || '')
      .toLowerCase()
      .startsWith('zh');
    const matched =
      namedSections.find((s) =>
        isZh ? /(中文|简体|繁體|繁体|\bzh\b)/i.test(s.heading) : /(english|\ben\b)/i.test(s.heading)
      ) || namedSections[0];
    chosenLines = matched.lines;
  }

  return chosenLines
    .filter((line) => line && !line.startsWith('## ') && !line.startsWith('# ') && !/^-{3,}$/.test(line))
    .map(cleanMarkdownLine)
    .filter(Boolean);
}

export function sanitizeReleaseAssets(rawAssets) {
  if (!Array.isArray(rawAssets)) return [];
  return rawAssets
    .filter(
      (asset) =>
        asset &&
        typeof asset === 'object' &&
        typeof asset.name === 'string' &&
        typeof asset.browser_download_url === 'string' &&
        asset.browser_download_url.startsWith('https://github.com/')
    )
    .map((asset) => ({
      name: String(asset.name).trim(),
      url: String(asset.browser_download_url).trim(),
      size: Number(asset.size) || 0,
    }));
}

let refinedBitnessHint = '';
let refinedArchHint = '';
let refinedGpuHint = '';
let cachedGlRenderer;
let hintPromise = null;

function probeWebGLRenderer() {
  if (cachedGlRenderer !== undefined) return cachedGlRenderer;
  cachedGlRenderer = '';
  try {
    if (typeof document === 'undefined') return cachedGlRenderer;
    const canvas = document.createElement('canvas');
    const gl = canvas.getContext('webgl2') || canvas.getContext('webgl') || canvas.getContext('experimental-webgl');
    if (!gl) return cachedGlRenderer;
    const dbg = gl.getExtension('WEBGL_debug_renderer_info');
    const raw = dbg ? gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER);
    cachedGlRenderer = String(raw || '');
  } catch {
    cachedGlRenderer = '';
  }
  return cachedGlRenderer;
}

/** 根据客户端架构信号、Client Hints 与本地 GPU 渲染器识别 Mac 真实芯片架构（忽略 UA 中冻结的 Intel 字样）。 */
export function resolveMacArchitecture(deskArch = '', clientArch = '', gpuProbe = '') {
  if (deskArch === 'arm64') return 'arm64';
  if (deskArch === 'x64' || deskArch === 'ia32') return 'x64';
  if (clientArch === 'arm') return 'arm64';
  if (clientArch === 'x86') return 'x64';
  const gpu = String(gpuProbe || '');
  if (/\b(?:Intel|AMD|Radeon|NVIDIA|GeForce|Iris|UHD|HD Graphics)\b/i.test(gpu)) {
    return 'x64';
  }
  if (/\bApple\b/i.test(gpu)) {
    return 'arm64';
  }
  return 'arm64';
}

/** 尝试通过浏览器 High-Entropy Client Hints 或 WebGPU 信息精确校验 32/64 位与 CPU 架构（仅本地执行，零外发）。 */
export function refineClientArchitecture(onUpdate) {
  if (navigator.userAgentData?.getHighEntropyValues) {
    hintPromise ??= navigator.userAgentData
      .getHighEntropyValues(['bitness', 'architecture'])
      .then((hints) => {
        refinedBitnessHint = String(hints?.bitness || '');
        refinedArchHint = String(hints?.architecture || '');
      })
      .catch(() => {});
  } else if (
    !refinedGpuHint &&
    navigator.gpu?.requestAdapter &&
    /Macintosh|MacIntel/i.test(navigator.userAgent || '')
  ) {
    hintPromise ??= navigator.gpu
      .requestAdapter()
      .then((adapter) => {
        const info = adapter?.info;
        if (info) {
          refinedGpuHint = [info.vendor, info.architecture, info.description].filter(Boolean).join(' ');
        }
      })
      .catch(() => {});
  }
  hintPromise?.then(() => {
    if (typeof onUpdate === 'function') onUpdate(detectClientEnvironment());
  });
}

/** 统一检测当前访客或桌面客户端的操作系统、位宽（32/64位）与最佳匹配发布资产规则。 */
export function detectClientEnvironment() {
  const ua = navigator.userAgent || '';
  const platform = navigator.platform || '';
  const deskPlatform = window.podHoursDesktop?.platform || '';
  const deskArch = window.podHoursDesktop?.arch || '';

  if (deskPlatform === 'win32' || (!deskPlatform && /Windows/i.test(ua))) {
    const is32 =
      deskArch === 'ia32' ||
      (!deskArch &&
        (refinedBitnessHint === '32' ||
          (!refinedBitnessHint &&
            /\bWindows\b/i.test(ua) &&
            !/\b(Win64|WOW64|x64|x86_64|amd64|arm64)\b/i.test(ua) &&
            platform === 'Win32' &&
            navigator.cpuClass === 'x86')));
    return is32
      ? { platformId: 'windows', ruleKey: 'windows-x86', bitness: '32', labelKey: 'Windows 32 位' }
      : { platformId: 'windows', ruleKey: 'windows-x64', bitness: '64', labelKey: 'Windows 64 位' };
  }

  if (deskPlatform === 'linux') {
    return { platformId: 'linux', ruleKey: 'linux', bitness: '64', labelKey: 'Linux x64' };
  }

  if (/iPod/i.test(ua)) {
    return { platformId: 'ios', ruleKey: 'ipod-touch', bitness: '64', labelKey: 'iPod touch (iOS 15+)' };
  }

  if (
    !deskPlatform &&
    (/iPhone|iPad/i.test(ua) ||
      (/Macintosh|MacIntel/i.test(`${ua} ${platform}`) && (navigator.maxTouchPoints || 0) > 1))
  ) {
    return { platformId: 'ios', ruleKey: 'ios', bitness: '64', labelKey: 'iPhone / iPad (iOS)' };
  }

  if (deskPlatform === 'darwin' || (!deskPlatform && /Macintosh|MacIntel/i.test(`${ua} ${platform}`))) {
    const macArch = resolveMacArchitecture(
      deskArch,
      refinedArchHint,
      `${probeWebGLRenderer()} ${refinedGpuHint}`.trim()
    );
    return macArch === 'x64'
      ? { platformId: 'macos', ruleKey: 'macos-x64', bitness: '64', labelKey: 'macOS Intel (x64)' }
      : { platformId: 'macos', ruleKey: 'macos-arm64', bitness: '64', labelKey: 'macOS Apple Silicon' };
  }

  if (inAndroidApp || /Android/i.test(ua)) {
    const is32 =
      refinedBitnessHint === '32' ||
      (!refinedBitnessHint &&
        /\b(?:armv7\w*|armeabi(?:-v7a)?|x86|i[36]86)\b/i.test(ua) &&
        !/\b(arm64|aarch64|x86_64|x64)\b/i.test(ua));
    return is32
      ? { platformId: 'android', ruleKey: 'android-32', bitness: '32', labelKey: 'Android 32 位' }
      : { platformId: 'android', ruleKey: 'android-64', bitness: '64', labelKey: 'Android 64 位' };
  }

  if (/HarmonyOS|OpenHarmony/i.test(ua)) {
    return { platformId: 'harmonyos', ruleKey: 'harmonyos', bitness: '64', labelKey: 'HarmonyOS 鸿蒙' };
  }

  if (/Linux/i.test(ua)) {
    return { platformId: 'linux', ruleKey: 'linux', bitness: '64', labelKey: 'Linux x64' };
  }

  return { platformId: 'web', ruleKey: 'web', bitness: '64', labelKey: 'Web 工作台' };
}

const PLATFORM_ASSET_RULES = {
  'android-64': {
    patterns: [
      /-android-arm64-v8a-release\.apk$/i,
      /-android-universal-release\.apk$/i,
      /^(?!.*(?:lite|wearos)).*\.apk$/i,
    ],
    fallback: (ver) => `PodHours-${ver}-android-arm64-v8a-release.apk`,
  },
  'android-32': {
    patterns: [
      /-android-armeabi-v7a-release\.apk$/i,
      /-android-universal-release\.apk$/i,
      /^(?!.*(?:lite|wearos)).*\.apk$/i,
    ],
    fallback: (ver) => `PodHours-${ver}-android-armeabi-v7a-release.apk`,
  },
  'windows-x64': {
    patterns: [/-windows-x86_64-installer\.exe$/i, /-windows-x86_64-portable\.exe$/i, /\.exe$/i],
    fallback: (ver) => `PodHours-${ver}-windows-x86_64-installer.exe`,
  },
  'windows-x86': {
    patterns: [
      /-windows-x86-installer\.exe$/i,
      /-windows-x86-portable\.exe$/i,
      /-windows-x86_64-installer\.exe$/i,
      /\.exe$/i,
    ],
    fallback: (ver) => `PodHours-${ver}-windows-x86-installer.exe`,
  },
  linux: {
    patterns: [/-linux-x86_64-portable\.AppImage$/i, /\.AppImage$/i],
    fallback: (ver) => `PodHours-${ver}-linux-x86_64-portable.AppImage`,
  },
  'macos-x64': {
    patterns: [/-macos-x86_64-installer\.dmg$/i, /\.dmg$/i],
    fallback: (ver) => `PodHours-${ver}-macos-x86_64-installer.dmg`,
  },
  'macos-arm64': {
    patterns: [/-macos-arm64-installer\.dmg$/i, /-macos-x86_64-installer\.dmg$/i, /\.dmg$/i],
    fallback: (ver) => `PodHours-${ver}-macos-arm64-installer.dmg`,
  },
  ios: {
    patterns: [/-ios-arm64-adhoc\.ipa$/i, /\.ipa$/i],
    fallback: (ver) => `PodHours-${ver}-ios-arm64-adhoc.ipa`,
  },
  'ipod-touch': {
    patterns: [/-ipod-touch-ios15-arm64-adhoc\.ipa$/i, /-ios-arm64-adhoc\.ipa$/i, /\.ipa$/i],
    fallback: (ver) => `PodHours-${ver}-ipod-touch-ios15-arm64-adhoc.ipa`,
  },
};

export function pickDirectInstallerAsset(entry) {
  if (!entry || !entry.version) return null;
  const env = detectClientEnvironment();
  const rule = PLATFORM_ASSET_RULES[env.ruleKey];
  if (!rule) return null;

  const assets = Array.isArray(entry.assets) ? entry.assets : [];
  for (const pat of rule.patterns) {
    const matched = assets.find((item) => pat.test(item.name));
    if (matched) return matched;
  }

  // 服务端尚未返回 assets 列表时的在线产物名称兜底推导（后续仍会做真实连通探测）
  if (entry.isOnline) {
    const ver = String(entry.version || '').replace(/^v/i, '');
    const fallbackName = ver ? rule.fallback(ver) : '';
    if (fallbackName) {
      const tag = entry.tagName || `v${ver}`;
      return {
        name: fallbackName,
        url: `${RELEASES_BASE}/download/${encodeURIComponent(tag)}/${encodeURIComponent(fallbackName)}`,
        size: 0,
      };
    }
  }
  return null;
}

async function probeGitHubDirectInBrowser(targetUrl, timeoutMs = 3500) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    // 探测真实安装包下载地址（涵盖 302 跳转的 objects.githubusercontent.com），收到响应头即中止以防预下载主体。
    await fetch(targetUrl || `https://github.com/${REPO_SLUG}`, {
      method: 'GET',
      mode: 'no-cors',
      cache: 'no-store',
      credentials: 'omit',
      signal: controller.signal,
    });
    controller.abort();
    return true;
  } catch {
    return false;
  } finally {
    clearTimeout(timer);
  }
}

function triggerBrowserDirectDownload(assetUrl, assetName) {
  const link = document.createElement('a');
  link.href = assetUrl;
  if (assetName) link.download = assetName;
  link.rel = 'noopener noreferrer';
  link.style.display = 'none';
  document.body.append(link);
  link.click();
  link.remove();
}

export async function smartDownloadRelease(entry, explicitAsset = null) {
  const releaseUrl = entry?.url || RELEASES_BASE;
  const asset = explicitAsset || pickDirectInstallerAsset(entry);

  if (window.podHoursDesktop?.downloadUpdate) {
    return window.podHoursDesktop.downloadUpdate({
      assetUrl: asset?.url || '',
      releaseUrl,
    });
  }

  if (asset?.url && (await probeGitHubDirectInBrowser(asset.url, 3500))) {
    triggerBrowserDirectDownload(asset.url, asset.name);
    return { ok: true, mode: 'direct', fileName: asset.name, url: asset.url };
  }

  window.open(releaseUrl, '_blank', 'noopener,noreferrer');
  return { ok: true, mode: 'release', url: releaseUrl };
}

/** 根据版本标签与资产文件名匹配真实 assets 中的直链，若缺失则拼接规范 GitHub Release 下载链接。 */
export function resolveNamedAsset(entry, fileSuffix, fallbackFileName) {
  const assets = Array.isArray(entry?.assets) ? entry.assets : [];
  const lowerSuffix = String(fileSuffix || '').toLowerCase();
  const hit = assets.find((item) =>
    String(item.name || '')
      .toLowerCase()
      .endsWith(lowerSuffix)
  );
  if (hit) return hit;
  const ver = String(entry?.version || '').replace(/^v/i, '');
  const tag = entry?.tagName || (ver ? `v${ver}` : 'latest');
  const name = String(fallbackFileName || '').replace('{ver}', ver || '3.3.0');
  if (!name) return null;
  const url =
    tag === 'latest'
      ? `${RELEASES_BASE}/latest/download/${encodeURIComponent(name)}`
      : `${RELEASES_BASE}/download/${encodeURIComponent(tag)}/${encodeURIComponent(name)}`;
  return { name, url, size: 0 };
}
