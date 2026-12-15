// Electron 桌面主进程：自定义协议托管静态工作台、菜单栏、IPC 与本地 AI 桥接。

const {
  app,
  BrowserWindow,
  clipboard,
  dialog,
  ipcMain,
  Menu,
  nativeImage,
  net,
  protocol,
  screen,
  session,
  shell,
} = require('electron');
const { readFile } = require('node:fs/promises');
const path = require('node:path');
const { generateDesktopInsight, probeDesktopAI } = require('./local-ai.cjs');

let selectedModelPath = '';

const origin = 'podhours://workspace';
const rankingOrigins = [
  'https://podhours.daipai.dev',
  'https://podhours-api.daipai.dev',
  'https://api.podhours.daipai.dev',
];
const mediaTypes = {
  '.css': 'text/css; charset=utf-8',
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.txt': 'text/plain; charset=utf-8',
  '.png': 'image/png',
  '.webp': 'image/webp',
  '.svg': 'image/svg+xml',
};
const contentPolicy = [
  "default-src 'none'",
  "script-src 'self'",
  "style-src 'self'",
  "img-src 'self' blob:",
  "font-src 'self'",
  "worker-src 'self'",
  "manifest-src 'self'",
  "connect-src 'self' https://api.github.com",
  "base-uri 'none'",
  "form-action 'self'",
  "frame-ancestors 'none'",
].join('; ');
const apiRoute =
  /^\/api\/v2\/(?:periods|insights|releases|board\/(?:week|month|year)|entry(?:\/(?:week|month|year))?)$/;
const githubReleasesApi = 'https://api.github.com/repos/Matrtex/PodHours-PodsStats/releases?per_page=20';
const assetRoute =
  /^\/assets\/(?:(?:styles|scripts|scripts\/locales|scripts\/vendor|data|images|images\/device-photos)\/)?[A-Za-z0-9_-]+(?:\.[A-Za-z0-9_-]+)*$/;
const pageRoutes = new Set(['/', '/import', '/report', '/catalog', '/tools', '/leaderboard', '/downloads']);
const trustedSocialShareHosts = new Set([
  'service.weibo.com',
  'x.com',
  'twitter.com',
  't.me',
  'sns.qzone.qq.com',
  'creator.xiaohongshu.com',
  'www.xiaohongshu.com',
  'creator.douyin.com',
  'www.douyin.com',
  'www.instagram.com',
]);

protocol.registerSchemesAsPrivileged([
  { scheme: 'podhours', privileges: { standard: true, secure: true, supportFetchAPI: true, corsEnabled: true } },
]);

function failure(status, error) {
  return Response.json({ error }, { status });
}

async function rankingResponse(request, route) {
  const read = request.method === 'GET' || request.method === 'HEAD';
  const write = route === '/api/v2/entry' && ['PUT', 'DELETE'].includes(request.method);
  if (!read && !write) return failure(405, 'method_not_allowed');

  const headers = new Headers();
  for (const name of ['authorization', 'content-type']) {
    if (request.headers.has(name)) headers.set(name, request.headers.get(name));
  }
  const body = request.method === 'PUT' ? await request.arrayBuffer() : undefined;
  if (body?.byteLength > 1024) return failure(413, 'invalid_body_length');

  for (let i = 0; i < rankingOrigins.length; i += 1) {
    try {
      const upstream = await net.fetch(new URL(route, rankingOrigins[i]), {
        method: request.method,
        headers,
        body,
        credentials: 'omit',
        redirect: 'error',
        signal: AbortSignal.timeout(12000),
      });
      if (
        (upstream.status === 404 ||
          upstream.status === 405 ||
          (route === '/api/v2/releases' && upstream.status >= 500)) &&
        i + 1 < rankingOrigins.length
      ) {
        continue;
      }
      if (route === '/api/v2/releases' && !upstream.ok) {
        break;
      }
      return new Response(upstream.body, {
        status: upstream.status,
        headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' },
      });
    } catch {
      // 主源不可达或尚未配置路径转发时，继续尝试备用 API 域名。
    }
  }
  // 更新日志接口在服务器不可达时，由主进程自动直连 GitHub Releases API 兜底。
  if (route === '/api/v2/releases' && read) {
    try {
      const gh = await net.fetch(githubReleasesApi, {
        method: 'GET',
        headers: { Accept: 'application/vnd.github+json', 'User-Agent': 'PodHours-Desktop/3.3.0' },
        credentials: 'omit',
        signal: AbortSignal.timeout(10000),
      });
      if (gh.ok) {
        const raw = await gh.json();
        const releases = Array.isArray(raw) ? raw.filter((item) => item && !item.draft && !item.prerelease) : [];
        return Response.json(
          { source: 'github', releases },
          {
            status: 200,
            headers: { 'Cache-Control': 'no-store' },
          }
        );
      }
    } catch {
      // 直连 GitHub 失败后由渲染进程回退至随包内置日志。
    }
  }
  return failure(503, 'ranking_unavailable');
}

