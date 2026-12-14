import { StrictMode } from 'react';
import { createRoot, hydrateRoot } from 'react-dom/client';
import App from './App';

// 在首帧同步阶段提前接住浏览器的 beforeinstallprompt，避免异步引擎加载晚于事件派发而漏掉安装入口
if (typeof window !== 'undefined') {
  window.addEventListener('beforeinstallprompt', (event) => {
    event.preventDefault();
    window.__podHoursDeferredInstallPrompt = event;
  });
}

// 从当前模块脚本 URL（/assets[/v-xxx]/scripts/react-app.js）反推静态资源基路径，保证与服务端及 Pages 子路径严格一致
function detectAssetBase() {
  if (import.meta.env.DEV) return '/assets';
  try {
    const pathname = new URL(/* @vite-ignore */ '..', import.meta.url).pathname.replace(/\/+$/, '');
    if (pathname) return pathname;
  } catch {
    // 兜底使用默认 /assets
  }
  return '/assets';
}

const rootEl = document.getElementById('root');
if (rootEl) {
  const assetBase = detectAssetBase();
  const tree = (
    <StrictMode>
      <App assetBase={assetBase} />
    </StrictMode>
  );
  // 存在 SSR 预渲染内容时使用 hydrateRoot 无闪屏接管；dev 模式空容器则使用 createRoot
  if (rootEl.hasChildNodes()) {
    hydrateRoot(rootEl, tree);
  } else {
    createRoot(rootEl).render(tree);
  }
}
