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

// 单页多视图路由与导航栏液态指示滑块
const views = [...document.querySelectorAll('.app-view')];
const navContainer = document.querySelector('.site-nav');
const navIndicator = navContainer?.querySelector('.nav-indicator');
const navigation = [...document.querySelectorAll('.site-nav a[href^="#"]')].map((link) => ({
  id: link.hash.slice(1),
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

export function isPublicView() {
  return navigation.some(({ id, link }) => link.hash === location.hash && !link.hidden && id !== 'import' && id !== 'report');
}

export function setReportAvailable(available) {
  hasReport = available;
  syncActiveView();
}

function syncActiveView({ scrollTop = false } = {}) {
  // 工作台与报告共用首个位置。更换文件时可以从横幅返回已载入的报告。
  const requested = location.hash.slice(1) || 'import';
  const target = navigation.find(({ id }) => id === requested
    && (id !== 'report' || hasReport) && (id !== 'leaderboard' || !inAndroidApp)) ?? navigation[0];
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
  requestAnimationFrame(updateNavIndicator);
  if (scrollTop) {
    if (!document.querySelector('dialog[open]')) {
      document.getElementById(target.id).focus({ preventScroll: true });
    }
    window.scrollTo({ top: 0, behavior: reducedMotion.matches ? 'auto' : 'smooth' });
  }
}

if (navContainer) {
  new ResizeObserver(updateNavIndicator).observe(navContainer);
}
window.addEventListener(localeEvent, () => requestAnimationFrame(updateNavIndicator));
window.addEventListener('hashchange', () => syncActiveView({ scrollTop: true }));
if (inAndroidApp) {
  for (const link of document.querySelectorAll('a[href="#leaderboard"], .download-link')) link.hidden = true;
}
document.querySelector('.skip-link').addEventListener('click', (event) => {
  event.preventDefault();
  const main = document.getElementById('main');
  main.focus({ preventScroll: true });
  main.scrollIntoView({ block: 'start' });
});
syncActiveView();