// 本地工作台静态资源内存热缓存（打包后避免频繁磁盘 I/O，单文件 <= 512 KB 才缓存）
const desktopAssetCache = new Map();
const MAX_DESKTOP_CACHE_ITEMS = 128;

async function workspaceResponse(request) {
  const url = new URL(request.url);
  if (url.host !== 'workspace') return failure(404, 'not_found');
  if (apiRoute.test(url.pathname)) return rankingResponse(request, url.pathname);
  if (request.method !== 'GET' && request.method !== 'HEAD') return failure(405, 'method_not_allowed');

  const normalizedPath = url.pathname.replace(/\/+$/, '') || '/';
  const name = pageRoutes.has(normalizedPath) ? 'index.html' : assetRoute.test(url.pathname) && url.pathname.slice(8);
  const type = name && mediaTypes[path.extname(name)];
  if (!type) return failure(404, 'not_found');
  const webRoot = app.isPackaged
    ? path.join(process.resourcesPath, 'web')
    : path.resolve(__dirname, '../../server/web');
  try {
    let content = app.isPackaged ? desktopAssetCache.get(name) : undefined;
    if (!content) {
      content = await readFile(path.join(webRoot, name));
      if (app.isPackaged && content.length <= 524288) {
        if (desktopAssetCache.size >= MAX_DESKTOP_CACHE_ITEMS) {
          desktopAssetCache.delete(desktopAssetCache.keys().next().value);
        }
        desktopAssetCache.set(name, content);
      }
    }
    return new Response(request.method === 'HEAD' ? null : content, {
      headers: {
        'Content-Type': type,
        'Content-Length': String(content.length),
        'Cache-Control': name === 'index.html' ? 'no-cache' : 'public, max-age=3600',
        'Content-Security-Policy': contentPolicy,
        'Referrer-Policy': 'no-referrer',
        'X-Content-Type-Options': 'nosniff',
      },
    });
  } catch (error) {
    if (error.code === 'ENOENT') return failure(404, 'not_found');
    console.error('Workspace resource read failed', error.code);
    return failure(500, 'resource_unavailable');
  }
}

function isTrustedGitHubUrl(rawUrl) {
  try {
    const parsed = new URL(String(rawUrl || '').trim());
    if (parsed.protocol !== 'https:') return false;
    const host = parsed.hostname.toLowerCase();
    return host === 'github.com' || host.endsWith('.githubusercontent.com');
  } catch {
    return false;
  }
}

async function probeGitHubDirectDownload(assetUrl) {
  if (!isTrustedGitHubUrl(assetUrl)) return false;
  try {
    const res = await net.fetch(assetUrl, {
      method: 'GET',
      headers: { Range: 'bytes=0-0', 'User-Agent': 'PodHours-Desktop/3.3.0' },
      credentials: 'omit',
      redirect: 'follow',
      signal: AbortSignal.timeout(4500),
    });
    void res.body?.cancel?.().catch(() => {});
    return res.ok && isTrustedGitHubUrl(res.url || assetUrl);
  } catch {
    return false;
  }
}

function openExternal(url) {
  if (new URL(url).protocol === 'https:') void shell.openExternal(url).catch(console.error);
}

