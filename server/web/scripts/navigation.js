// Clean URL 单页导航路由与顶部导航指示条动画控制器。

import { localeEvent } from './locale.js';
import { inAndroidApp } from './audio-devices.js';

const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
const root = document.documentElement;
const header = document.querySelector('.site-header');
const headerRow = header.querySelector('.header-inner');
const actions = header.querySelector('.header-actions');
const brand = header.querySelector('.brand');
const wordmark = brand.querySelector('.brand-name');
const logo = brand.querySelector('.brand-mark');

function updateHeaderLayout() {
  // 隐藏文字时仍保留其固有宽度，避免临界尺寸来回切换。
  const brandWidth = logo.offsetWidth + parseFloat(getComputedStyle(brand).columnGap) + wordmark.offsetWidth;
  const available = headerRow.clientWidth - parseFloat(getComputedStyle(headerRow).columnGap) - actions.offsetWidth;
  brand.classList.toggle('icon-only', available < brandWidth);
  root.style.setProperty('--header-height', `${header.offsetHeight}px`);
}

const headerObserver = new ResizeObserver(updateHeaderLayout);
for (const element of [header, headerRow, actions, wordmark]) {
  headerObserver.observe(element);
}
updateHeaderLayout();

// 单页多视图路由与导航栏液态指示滑块（标准无 # Pathname 路由）
export const viewEvent = 'podhours:viewchange';

const rawBasePath = document.querySelector('meta[name="podhours-base-path"]')?.getAttribute('content') || '';
const basePath = rawBasePath.trim().replace(/\/+$/, '');
const viewIds = ['import', 'report', 'catalog', 'tools', 'leaderboard', 'downloads'];
const validViewSet = new Set(viewIds);
const routePaths = {
  import: '/',
  report: '/report',
  catalog: '/catalog',
  tools: '/tools',
  leaderboard: '/leaderboard',
  downloads: '/downloads',
};

function stripBase(pathname) {
  if (basePath && (pathname === basePath || pathname.startsWith(`${basePath}/`))) {
    return pathname.slice(basePath.length) || '/';
  }
  return pathname;
}

function withBase(routePath) {
  if (!basePath) return routePath;
  return routePath === '/' ? `${basePath}/` : `${basePath}${routePath}`;
}

const views = [...document.querySelectorAll('.app-view')];
const navContainer = document.querySelector('.site-nav');
const navIndicator = navContainer?.querySelector('.nav-indicator');

