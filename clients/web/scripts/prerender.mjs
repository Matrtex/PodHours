#!/usr/bin/env node
// 构建后预渲染脚本：通过 Vite SSR 加载 React <App /> 生成零白屏的 server/web/index.html，
// 保留原有全部 SEO Meta、JSON-LD、PWA Manifest 与 13 份原生 CSS 样式表加载顺序。
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createElement } from 'react';
import { renderToString } from 'react-dom/server';
import { createServer } from 'vite';

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const webDir = path.resolve(scriptDir, '..');
const outHtmlPath = path.resolve(webDir, '../../server/web/index.html');

const STYLESHEETS = [
  'themes.css',
  'styles.css',
  'header-menus.css',
  'workbench.css',
  'report.css',
  'catalog-leaderboard.css',
  'downloads.css',
  'report-fun.css',
  'badge-medals.css',
  'holidays.css',
  'holiday-decorations.css',
  'winter-theme.css',
  'modals-diagnostics.css',
  'headphone-tools.css',
  'workspace-lock.css',
  'ai-chat.css',
  'liquid-ui.css',
  'liquid-controls.css',
];

const JSON_LD = JSON.stringify({
  '@context': 'https://schema.org',
  '@type': 'WebApplication',
  name: 'PodHours',
  url: 'https://podhours.daipai.dev/',
  applicationCategory: 'HealthApplication',
  operatingSystem: 'Web',
  inLanguage: ['zh-CN', 'zh-TW', 'en', 'ja', 'ko', 'fr', 'de', 'es', 'pt-BR', 'ru', 'ar'],
  description: '在浏览器中本地分析 Apple 健康耳机聆听记录。原始健康文件不会上传。',
  isAccessibleForFree: true,
});

function buildDocument(markup) {
  const cssLinks = STYLESHEETS.map((file) => `  <link rel="stylesheet" href="/assets/styles/${file}">`).join('\n');
  return `<!doctype html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
  <meta name="apple-mobile-web-app-capable" content="yes">
  <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
  <meta name="mobile-web-app-capable" content="yes">
  <meta name="color-scheme" content="light dark">
  <meta name="theme-color" content="#eef3f6" media="(prefers-color-scheme: light)">
  <meta name="theme-color" content="#0b0f14" media="(prefers-color-scheme: dark)">
  <meta name="description" content="在浏览器中分析 Apple 健康的耳机聆听数据，浏览耳机型号和公开聆听排行榜。">
  <meta name="robots" content="index,follow,max-image-preview:large">
  <meta name="application-name" content="PodHours">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="PodHours">
  <meta property="og:title" content="PodHours · 耳机聆听报告">
  <meta property="og:description" content="在浏览器中本地分析 Apple 健康耳机聆听记录。">
  <meta property="og:url" content="https://podhours.daipai.dev/">
  <meta property="og:image" content="https://podhours.daipai.dev/assets/images/listening-hero.webp">
  <meta property="og:image:alt" content="PodHours 耳机聆听报告">
  <meta property="og:locale" content="zh_CN">
  <meta name="twitter:card" content="summary">
  <link rel="canonical" href="https://podhours.daipai.dev/">
  <script type="application/ld+json">${JSON_LD}</script>
  <title>PodHours · 耳机聆听报告</title>
  <link rel="icon" type="image/svg+xml" href="/assets/images/favicon.svg">
  <link rel="apple-touch-icon" sizes="180x180" href="/assets/images/apple-touch-icon.png">
  <link rel="manifest" href="/manifest.webmanifest">
  <script data-cfasync="false" src="/assets/scripts/theme-boot.js"></script>
${cssLinks}
  <link rel="modulepreload" href="/assets/scripts/react-vendor.js">
  <link rel="modulepreload" href="/assets/scripts/appearance.js">
  <link rel="modulepreload" href="/assets/scripts/app.js">
  <script type="module" data-cfasync="false" src="/assets/scripts/react-app.js"></script>
</head>
<body>
  <div id="root">${markup}</div>
</body>
</html>
`;
}

const vite = await createServer({
  root: webDir,
  server: { middlewareMode: true },
  appType: 'custom',
  logLevel: 'error',
});

try {
  const { default: App } = await vite.ssrLoadModule('/src/App.jsx');
  const markup = renderToString(createElement(App, { assetBase: '/assets' }));
  fs.writeFileSync(outHtmlPath, buildDocument(markup), 'utf8');
  console.log('[OK] React 预渲染完成:', path.relative(path.resolve(webDir, '../..'), outHtmlPath));
} finally {
  await vite.close();
}
