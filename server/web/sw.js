// PodHours PWA 轻应用 Service Worker：离线壳缓存在本机，排行榜 /api 接口始终实时穿透网络。
const CACHE_NAME = 'podhours-pwa-v3.3.0';
const BASE_PATH = '__PODHOURS_BASE_PATH__'.startsWith('__') ? '' : '__PODHOURS_BASE_PATH__';
// 独立服务端只响应 `/`，静态 Pages 站点 `/` 也会返回 index.html，统一用根路径作离线壳
const APP_SHELL = `${BASE_PATH}/`;
const CORE_PRECACHE = [APP_SHELL, `${BASE_PATH}/manifest.webmanifest`];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches
      .open(CACHE_NAME)
      .then((cache) => cache.addAll(CORE_PRECACHE))
      .catch(() => {})
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) => Promise.all(keys.filter((k) => k !== CACHE_NAME).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

// 首次访问时 SW 尚未接管页面，按队列逐个温和补齐尚未入缓存的同源静态资源，避免并发抢占主线程与 Worker 网络
self.addEventListener('message', (event) => {
  if (event.data?.type !== 'podhours-precache' || !Array.isArray(event.data.urls)) return;
  const urls = [...new Set(event.data.urls)].filter((href) => {
    try {
      const u = new URL(href);
      return u.origin === self.location.origin && u.pathname.startsWith(`${BASE_PATH}/assets/`);
    } catch {
      return false;
    }
  });
  event.waitUntil(
    (async () => {
      const cache = await caches.open(CACHE_NAME);
      for (const href of urls) {
        if (await cache.match(href)) continue;
        try {
          await cache.add(href);
        } catch {
          // 单个资源失败不中断其余离线壳补齐
        }
      }
    })()
  );
});

self.addEventListener('fetch', (event) => {
  const { request } = event;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;

  // 实时接口与健康探针永不进缓存，避免排行榜数据陈旧或跨源状态误判
  if (url.pathname.startsWith('/api/') || url.pathname === '/healthz') return;

  if (request.mode === 'navigate') {
    event.respondWith(
      fetch(request)
        .then((res) => {
          if (res.ok) {
            const copy = res.clone();
            caches
              .open(CACHE_NAME)
              .then((cache) => cache.put(request, copy))
              .catch(() => {});
          }
          return res;
        })
        .catch(async () => (await caches.match(request)) || (await caches.match(APP_SHELL)) || Response.error())
    );
    return;
  }

  const assetPrefix = `${BASE_PATH}/assets/`;
  if (url.pathname.startsWith(assetPrefix) || url.pathname === `${BASE_PATH}/manifest.webmanifest`) {
    // 静态资源随 CACHE_NAME 版本号更替，命中缓存直接返回，避免每次导航在后台重复拉取数十个文件阻塞 Worker
    event.respondWith(
      caches.match(request).then((cached) => {
        if (cached) return cached;
        return fetch(request).then((res) => {
          if (res.ok) {
            const copy = res.clone();
            caches
              .open(CACHE_NAME)
              .then((cache) => cache.put(request, copy))
              .catch(() => {});
          }
          return res;
        });
      })
    );
  }
});