function parseViewFromPath(pathname, hash = '') {
  const hashId = hash.replace(/^#/, '').toLowerCase();
  if (validViewSet.has(hashId)) return hashId;
  const normalized = stripBase(pathname).replace(/\/+$/, '') || '/';
  if (normalized === '/' || normalized === '/import' || normalized === '/assets/index.html') return 'import';
  const candidate = normalized.startsWith('/') ? normalized.slice(1) : normalized;
  return validViewSet.has(candidate) ? candidate : 'import';
}

function resolveAnchorView(anchor) {
  if (!(anchor instanceof HTMLAnchorElement)) return null;
  if (anchor.target && anchor.target !== '_self') return null;
  if (anchor.hasAttribute('download')) return null;
  let url;
  try {
    url = new URL(anchor.href);
  } catch {
    return null;
  }
  if (url.origin !== location.origin) return null;
  const hashId = url.hash.replace(/^#/, '').toLowerCase();
  // 同页正文锚点（如 #main 跳链）不拦截为视图切换
  if (url.hash && url.pathname === location.pathname && !validViewSet.has(hashId)) return null;
  if (validViewSet.has(hashId)) return hashId;
  const normalized = stripBase(url.pathname).replace(/\/+$/, '') || '/';
  if (normalized === '/' || normalized === '/import') return 'import';
  const candidate = normalized.slice(1);
  return validViewSet.has(candidate) ? candidate : null;
}

const navigation = [...document.querySelectorAll('.site-nav a')].map((link) => ({
  id: link.id.replace(/-nav$/, '') || resolveAnchorView(link) || 'import',
  link,
}));

function updateNavIndicator() {
  if (!navContainer || !navIndicator) return;
  const active = navigation.find(({ link }) => link.getAttribute('aria-current') === 'page' && !link.hidden);
  if (!active || !active.link.offsetWidth) {
    navContainer.classList.remove('has-indicator');
    navIndicator.classList.remove('is-ready');
    return;
  }
  navContainer.classList.add('has-indicator');
  navIndicator.style.inlineSize = `${active.link.offsetWidth}px`;
  navIndicator.style.blockSize = `${active.link.offsetHeight}px`;
  navIndicator.style.transform = `translate3d(${active.link.offsetLeft}px, ${active.link.offsetTop}px, 0)`;
  navIndicator.classList.add('is-ready');
}

let hasReport = false;
let activeViewId = '';

export function currentViewId() {
  return activeViewId || parseViewFromPath(location.pathname, location.hash);
}

export function isPublicView() {
  const current = currentViewId();
  return navigation.some(({ id, link }) => id === current && !link.hidden && id !== 'import' && id !== 'report');
}

export function setReportAvailable(available) {
  hasReport = available;
  syncActiveView({ historyMode: 'replace', emit: true });
}

function syncBrowserURL(targetId, historyMode) {
  if (location.protocol === 'file:' || historyMode === 'none') return;
  const targetPath = withBase(routePaths[targetId] ?? '/');
  const hashId = location.hash.replace(/^#/, '').toLowerCase();
  const hasStaleRouteHash = Boolean(location.hash) && (validViewSet.has(hashId) || hashId === '');
  if (location.pathname !== targetPath || hasStaleRouteHash) {
    const nextUrl = `${targetPath}${location.search}`;
    if (historyMode === 'push') {
      history.pushState({ view: targetId }, '', nextUrl);
    } else {
      history.replaceState({ view: targetId }, '', nextUrl);
    }
  }
}

function syncActiveView({ requestedId = null, historyMode = 'replace', scrollTop = false, emit = false } = {}) {
  // 工作台与报告共用首个位置。更换文件时可以从横幅返回已载入的报告。
  const requested = requestedId ?? parseViewFromPath(location.pathname, location.hash);
  const target =
    navigation.find(
      ({ id }) => id === requested && (id !== 'report' || hasReport) && (id !== 'leaderboard' || !inAndroidApp)
    ) ?? navigation[0];
  const previousViewId = activeViewId;
  activeViewId = target.id;
  const showReport = hasReport && target.id !== 'import';
  document.getElementById('import-nav').hidden = showReport;
  document.getElementById('report-nav').hidden = !showReport;
  for (const view of views) {
    view.hidden = view.id !== target.id;
  }
  for (const item of navigation) {
    if (item === target) {
      item.link.setAttribute('aria-current', 'page');
    } else {
      item.link.removeAttribute('aria-current');
    }
  }
  const effectiveMode = target.id !== requested && historyMode === 'none' ? 'replace' : historyMode;
  syncBrowserURL(target.id, effectiveMode);
  requestAnimationFrame(updateNavIndicator);
  if (scrollTop) {
    if (!document.querySelector('dialog[open]')) {
      document.getElementById(target.id).focus({ preventScroll: true });
    }
    window.scrollTo({ top: 0, behavior: reducedMotion.matches ? 'auto' : 'smooth' });
  }
  if (emit && previousViewId && previousViewId !== target.id) {
    window.dispatchEvent(new CustomEvent(viewEvent, { detail: { view: target.id, previous: previousViewId } }));
  }
}

export function navigateTo(viewId, { replace = false, scrollTop = true } = {}) {
  if (!validViewSet.has(viewId)) viewId = 'import';
  syncActiveView({
    requestedId: viewId,
    historyMode: replace ? 'replace' : 'push',
    scrollTop,
    emit: true,
  });
}

document.addEventListener('click', (event) => {
  if (
    event.defaultPrevented ||
    event.button !== 0 ||
    event.metaKey ||
    event.ctrlKey ||
    event.shiftKey ||
    event.altKey
  ) {
    return;
  }
  const anchor = event.target instanceof Element ? event.target.closest('a[href]') : null;
  const targetView = resolveAnchorView(anchor);
  if (!targetView) return;
  event.preventDefault();
  navigateTo(targetView, { scrollTop: true });
});

if (navContainer) {
  new ResizeObserver(updateNavIndicator).observe(navContainer);
}
window.addEventListener(localeEvent, () => requestAnimationFrame(updateNavIndicator));
window.addEventListener('popstate', () => syncActiveView({ historyMode: 'none', scrollTop: true, emit: true }));
window.addEventListener('hashchange', () => syncActiveView({ historyMode: 'replace', scrollTop: true, emit: true }));
if (inAndroidApp) {
  for (const link of document.querySelectorAll('a[href="/leaderboard"], a[href="#leaderboard"]')) link.hidden = true;
}
document.querySelector('.skip-link').addEventListener('click', (event) => {
  event.preventDefault();
  const main = document.getElementById('main');
  main.focus({ preventScroll: true });
  main.scrollIntoView({ block: 'start' });
});
syncActiveView({ historyMode: 'replace', emit: false });
