import { useEffect, useState } from 'react';

let bootPromise = null;

// 按运行环境解析底层共享引擎路径（兼容独立服务 ASSET_TAG、Pages 子路径、Electron、Android 与 Vite dev）
function resolveEngineUrls(assetBase) {
  if (import.meta.env.DEV) {
    return {
      appearanceUrl: '/assets/scripts/appearance.js',
      appUrl: '/assets/scripts/app.js',
    };
  }
  const base = (assetBase || '/assets').replace(/\/+$/, '');
  return {
    appearanceUrl: `${base}/scripts/appearance.js`,
    appUrl: `${base}/scripts/app.js`,
  };
}

// 在 React 组件树挂载/水合完成后，幂等初始化主题外观、异形屏探针、多语言与核心工作台引擎
export function useWorkbenchEngine(assetBase) {
  const [ready, setReady] = useState(false);

  useEffect(() => {
    let active = true;
    if (!bootPromise) {
      const { appearanceUrl, appUrl } = resolveEngineUrls(assetBase);
      // 并行预取外观与主工作台模块，若当前设置了扩展语言则等待其懒加载词典就绪
      const localeUrl = import.meta.env.DEV
        ? '/assets/scripts/locale.js'
        : `${(assetBase || '/assets').replace(/\/+$/, '')}/scripts/locale.js`;
      bootPromise = Promise.all([import(/* @vite-ignore */ appearanceUrl), import(/* @vite-ignore */ appUrl)]).then(
        async () => {
          const loc = await import(/* @vite-ignore */ localeUrl);
          if (typeof loc.whenLocaleReady === 'function') await loc.whenLocaleReady();
          window.__podHoursReady = true;
        }
      );
    }
    bootPromise
      .then(() => {
        if (active) setReady(true);
      })
      .catch((err) => {
        // 保留控制台告警以便定位资源加载异常
        console.error('[PodHours React] 引擎初始化失败:', err);
      });
    return () => {
      active = false;
    };
  }, [assetBase]);

  return ready;
}
