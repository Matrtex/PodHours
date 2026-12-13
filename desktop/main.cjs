const { app, BrowserWindow, dialog, ipcMain, Menu, net, protocol, session, shell } = require('electron');
const { readFile } = require('node:fs/promises');
const path = require('node:path');
const { generateDesktopInsight, probeDesktopAI } = require('./local-ai.cjs');

let selectedModelPath = '';

const origin = 'podhours://workspace';
const rankingOrigins = ['https://podhours.daipai.dev', 'https://api.podhours.daipai.dev'];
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
  "default-src 'none'", "script-src 'self'", "style-src 'self'",
  "img-src 'self' blob:", "font-src 'self'", "worker-src 'self'", "connect-src 'self'",
  "base-uri 'none'", "form-action 'self'", "frame-ancestors 'none'",
].join('; ');
const apiRoute = /^\/api\/v2\/(?:periods|insights|board\/(?:week|month|year)|entry(?:\/(?:week|month|year))?)$/;
const assetRoute = /^\/assets\/(?:(?:vendor|device-photos)\/)?[A-Za-z0-9_-]+(?:\.[A-Za-z0-9_-]+)*$/;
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
        method: request.method, headers, body, credentials: 'omit', redirect: 'error',
        signal: AbortSignal.timeout(12000),
      });
      if ((upstream.status === 404 || upstream.status === 405) && i + 1 < rankingOrigins.length) {
        continue;
      }
      return new Response(upstream.body, {
        status: upstream.status,
        headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' },
      });
    } catch {
      // 主源不可达或尚未配置路径转发时，继续尝试备用 API 域名。
    }
  }
  return failure(503, 'ranking_unavailable');
}

async function workspaceResponse(request) {
  const url = new URL(request.url);
  if (url.host !== 'workspace') return failure(404, 'not_found');
  if (apiRoute.test(url.pathname)) return rankingResponse(request, url.pathname);
  if (request.method !== 'GET' && request.method !== 'HEAD') return failure(405, 'method_not_allowed');

  const normalizedPath = url.pathname.replace(/\/+$/, '') || '/';
  const name = pageRoutes.has(normalizedPath) ? 'index.html' : assetRoute.test(url.pathname) && url.pathname.slice(8);
  const type = name && mediaTypes[path.extname(name)];
  if (!type) return failure(404, 'not_found');
  const webRoot = app.isPackaged ? path.join(process.resourcesPath, 'web') : path.resolve(__dirname, '../server/web');
  try {
    const content = await readFile(path.join(webRoot, name));
    return new Response(request.method === 'HEAD' ? null : content, {
      headers: {
        'Content-Type': type,
        'Content-Length': String(content.length),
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
    { label: '查看更新日志 (Changelog)', click: openInAppDialog('podHoursOpenChangelog') },
    { label: 'GitHub Releases', click: () => openExternal('https://github.com/Matrtex/PodHours/releases') },
    { label: '反馈问题 (GitHub Issues)', click: () => openExternal('https://github.com/Matrtex/PodHours/issues/new?template=feedback.yml') },
  ];
  const template = process.platform === 'darwin'
    ? [
        {
          label: app.name,
          submenu: [
            { role: 'about' },
            { label: '更新日志…', accelerator: 'CmdOrCtrl+Shift+L', click: openInAppDialog('podHoursOpenChangelog') },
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
    : [
        { role: 'fileMenu' },
        { role: 'editMenu' },
        { role: 'viewMenu' },
        { role: 'help', submenu: helpItems },
      ];
  const menu = Menu.buildFromTemplate(template);
  if (process.platform === 'darwin') {
    Menu.setApplicationMenu(menu);
  } else {
    window.setMenu(menu);
    window.setAutoHideMenuBar(true);
  }
}

function openWorkspace() {
  const isMac = process.platform === 'darwin';
  const window = new BrowserWindow({
    width: 1240,
    height: 860,
    minWidth: 320,
    minHeight: 520,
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
  installDesktopMenu(window);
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

app.whenReady().then(() => {
  session.defaultSession.setPermissionRequestHandler((_contents, _permission, allow) => allow(false));
  session.defaultSession.setPermissionCheckHandler(() => false);
  protocol.handle('podhours', workspaceResponse);

  // 注册桌面端本机 AI 硬件探测与推理 IPC（支持 Windows NPU / DirectML / Foundry Local / Ollama / GGUF）
  ipcMain.handle('podhours-ai:probe', () => probeDesktopAI(selectedModelPath));
  ipcMain.handle('podhours-ai:generate', (_event, payload) => generateDesktopInsight({
    systemPrompt: String(payload?.systemPrompt || '').slice(0, 2000),
    userPrompt: String(payload?.userPrompt || '').slice(0, 4000),
    preferredBackend: String(payload?.preferredBackend || 'auto'),
    modelPath: selectedModelPath,
  }));
  ipcMain.handle('podhours-ai:pick-model', async () => {
    const win = BrowserWindow.getFocusedWindow();
    const res = await dialog.showOpenDialog(win ?? undefined, {
      title: '选择本地 GGUF 或 ONNX 模型文件',
      properties: ['openFile'],
      filters: [{ name: 'Local AI Model', extensions: ['gguf', 'onnx'] }],
    });
    if (res.canceled || !res.filePaths?.length) return { selected: false, model: selectedModelPath ? path.basename(selectedModelPath) : '' };
    selectedModelPath = res.filePaths[0];
    return { selected: true, model: path.basename(selectedModelPath) };
  });
  ipcMain.handle('podhours-ai:clear-model', () => {
    selectedModelPath = '';
    return { cleared: true };
  });

  openWorkspace();
  app.on('activate', () => {
    if (!BrowserWindow.getAllWindows().length) openWorkspace();
  });
}).catch(console.error);

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});
