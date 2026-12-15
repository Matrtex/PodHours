// 注册 PWA Service Worker 并在普通浏览器中提供轻量“安装轻应用 / 添加到桌面”入口。

import { showGlassToast } from './liquid-ui.js';
import { t } from './locale.js';

// 按需加载的离线解析与示例模块，首次打开即主动加入离线缓存，确保断网后可正常导入与查看示例报告
const OFFLINE_LAZY_MODULES = [
  './import.js',
  './statistics.js',
  './vendor-health-parsers.js',
  './vendor/saxes.js',
  './vendor/zip.js',
  './sample-data.js',
  './cloud-ai-presets.js',
];

function hasActiveReportOrImport() {
  const banner = document.getElementById('loaded-report-banner');
  const progress = document.getElementById('import-progress');
  const reportView = document.getElementById('report');
  return Boolean((banner && !banner.hidden) || (progress && !progress.hidden) || (reportView && !reportView.hidden));
}

export function installPWA() {
  if (window.podHoursDesktop || window.PodHoursAndroid || window.PodHoursHarmony) return;

  const isStandalone = window.matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true;
  const btn = document.getElementById('pwa-install-btn');

  // 仅在 HTTP / HTTPS 协议下注册 Service Worker（兼容子路径与自定义域名）
  if ('serviceWorker' in navigator && /^https?:$/iu.test(window.location.protocol)) {
    const swUrl = document.querySelector('meta[name="podhours-sw-url"]')?.content || '/sw.js';
    const basePath = (document.querySelector('meta[name="podhours-base-path"]')?.content || '').replace(/\/+$/, '');
    const scope = basePath ? `${basePath}/` : '/';
    if (navigator.serviceWorker.controller) {
      let handledUpdate = false;
      navigator.serviceWorker.addEventListener('controllerchange', () => {
        if (handledUpdate) return;
        handledUpdate = true;
        // 内存中存在活跃报告或正在导入时绝不强刷，避免丢失用户未导出的本地报告
        if (hasActiveReportOrImport()) {
          showGlassToast(t('新版本已就绪，将在下次刷新页面后生效（当前报告不受影响）。'), {
            tone: 'ok',
            duration: 4800,
          });
          return;
        }
        window.location.reload();
      });
    }
    const registerSw = () => {
      navigator.serviceWorker
        .register(swUrl, { scope, updateViaCache: 'none' })
        .then(() => navigator.serviceWorker.ready)
        .then((reg) => {
          // 页面首屏与交互就绪后，温和补齐已加载资源与按需离线导入/Worker 模块缓存
          const queuePrecache = () => {
            const loadedUrls = performance.getEntriesByType('resource').map((entry) => entry.name);
            const lazyUrls = OFFLINE_LAZY_MODULES.map((rel) => new URL(rel, import.meta.url).href);
            reg.active?.postMessage({ type: 'podhours-precache', urls: [...loadedUrls, ...lazyUrls] });
          };
          if (typeof window.requestIdleCallback === 'function') {
            window.requestIdleCallback(queuePrecache, { timeout: 800 });
          } else {
            window.setTimeout(queuePrecache, 200);
          }
        })
        .catch(() => {
          // 本地开发未启用 HTTPS 或作用域受限时静默忽略
        });
    };
    if (document.readyState === 'complete') registerSw();
    else window.addEventListener('load', registerSw, { once: true });
  }

  if (!btn || isStandalone) return;

  let deferredPrompt = window.__podHoursDeferredInstallPrompt || null;
  const isIOSWebKit = /iPad|iPhone|iPod/i.test(navigator.userAgent) && !window.MSStream;

  if (isIOSWebKit || deferredPrompt) {
    btn.hidden = false;
  }

  window.addEventListener('beforeinstallprompt', (event) => {
    event.preventDefault();
    deferredPrompt = event;
    window.__podHoursDeferredInstallPrompt = event;
    btn.hidden = false;
  });

  window.addEventListener('appinstalled', () => {
    deferredPrompt = null;
    window.__podHoursDeferredInstallPrompt = null;
    btn.hidden = true;
  });

  btn.addEventListener('click', async () => {
    if (deferredPrompt) {
      deferredPrompt.prompt();
      try {
        const choice = await deferredPrompt.userChoice;
        if (choice?.outcome === 'accepted') btn.hidden = true;
      } finally {
        deferredPrompt = null;
      }
      return;
    }
    if (isIOSWebKit) {
      window.alert(t('请在 Safari 底部点「共享」按钮，选择「添加到主屏幕」即可像原生轻应用一样使用。'));
    }
  });
}
