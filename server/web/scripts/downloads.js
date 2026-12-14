// 官网独立下载中心交互控制：多平台图标矩阵、iOS 原地二维码、Android 32/64 位弹窗及智能直连下载。

import { getReleaseOverview } from './changelog.js';
import { inAndroidApp } from './audio-devices.js';
import { element, find } from './elements.js';
import { showGlassToast } from './liquid-ui.js';
import { localeEvent, t } from './locale.js';
import { navigateTo, viewEvent } from './navigation.js';
import { createQrSvgElement } from './qr-svg.js';
import {
  detectClientEnvironment,
  pickDirectInstallerAsset,
  refineClientArchitecture,
  resolveNamedAsset,
  smartDownloadRelease,
} from './release-download.js';

const REPO_URL = 'https://github.com/Matrtex/PodHours-PodsStats';
const RELEASES_URL = `${REPO_URL}/releases`;

function formatShortDate(entry) {
  if (!entry) return '3.3.0';
  if (entry.stage && /^\d{4}-\d{2}/.test(entry.stage)) return entry.stage.slice(2);
  return entry.stage || `v${entry.version}`;
}

export function installHomePlatformBar() {
  const bar = find('home-platform-cta');
  const dlBtn = find('home-platform-dl-btn');
  const allLink = find('home-platform-all-link');
  if (!bar || !dlBtn) return;

  if (inAndroidApp || window.podHoursDesktop?.downloadUpdate) {
    bar.hidden = true;
    return;
  }

  function syncLabel() {
    const env = detectClientEnvironment();
    dlBtn.textContent = env.platformId === 'web' ? t('查看全平台客户端') : `${t('下载')} ${t(env.labelKey)}`;
    if (allLink) allLink.textContent = t('全部平台与 GitHub ›');
  }

  dlBtn.addEventListener('click', async () => {
    const env = detectClientEnvironment();
    if (env.platformId === 'web' || env.platformId === 'harmonyos') {
      navigateTo('downloads');
      return;
    }
    dlBtn.disabled = true;
    try {
      const ov = await getReleaseOverview(false);
      const entry = ov.latest || {
        version: ov.installed || '3.3.0',
        tagName: `v${ov.installed || '3.3.0'}`,
        url: `${RELEASES_URL}/tag/v${ov.installed || '3.3.0'}`,
        assets: [],
        isOnline: true,
      };
      const asset = pickDirectInstallerAsset(entry);
      const outcome = await smartDownloadRelease(entry, asset);
      showGlassToast(
        outcome?.mode === 'direct' ? t('已开始直连 GitHub 下载安装包') : t('未能直连 GitHub 下载，已跳转 Release 页面')
      );
    } catch {
      navigateTo('downloads');
    } finally {
      dlBtn.disabled = false;
    }
  });

  syncLabel();
  refineClientArchitecture(() => syncLabel());
  window.addEventListener(localeEvent, syncLabel);
}