function installDesktopMenu(window) {
  const openInAppDialog = (fnName) => () => {
    if (!window.isDestroyed()) {
      void window.webContents.executeJavaScript(`window.${fnName}?.()`).catch(() => {});
    }
  };
  const helpItems = [
    { label: '检查更新 (Check for Updates)', click: openInAppDialog('podHoursCheckUpdates') },
    { label: '查看更新日志 (Changelog)', click: openInAppDialog('podHoursOpenChangelog') },
    { label: '隐私声明 (Privacy Policy)', click: openInAppDialog('podHoursOpenPrivacy') },
    { label: 'GitHub Releases', click: () => openExternal('https://github.com/Matrtex/PodHours-PodsStats/releases') },
    {
      label: '反馈问题 (GitHub Issues)',
      click: () => openExternal('https://github.com/Matrtex/PodHours-PodsStats/issues/new?template=feedback.yml'),
    },
  ];
  const template =
    process.platform === 'darwin'
      ? [
          {
            label: app.name,
            submenu: [
              { role: 'about' },
              { label: '检查更新…', click: openInAppDialog('podHoursCheckUpdates') },
              { label: '更新日志…', accelerator: 'CmdOrCtrl+Shift+L', click: openInAppDialog('podHoursOpenChangelog') },
              { label: '隐私声明…', click: openInAppDialog('podHoursOpenPrivacy') },
              { type: 'separator' },
              { role: 'services' },
              { type: 'separator' },
              { role: 'hide' },
              { role: 'hideOthers' },
              { role: 'unhide' },
              { type: 'separator' },
              { role: 'quit' },
            ],
          },
          { role: 'editMenu' },
          { role: 'viewMenu' },
          { role: 'windowMenu' },
          { role: 'help', submenu: helpItems },
        ]
      : [{ role: 'fileMenu' }, { role: 'editMenu' }, { role: 'viewMenu' }, { role: 'help', submenu: helpItems }];
  const menu = Menu.buildFromTemplate(template);
  if (process.platform === 'darwin') {
    Menu.setApplicationMenu(menu);
  } else {
    window.setMenu(menu);
    window.setAutoHideMenuBar(true);
  }
}

function computeDesktopDisplayInsets(win) {
  if (!win || win.isDestroyed()) {
    return { source: '', top: 0, right: 0, bottom: 0, left: 0, corner: 0, cutout: false };
  }
  const fullScreen = win.isFullScreen() || (typeof win.isSimpleFullScreen === 'function' && win.isSimpleFullScreen());
  if (process.platform === 'darwin') {
    const disp = screen.getDisplayNearestPoint(win.getBounds());
    const menuBarGap = Math.max(0, (disp.workArea?.y ?? 0) - (disp.bounds?.y ?? 0));
    // Apple Silicon 刘海屏（M1 Pro 及之后机型）菜单栏安全高度通常 >= 30px
    const hasNotch = menuBarGap >= 30;
    const top = fullScreen && hasNotch ? Math.min(48, Math.round(menuBarGap)) : 0;
    return {
      source: fullScreen ? 'macOS 全屏安全区' : '',
      top,
      right: 0,
      bottom: 0,
      left: 0,
      corner: fullScreen ? 8 : 0,
      cutout: Boolean(fullScreen && hasNotch),
    };
  }
  return { source: '', top: 0, right: 0, bottom: 0, left: 0, corner: 0, cutout: false };
}

function openWorkspace() {
  const isMac = process.platform === 'darwin';
  const window = new BrowserWindow({
    width: 1240,
    height: 860,
    minWidth: 320,
    minHeight: 520,
    show: false,
    backgroundColor: '#0b0f14',
    titleBarStyle: isMac ? 'hiddenInset' : 'default',
    autoHideMenuBar: true,
    webPreferences: {
      preload: path.join(__dirname, 'preload.cjs'),
      nodeIntegration: false,
      contextIsolation: true,
      sandbox: true,
      webSecurity: true,
    },
  });
  // 等首帧绘制就绪再展示窗口，避免冷启动瞬间闪白并缩短视觉等待
  window.once('ready-to-show', () => {
    if (!window.isDestroyed()) window.show();
  });
  installDesktopMenu(window);
  const pushInsets = () => {
    if (!window.isDestroyed()) {
      window.webContents.send('podhours-display:insets', computeDesktopDisplayInsets(window));
    }
  };
  window.on('enter-full-screen', pushInsets);
  window.on('leave-full-screen', pushInsets);
  window.on('moved', pushInsets);
  window.webContents.on('did-finish-load', pushInsets);
  window.webContents.setWindowOpenHandler(({ url }) => {
    openExternal(url);
    return { action: 'deny' };
  });
  window.webContents.on('will-navigate', (event, url) => {
    const target = new URL(url);
    if (target.protocol === 'podhours:' && target.host === 'workspace') return;
    event.preventDefault();
    openExternal(url);
  });
  void window.loadURL(`${origin}/`).catch(console.error);
}

