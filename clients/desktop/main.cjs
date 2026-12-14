// Electron 桌面主进程：自定义协议托管静态工作台、菜单栏、IPC 与本地 AI 桥接。

const { app, BrowserWindow, dialog, ipcMain, Menu, net, protocol, screen, session, shell } = require('electron');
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
const pageRoutes = new Set(['/', '/import', '/report', '/catalog', '/tools', '/leaderboard']);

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
    ipcMain.handle('podhours-display:probe', (event) => {
      const win = BrowserWindow.fromWebContents(event.sender);
      return computeDesktopDisplayInsets(win);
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