export function installDownloads() {
  const section = find('downloads');
  if (!section) return;

  const badgeEl = find('downloads-latest-badge');
  const updatesList = find('downloads-updates-list');
  const moreBtn = find('downloads-more-changelog');
  const detailCard = find('downloads-detail-card');
  const statusEl = find('downloads-probe-status');
  const androidDialog = find('downloads-android-dialog');
  const androidModalBody = find('downloads-android-modal-body');
  const inlineQrMount = find('downloads-ios-inline-qr');
  const iosBtn = find('downloads-circle-ios');
  const platformButtons = [...section.querySelectorAll('[data-dl-platform]')];

  let detectedEnv = detectClientEnvironment();
  const queryPlatform = new URLSearchParams(location.search).get('platform');
  const validPlatforms = new Set(platformButtons.map((b) => b.dataset.dlPlatform).filter(Boolean));
  let activePlatform = queryPlatform && validPlatforms.has(queryPlatform) ? queryPlatform : detectedEnv.platformId;
  let iosQrFlipped = false;
  let overview = { installed: '3.3.0', latest: null, recent: [] };

  function syncDetectedOrdering() {
    detectedEnv = detectClientEnvironment();
    for (const btn of platformButtons) {
      const pid = btn.dataset.dlPlatform;
      const isDetected = pid === detectedEnv.platformId;
      if (btn.classList.contains('downloads-circle-btn')) {
        btn.style.order = isDetected ? '-1' : '';
      }
      btn.dataset.detected = String(isDetected);
      const pill = btn.querySelector('.downloads-detected-pill');
      if (pill) {
        pill.hidden = !isDetected;
        pill.textContent = t('当前设备');
      }
    }
  }

  function currentEntry() {
    if (overview.latest) return overview.latest;
    const ver = overview.installed || '3.3.0';
    return { version: ver, tagName: `v${ver}`, url: `${RELEASES_URL}/tag/v${ver}`, assets: [], isOnline: true };
  }

  function createLinkBtn(label, subLabel, href, primary = false) {
    const link = element('a', '', `button ${primary ? 'button-primary' : 'button-secondary'} downloads-pkg-btn`);
    link.href = href;
    link.target = '_blank';
    link.rel = 'noopener noreferrer';
    link.append(element('span', label), element('small', subLabel));
    return link;
  }

  function createAssetBtn(label, subLabel, suffix, fallbackTpl, primary = false) {
    const btn = element('button', '', `button ${primary ? 'button-primary' : 'button-secondary'} downloads-pkg-btn`);
    btn.type = 'button';
    btn.append(element('span', label), element('small', subLabel));
    btn.addEventListener('click', async () => {
      const entry = currentEntry();
      const asset = resolveNamedAsset(entry, suffix, fallbackTpl);
      btn.disabled = true;
      if (statusEl) statusEl.textContent = t('正在探测 GitHub 直连…');
      try {
        const outcome = await smartDownloadRelease(entry, asset);
        const msg =
          outcome?.mode === 'direct'
            ? t('已开始直连 GitHub 下载安装包')
            : t('未能直连 GitHub 下载，已跳转 Release 页面');
        if (statusEl) statusEl.textContent = msg;
        showGlassToast(msg);
      } catch {
        window.open(entry.url || RELEASES_URL, '_blank', 'noopener,noreferrer');
      } finally {
        btn.disabled = false;
      }
    });
    return btn;
  }

  function syncIosQr(entry) {
    const qrUrl = entry?.url || `${RELEASES_URL}/latest`;
    if (inlineQrMount) {
      inlineQrMount.replaceChildren(createQrSvgElement(qrUrl, { ariaLabel: t('iOS 下载二维码') }));
    }
    if (iosBtn) {
      const front = iosBtn.querySelector('.downloads-ios-front');
      const qrFace = iosBtn.querySelector('.downloads-ios-qr-face');
      if (front && qrFace) {
        front.hidden = iosQrFlipped;
        qrFace.hidden = !iosQrFlipped;
      }
    }
  }

  function renderAndroidModal(entry) {
    if (!androidModalBody) return;
    const ver = entry.version || '3.3.0';
    androidModalBody.replaceChildren();

    const list = element('div', '', 'downloads-action-grid');
    const preferAndroid32 = detectedEnv.platformId === 'android' && detectedEnv.bitness === '32';
    list.append(
      createAssetBtn(
        t('下载 64 位安装包 (arm64-v8a)'),
        t('适合主流智能手机设备 · 体积更精简'),
        '-android-arm64-v8a-release.apk',
        'PodHours-{ver}-android-arm64-v8a-release.apk',
        !preferAndroid32
      ),
      createAssetBtn(
        t('下载 32 位安装包 (armeabi-v7a)'),
        t('适合较早面世的 32 位 Android 设备'),
        '-android-armeabi-v7a-release.apk',
        'PodHours-{ver}-android-armeabi-v7a-release.apk',
        preferAndroid32
      ),
      createAssetBtn(
        t('下载通用全架构版 (32 / 64 位)'),
        t('包含 arm64-v8a / armeabi-v7a / x86 / x86_64 全指令集'),
        '-android-universal-release.apk',
        'PodHours-{ver}-android-universal-release.apk',
        false
      )
    );

    const liteHead = element('p', `${t('Android Lite 极简纯原生版')}（v${ver}）`, 'downloads-modal-subhead');
    const liteRow = element('div', '', 'downloads-action-grid');
    liteRow.append(
      createAssetBtn(
        t('Lite 64 位版 (arm64-v8a)'),
        t('轻量化纯原生 · 零三方库'),
        '-android-lite-arm64-v8a-release.apk',
        'PodHours-{ver}-android-lite-arm64-v8a-release.apk',
        false
      ),
      createAssetBtn(
        t('Lite 32 位版 (armeabi-v7a)'),
        t('适配 32 位旧设备'),
        '-android-lite-armeabi-v7a-release.apk',
        'PodHours-{ver}-android-lite-armeabi-v7a-release.apk',
        false
      ),
      createLinkBtn(
        t('前往 GitHub Release 查看 AAB'),
        t('Google Play App Bundle 完整双架构分发'),
        entry.url || RELEASES_URL,
        false
      )
    );

    androidModalBody.append(list, liteHead, liteRow);
  }

  function renderUpdatesStrip() {
    const entry = currentEntry();
    if (badgeEl) badgeEl.textContent = `v${entry.version || '3.3.0'}`;
    if (!updatesList) return;
    const rows = overview.recent.length ? overview.recent : [entry];
    updatesList.replaceChildren(
      ...rows.slice(0, 3).map((item) => {
        const li = document.createElement('li');
        const link = element(
          'a',
          `PodHours / PodsStats v${item.version} · ${item.title || t('功能与性能优化')}`,
          'downloads-update-link'
        );
        link.href = item.url || RELEASES_URL;
        link.target = '_blank';
        link.rel = 'noopener noreferrer';
        const dateEl = element('span', formatShortDate(item), 'downloads-update-date');
        li.append(link, dateEl);
        return li;
      })
    );
  }

  function renderPlatformDetail() {
    if (!detailCard) return;
    const entry = currentEntry();
    const ver = entry.version || '3.3.0';
    const tagUrl = entry.url || `${RELEASES_URL}/tag/v${ver}`;
    const shaUrl = resolveNamedAsset(entry, 'SHA256SUMS.txt', 'SHA256SUMS.txt')?.url || tagUrl;
    const actions = element('div', '', 'downloads-action-grid');
    let heading = '';
    let desc = '';
    let req = '';
    let showMacChrome = false;
    let showQrSide = false;

    if (activePlatform === 'android') {
      const preferAndroid32 = detectedEnv.platformId === 'android' && detectedEnv.bitness === '32';
      heading = t('PodHours Android 原生版（支持 64 位 & 32 位）');
      desc = t(
        '内置纯原生 C11 JNI 32/64 位双架构加速内核（兼容 arm64-v8a、armeabi-v7a、x86、x86_64），全面适配 Android Health Connect 及华为、小米、OPPO、vivo 等厂商健康数据。'
      );
      req = `${t('适用系统：Android 6.0 及以上（16KB 内存页对齐）')} · v${ver}`;
      actions.append(
        createAssetBtn(
          t('下载 64 位安装包'),
          'arm64-v8a · 推荐主流设备',
          '-android-arm64-v8a-release.apk',
          'PodHours-{ver}-android-arm64-v8a-release.apk',
          !preferAndroid32
        ),
        createAssetBtn(
          t('下载 32 位安装包'),
          'armeabi-v7a · 兼容老旧设备',
          '-android-armeabi-v7a-release.apk',
          'PodHours-{ver}-android-armeabi-v7a-release.apk',
          preferAndroid32
        ),
        createAssetBtn(
          t('下载通用全架构版'),
          'Universal · 含全部 32/64 位指令集',
          '-android-universal-release.apk',
          'PodHours-{ver}-android-universal-release.apk',
          false
        ),
        createAssetBtn(
          t('下载 Lite 轻应用版'),
          'Universal · 极简零依赖原生包',
          '-android-lite-universal-release.apk',
          'PodHours-{ver}-android-lite-universal-release.apk',
          false
        ),
        createLinkBtn(t('更多包体（AAB / 校验码）'), 'GitHub Release', tagUrl, false)
      );
    } else if (activePlatform === 'ios') {
      const preferTouch = detectedEnv.ruleKey === 'ipod-touch';
      heading = t('PodsStats iOS / iPadOS / iPod touch 原生版');
      desc = t(
        '基于 SwiftUI 与 HealthKit 构建的 Apple 生态原生客户端，支持 iPhone / iPhone Duo / iPad 全屏自适应，另提供 iPod touch（iOS 15+ · 4 英寸小屏与 3.5mm 有线耳机）独立轻量安装包。'
      );
      req = `${t('适用系统：iOS / iPadOS 16.0+ · iPod touch 专版支持 iOS 15.0+')} · v${ver}`;
      showQrSide = true;
      actions.append(
        createAssetBtn(
          t('下载 iOS / iPadOS IPA (arm64)'),
          t('AdHoc 安装包 · 支持 iPhone / iPhone Duo / iPad'),
          '-ios-arm64-adhoc.ipa',
          'PodHours-{ver}-ios-arm64-adhoc.ipa',
          !preferTouch
        ),
        createAssetBtn(
          t('下载 iPod touch 专版 (iOS 15+ .ipa)'),
          t('适配 iPod touch 第 7 代 4 英寸小屏与 3.5mm 有线耳机'),
          '-ipod-touch-ios15-arm64-adhoc.ipa',
          'PodHours-{ver}-ipod-touch-ios15-arm64-adhoc.ipa',
          preferTouch
        ),
        createLinkBtn(t('GitHub Release 与签名指南'), 'Xcode / AltStore', tagUrl, false),
        createLinkBtn('SHA256SUMS.txt', t('校验文件完整性'), shaUrl, false)
      );
    } else if (activePlatform === 'windows') {
      const preferWin32 = detectedEnv.platformId === 'windows' && detectedEnv.bitness === '32';
      heading = t('PodHours Windows 桌面版（支持 64 位 & 32 位）');
      desc = t(
        '原生集成 DirectML GPU / NPU 端侧 AI 加速、极速流式 Apple 健康归档解析、液态玻璃无边框窗口与一键直连自动更新，完整提供 64 位（x64）与 32 位（x86）安装及便携版本。'
      );
      req = `${t('适用系统：Windows 10 / 11（64 位 x64 与 32 位 x86）')} · v${ver}`;
      actions.append(
        createAssetBtn(
          t('下载 64 位安装包 (x64 .exe)'),
          preferWin32 ? 'Windows x64 安装程序' : t('推荐当前 64 位系统 · 安装程序'),
          '-windows-x86_64-installer.exe',
          'PodHours-{ver}-windows-x86_64-installer.exe',
          !preferWin32
        ),
        createAssetBtn(
          t('下载 64 位便携版 (x64 .exe)'),
          'PodHours-windows-x86_64-portable.exe',
          '-windows-x86_64-portable.exe',
          'PodHours-{ver}-windows-x86_64-portable.exe',
          false
        ),
        createAssetBtn(
          t('下载 32 位安装包 (x86 .exe)'),
          preferWin32 ? t('推荐当前 32 位系统 · 安装程序') : t('兼容 32 位 Windows 设备'),
          '-windows-x86-installer.exe',
          'PodHours-{ver}-windows-x86-installer.exe',
          preferWin32
        ),
        createAssetBtn(
          t('下载 32 位便携版 (x86 .exe)'),
          'PodHours-windows-x86-portable.exe',
          '-windows-x86-portable.exe',
          'PodHours-{ver}-windows-x86-portable.exe',
          false
        ),
        createLinkBtn('SHA256SUMS.txt', t('校验下载包哈希'), shaUrl, false)
      );
    } else if (activePlatform === 'macos') {
      const preferIntel = detectedEnv.ruleKey === 'macos-x64';
      showMacChrome = true;
      heading = t('PodsStats macOS 原生版');
      desc = t(
        '基于 Apple 原生 AppKit / SwiftUI 打造的 Mac 客户端，支持 Apple Silicon (M1–M4) 与 Intel 处理器，支持多设备蓝牙监控与统一端侧 AI 分析。'
      );
      req = `${t('适用系统：macOS 14 Sonoma 及以上')} · v${ver}`;
      actions.append(
        createAssetBtn(
          t('立即下载 Apple Silicon (arm64)'),
          'Mac M 系列芯片推荐 .dmg',
          '-macos-arm64-installer.dmg',
          'PodHours-{ver}-macos-arm64-installer.dmg',
          !preferIntel
        ),
        createAssetBtn(
          t('下载 Intel 处理器版 (x86_64)'),
          'Intel Mac .dmg 安装镜像',
          '-macos-x86_64-installer.dmg',
          'PodHours-{ver}-macos-x86_64-installer.dmg',
          preferIntel
        ),
        createLinkBtn(t('安装说明与 GitHub Release'), t('未公证包右键打开指引'), tagUrl, false)
      );
    } else if (activePlatform === 'linux') {
      heading = t('PodHours Linux 桌面版');
      desc = t(
        '免配置便携 AppImage 发行版，完整支持本地健康数据解析、设备图库检索、音频测试工具与可自定义的液态玻璃外观。'
      );
      req = `${t('适用环境：主流 X86_64 发行版（Ubuntu / Debian / Arch / Fedora）')} · v${ver}`;
      actions.append(
        createAssetBtn(
          t('下载 AppImage (x86_64)'),
          'PodHours-linux-x86_64-portable.AppImage',
          '-linux-x86_64-portable.AppImage',
          'PodHours-{ver}-linux-x86_64-portable.AppImage',
          true
        ),
        createLinkBtn('SHA256SUMS.txt', t('校验文件哈希'), shaUrl, false),
        createLinkBtn(t('GitHub 构建与运行文档'), 'README & Wiki', `${REPO_URL}/wiki`, false)
      );
    } else if (activePlatform === 'harmonyos') {
      heading = t('PodHours HarmonyOS 鸿蒙版 & 元服务');
      desc = t('基于 ArkTS Stage 模型原生开发，支持华为运动健康 SDK 对接、安全区避让与鸿蒙元服务卡片直达。');
      req = `${t('源码目录：clients/harmonyos 与 miniapps/harmonyos-atomic')} · v${ver}`;
      actions.append(
        createLinkBtn(
          t('前往 GitHub 查看鸿蒙工程源码'),
          'clients/harmonyos',
          `${REPO_URL}/tree/main/clients/harmonyos`,
          true
        ),
        createLinkBtn(t('查看 HarmonyOS 构建说明'), 'GitHub Wiki', `${REPO_URL}/wiki`, false)
      );
    } else if (activePlatform === 'web') {
      heading = t('PodHours Web 本地工作台 / PWA 轻应用');
      desc = t(
        '无需安装客户端，直接在浏览器通过 Web Worker 离线分析苹果/华为/小米/OPPO/vivo/三星健康记录，支持 WebGPU / WebNN 端侧 AI 与 PWA 安装到桌面。'
      );
      req = `${t('支持 Chrome / Edge / Safari / Firefox')} · v${ver}`;
      const openBtn = element('button', '', 'button button-primary downloads-pkg-btn');
      openBtn.type = 'button';
      openBtn.append(element('span', t('打开本地工作台')), element('small', t('立即导入健康数据进行隐私分析')));
      openBtn.addEventListener('click', () => navigateTo('import'));
      actions.append(openBtn);
      const pwaBtn = find('pwa-install-btn');
      if (pwaBtn && !pwaBtn.hidden) {
        const installBtn = element('button', '', 'button button-secondary downloads-pkg-btn');
        installBtn.type = 'button';
        installBtn.append(element('span', t('安装为 PWA 轻应用')), element('small', t('像原生客户端一样独立窗口运行')));
        installBtn.addEventListener('click', () => pwaBtn.click());
        actions.append(installBtn);
      }
      actions.append(createLinkBtn(t('查看 GitHub 源码'), REPO_URL, REPO_URL, false));
    } else if (activePlatform === 'watchos') {
      heading = t('PodsStats Apple Watch 独立表盘端');
      desc = t('针对 watchOS 10+ 设计的高刷新表盘应用与表盘复杂功能，抬腕即可查看今日佩戴时长与安全音量进度。');
      req = `${t('随 iOS 主端及 Xcode 工程提供（watchOS 10.0+）')} · v${ver}`;
      actions.append(
        createLinkBtn(t('前往 GitHub Release 下载 IPA'), 'PodsStatsWatch', tagUrl, true),
        createLinkBtn(
          t('查看 Apple Watch 源码'),
          'apple/PodsStatsWatch',
          `${REPO_URL}/tree/main/apple/PodsStatsWatch`,
          false
        )
      );
    } else if (activePlatform === 'wearos') {
      heading = t('PodHours Wear OS 手表版');
      desc = t(
        '纯原生 Wear OS 腕表端（原生支持 32/64 位架构），独立支持音频工具并可与手机端通过 Wearable DataLayer 同步摘要。'
      );
      req = `${t('适用系统：Wear OS 3.0+ (Android API 28+)')} · v${ver}`;
      actions.append(
        createAssetBtn(
          t('下载 Wear OS APK'),
          'PodHours-wearos-universal-release.apk',
          '-wearos-universal-release.apk',
          'PodHours-{ver}-wearos-universal-release.apk',
          true
        ),
        createLinkBtn(t('GitHub Release 与 AAB'), tagUrl, tagUrl, false)
      );
    } else if (activePlatform === 'visionos') {
      heading = t('PodsStats visionOS 空间计算端');
      desc = t('针对 Apple Vision Pro 空间计算材质重构的玻璃态多窗口体验，全面复用 Shared 分析引擎。');
      req = `${t('适用系统：visionOS 1.0+')} · v${ver}`;
      actions.append(
        createLinkBtn(t('前往 GitHub Release'), 'PodsStatsVision', tagUrl, true),
        createLinkBtn(
          t('查看 visionOS 工程'),
          'apple/PodsStatsPlatform',
          `${REPO_URL}/tree/main/apple/PodsStatsPlatform`,
          false
        )
      );
    } else {
      heading = t('全端小程序与快应用矩阵');
      desc = t(
        '覆盖微信小程序主源码、自动派生的支付宝/抖音小程序以及安卓快应用，适合移动端快速查阅设备库与音量护耳贴士。'
      );
      req = `miniapps/wechat · alipay · douyin · quickapp · v${ver}`;
      actions.append(
        createLinkBtn(t('查看 GitHub 小程序源码目录'), 'miniapps/', `${REPO_URL}/tree/main/miniapps`, true),
        createLinkBtn(t('阅读部署与开发指南'), 'GitHub Wiki', `${REPO_URL}/wiki`, false)
      );
    }

    detailCard.replaceChildren();
    if (showMacChrome) {
      const bar = element('div', '', 'downloads-mac-chrome');
      bar.append(
        element('span', '', 'downloads-mac-dot red'),
        element('span', '', 'downloads-mac-dot yellow'),
        element('span', '', 'downloads-mac-dot green'),
        element('span', `PodsStats macOS · v${ver}`, 'downloads-mac-label')
      );
      detailCard.append(bar);
    }

    const top = element('div', '', 'downloads-detail-top');
    const copy = element('div', '', 'downloads-detail-copy');
    if (activePlatform === detectedEnv.platformId) {
      copy.append(
        element('span', `${t('已自动匹配当前设备')} · ${t(detectedEnv.labelKey)}`, 'downloads-matched-badge')
      );
    }
    copy.append(element('h2', heading), element('p', desc), element('div', req, 'downloads-req-line'));
    top.append(copy);

    if (showQrSide) {
      const qrBox = element('div', '', 'downloads-qr-box');
      qrBox.append(
        createQrSvgElement(tagUrl, { ariaLabel: t('iOS 下载二维码') }),
        element('span', t('手机扫码前往 Release 下载 IPA'))
      );
      top.append(qrBox);
    }

    detailCard.append(top, actions);
  }

  function selectPlatform(platformId, { openAndroidPopup = false } = {}) {
    if (platformId === 'ios' && activePlatform === 'ios') {
      iosQrFlipped = !iosQrFlipped;
    } else if (platformId === 'ios') {
      iosQrFlipped = true;
    }
    activePlatform = platformId;
    for (const btn of platformButtons) {
      btn.setAttribute('aria-selected', String(btn.dataset.dlPlatform === activePlatform));
    }
    syncIosQr(currentEntry());
    renderPlatformDetail();
    if (openAndroidPopup && platformId === 'android' && androidDialog) {
      renderAndroidModal(currentEntry());
      if (!androidDialog.open) androidDialog.showModal();
    }
  }

  for (const btn of platformButtons) {
    btn.addEventListener('click', () => {
      const pid = btn.dataset.dlPlatform;
      if (pid) selectPlatform(pid, { openAndroidPopup: pid === 'android' });
    });
  }

  moreBtn?.addEventListener('click', () => {
    if (typeof window.podHoursOpenChangelog === 'function') window.podHoursOpenChangelog();
  });

  async function refreshOverview() {
    overview = await getReleaseOverview(false);
    renderUpdatesStrip();
    syncIosQr(currentEntry());
    renderPlatformDetail();
  }

  renderUpdatesStrip();
  syncDetectedOrdering();
  syncIosQr(currentEntry());
  selectPlatform(activePlatform, { openAndroidPopup: false });
  void refreshOverview();

  refineClientArchitecture((nextEnv) => {
    const wasOnDetected = activePlatform === detectedEnv.platformId;
    detectedEnv = nextEnv;
    syncDetectedOrdering();
    if (!queryPlatform && wasOnDetected) selectPlatform(nextEnv.platformId, { openAndroidPopup: false });
    else renderPlatformDetail();
  });

  window.addEventListener(localeEvent, () => {
    syncDetectedOrdering();
    renderUpdatesStrip();
    renderPlatformDetail();
  });
  window.addEventListener(viewEvent, (ev) => {
    if (ev.detail?.view === 'downloads') void refreshOverview();
  });
}
