import { t } from './locale.js';

// 注册 PWA Service Worker 并在普通浏览器中提供轻量“安装轻应用 / 添加到桌面”入口。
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
      let reloaded = false;
      navigator.serviceWorker.addEventListener('controllerchange', () => {
        if (reloaded) return;
        reloaded = true;
        window.location.reload();
      });
    }
    const registerSw = () => {
      navigator.serviceWorker
        .register(swUrl, { scope, updateViaCache: 'none' })
        .then(() => navigator.serviceWorker.ready)
        .then((reg) => {
          // 页面首屏与交互就绪后再温和补齐离线资源缓存，避免抢占 Cache Storage 锁与主线程网络
          const queuePrecache = () => {
            const urls = performance.getEntriesByType('resource').map((entry) => entry.name);
            reg.active?.postMessage({ type: 'podhours-precache', urls });
          };
          if (typeof window.requestIdleCallback === 'function') {
            window.requestIdleCallback(queuePrecache, { timeout: 1500 });
          } else {
            window.setTimeout(queuePrecache, 600);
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
