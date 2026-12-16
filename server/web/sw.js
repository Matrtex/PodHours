// PodHours PWA 轻应用 Service Worker：静态哈希版本自动刷新，脚本与样式始终优先匹配同版本线上部署。
const ASSET_HASH = '__PODHOURS_ASSET_HASH__'.startsWith('__') ? 'dev' : '__PODHOURS_ASSET_HASH__';
const CACHE_PREFIX = 'podhours-pwa-';
const CACHE_NAME = `${CACHE_PREFIX}v3.4.3-${ASSET_HASH}`;
const BASE_PATH = '__PODHOURS_BASE_PATH__'.startsWith('__') ? '' : '__PODHOURS_BASE_PATH__';
const APP_SHELL = `${BASE_PATH}/`;
const CORE_PRECACHE = [APP_SHELL, `${BASE_PATH}/manifest.webmanifest`];

self.addEventListener('install', (event) => {
  // 核心预缓存失败时中止安装，避免损坏的新 SW 顶掉可用旧缓存
  event.waitUntil(
    caches
      .open(CACHE_NAME)
      .then((cache) => cache.addAll(CORE_PRECACHE))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  // 仅清理 PodHours 自身前缀的旧缓存，避免误删同源其他应用缓存
  event.waitUntil(
    caches
      .keys()
      .then((keys) =>
        Promise.all(keys.filter((k) => k.startsWith(CACHE_PREFIX) && k !== CACHE_NAME).map((k) => caches.delete(k)))
      )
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

  // 实时接口与健康探针永不进缓存（兼容根路径与子路径部署）
  const relPath =
    BASE_PATH && (url.pathname === BASE_PATH || url.pathname.startsWith(`${BASE_PATH}/`))
      ? url.pathname.slice(BASE_PATH.length) || '/'
      : url.pathname;
  if (
    url.pathname.startsWith('/api/') ||
    url.pathname === '/healthz' ||
    relPath.startsWith('/api/') ||
    relPath === '/healthz'
  ) {
    return;
  }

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
    const isVersionedAsset = url.pathname.startsWith(`${assetPrefix}v-`);
    const isStaticMedia = /\.(?:png|webp|jpe?g|svg|ico|woff2?)$/i.test(url.pathname);
    // 带内容哈希的路径与图片图标走缓存优先；未带哈希的 JS/CSS/清单一律走网络优先，防止新 HTML 配旧脚本引发水合冲突
    if (isVersionedAsset || isStaticMedia) {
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
      return;
    }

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
        .catch(async () => (await caches.match(request)) || Response.error())
    );
  }
});