app
  .whenReady()
  .then(() => {
    session.defaultSession.setPermissionRequestHandler((_contents, _permission, allow) => allow(false));
    session.defaultSession.setPermissionCheckHandler(() => false);
    protocol.handle('podhours', workspaceResponse);

    // 注册桌面端本机 AI 硬件探测与推理 IPC（支持 Windows NPU / DirectML / Foundry Local / Ollama / GGUF）
    ipcMain.handle('podhours-ai:probe', () => probeDesktopAI(selectedModelPath));
    ipcMain.handle('podhours-ai:generate', (_event, payload) =>
      generateDesktopInsight({
        systemPrompt: String(payload?.systemPrompt || '').slice(0, 2000),
        userPrompt: String(payload?.userPrompt || '').slice(0, 4000),
        preferredBackend: String(payload?.preferredBackend || 'auto'),
        modelPath: selectedModelPath,
      })
    );
    ipcMain.handle('podhours-ai:pick-model', async () => {
      const win = BrowserWindow.getFocusedWindow();
      const res = await dialog.showOpenDialog(win ?? undefined, {
        title: '选择本地 GGUF 或 ONNX 模型文件',
        properties: ['openFile'],
        filters: [{ name: 'Local AI Model', extensions: ['gguf', 'onnx'] }],
      });
      if (res.canceled || !res.filePaths?.length)
        return { selected: false, model: selectedModelPath ? path.basename(selectedModelPath) : '' };
      selectedModelPath = res.filePaths[0];
      return { selected: true, model: path.basename(selectedModelPath) };
    });
    ipcMain.handle('podhours-ai:clear-model', () => {
      selectedModelPath = '';
      return { cleared: true };
    });
    // 桌面端自定义云端 AI 终结点代理：保持渲染进程 CSP 铁壁的同时绕过跨域限制，仅放行 https 与本地/局域网 http
    const activeCloudRequests = new Map();
    ipcMain.handle('podhours-ai:cloud-abort', (_event, requestId) => {
      const key = String(requestId || '');
      const controller = activeCloudRequests.get(key);
      if (controller) {
        controller.abort();
        activeCloudRequests.delete(key);
        return true;
      }
      return false;
    });
    ipcMain.handle('podhours-ai:cloud-request', async (_event, payload) => {
      const reqId = String(payload?.requestId || '');
      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), 60000);
      if (reqId) activeCloudRequests.set(reqId, controller);
      try {
        const rawUrl = String(payload?.url || '').trim();
        const parsed = new URL(rawUrl);
        const host = parsed.hostname.toLowerCase();
        const allowedHttp =
          parsed.protocol === 'http:' &&
          (host === 'localhost' ||
            host === '127.0.0.1' ||
            host === '::1' ||
            host.startsWith('192.168.') ||
            host.startsWith('10.') ||
            host.endsWith('.local'));
        if (parsed.protocol !== 'https:' && !allowedHttp) {
          return { ok: false, error: '仅允许连接 HTTPS 终结点或本机/局域网 HTTP 网关。' };
        }
        const rawBody = String(payload?.body || '');
        if (rawBody.length > 262144) {
          return { ok: false, error: '请求体过大，已拒绝发送。' };
        }
        const safeHeaders = { 'Content-Type': 'application/json' };
        const allowedHeaderKeys = new Set([
          'authorization',
          'x-api-key',
          'api-key',
          'anthropic-version',
          'x-goog-api-key',
          'content-type',
        ]);
        for (const [k, v] of Object.entries(payload?.headers || {})) {
          if (allowedHeaderKeys.has(k.toLowerCase()) && typeof v === 'string') {
            safeHeaders[k] = v.slice(0, 1024);
          }
        }
        const upstream = await net.fetch(parsed.toString(), {
          method: 'POST',
          headers: safeHeaders,
          body: rawBody,
          credentials: 'omit',
          signal: controller.signal,
        });
        const text = await upstream.text();
        if (text.length > 2 * 1024 * 1024) {
          return { ok: false, error: '云端响应超出体积上限。' };
        }
        if (!upstream.ok) {
          return { ok: false, error: `HTTP ${upstream.status}: ${text.slice(0, 160)}` };
        }
        return { ok: true, json: JSON.parse(text) };
      } catch (err) {
        if (controller.signal.aborted) {
          return { ok: false, aborted: true, error: '请求已取消' };
        }
        return { ok: false, error: String(err?.message || '云端终结点连接失败') };
      } finally {
        clearTimeout(timeoutId);
        if (reqId) activeCloudRequests.delete(reqId);
      }
    });
    ipcMain.handle('podhours-display:probe', (event) => {
      const win = BrowserWindow.fromWebContents(event.sender);
      return computeDesktopDisplayInsets(win);
    });
    // 桌面端智能更新下载：先探测能否直连 GitHub 下载安装包，可达则直连落盘，否则跳转 Release 页面。
    ipcMain.handle('podhours-update:download', async (event, payload) => {
      const fallbackRelease = 'https://github.com/Matrtex/PodHours-PodsStats/releases';
      const rawRelease = String(payload?.releaseUrl || '').trim();
      const releaseUrl = isTrustedGitHubUrl(rawRelease) ? rawRelease : fallbackRelease;
      const assetUrl = String(payload?.assetUrl || '').trim();
      const win = BrowserWindow.fromWebContents(event.sender) || BrowserWindow.getAllWindows()[0];

      if (assetUrl && win && !win.isDestroyed() && (await probeGitHubDirectDownload(assetUrl))) {
        const downloadsDir = app.getPath('downloads');
        const fallbackName = path.basename(new URL(assetUrl).pathname) || 'PodHours-update';
        session.defaultSession.once('will-download', (_e, item) => {
          const safeName = path.basename(item.getFilename() || fallbackName);
          const savePath = path.join(downloadsDir, safeName);
          item.setSavePath(savePath);
          item.once('done', (_doneEvent, state) => {
            if (state === 'completed') shell.showItemInFolder(savePath);
            else openExternal(releaseUrl);
          });
        });
        win.webContents.downloadURL(assetUrl);
        return { ok: true, mode: 'direct', fileName: fallbackName };
      }

      openExternal(releaseUrl);
      return { ok: true, mode: 'release', url: releaseUrl };
    });
    // 桌面端海报多平台直分享：原生将高清 PNG 写入系统图片剪贴板，并安全放行白名单社交平台发布页。
    ipcMain.handle('podhours-poster:share', async (_event, payload) => {
      try {
        const b64 = String(payload?.pngBase64 || '').trim();
        if (!b64 || b64.length > 20 * 1024 * 1024) {
          return { copied: false, opened: false };
        }
        const img = nativeImage.createFromBuffer(Buffer.from(b64, 'base64'));
        if (img.isEmpty()) {
          return { copied: false, opened: false };
        }
        clipboard.writeImage(img);
        let opened = false;
        const rawUrl = String(payload?.openUrl || '').trim();
        if (rawUrl) {
          try {
            const parsed = new URL(rawUrl);
            if (parsed.protocol === 'https:' && trustedSocialShareHosts.has(parsed.hostname.toLowerCase())) {
              openExternal(parsed.toString());
              opened = true;
            }
          } catch {
            // 忽略非法 URL
          }
        }
        return { copied: true, opened };
      } catch {
        return { copied: false, opened: false };
      }
    });

    openWorkspace();
    app.on('activate', () => {
      if (!BrowserWindow.getAllWindows().length) openWorkspace();
    });
  })
  .catch(console.error);

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});
