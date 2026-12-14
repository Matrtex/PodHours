// 主题配色、深浅模式、节日自动切换、冬季特效与极简省电模式控制器。

import { translate, localeEvent } from './locale.js';
import {
  detectHolidayTheme,
  FESTIVAL_LABELS,
  isFestivalTheme,
  isWintryFestival,
  syncFestivalChrome,
} from './holidays.js';
import { createWinterRenderer } from './winter-canvas.js';
import { installDisplayInsets } from './display-insets.js';

const themeKey = 'podhours.web.theme';
const autoHolidayKey = 'podhours.web.autoHoliday';
const resolvedHolidayKey = 'podhours.web.resolvedHoliday';
const minimalKey = 'podhours.web.minimalEffects';
const glassOpacityKey = 'podhours.web.glassOpacity';
const DEFAULT_GLASS_OPACITY = 55;
const winterKeys = {
  snowfall: 'podhours.web.winter.snowfall',
  frost: 'podhours.web.winter.frost',
  snowcap: 'podhours.web.winter.snowcap',
};
const lightThemes = new Set(['white', 'frost', 'sakura', 'lavender', 'mint']);
const appearanceMenu = document.getElementById('appearance-menu');
const choices = [...appearanceMenu.querySelectorAll('button[data-theme-choice]')];
const holidayCollapse = document.getElementById('holiday-collapse');
const holidayCollapseSummary = holidayCollapse?.querySelector('summary');
const holidayAutoChip = document.getElementById('holiday-auto-chip');
const autoHolidayButton = document.getElementById('auto-holiday-toggle');
const themeSearch = document.getElementById('theme-search');
const themeEmpty = document.getElementById('theme-empty');
const winterButtons = {
  snowfall: document.getElementById('winter-snowfall-toggle'),
  frost: document.getElementById('winter-frost-toggle'),
  snowcap: document.getElementById('winter-snowcap-toggle'),
};
const winterAllButton = document.getElementById('winter-all-toggle');
const minimalToggleButton = document.getElementById('minimal-effects-toggle');
const glassCollapse = document.getElementById('glass-opacity-collapse');
const glassCollapseSummary = glassCollapse?.querySelector('summary');
const glassRange = document.getElementById('glass-opacity-range');
const glassVal = document.getElementById('glass-opacity-val');
const glassBadge = document.getElementById('glass-opacity-badge');
const glassResetButton = document.getElementById('glass-opacity-reset');
const glassPresetButtons = [...appearanceMenu.querySelectorAll('button[data-glass-preset]')];
const winterCanvas = document.getElementById('winter-canvas');
const themeSummary = appearanceMenu.querySelector('summary');
const deviceScheme = window.matchMedia('(prefers-color-scheme: dark)');
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
const root = document.documentElement;
const themeColors = document.querySelectorAll('meta[name="theme-color"]');

if (/Electron/i.test(navigator.userAgent) && /Mac/i.test(navigator.platform || navigator.userAgent)) {
  document.body.classList.add('is-desktop-mac');
}

function readStorage(key) {
  try {
    return localStorage.getItem(key);
  } catch {
    return null;
  }
}

function writeStorage(key, value) {
  try {
    localStorage.setItem(key, value);
  } catch {
    // 隐私模式禁用存储时保留当前会话状态。
  }
}

function readWinterFlag(key) {
  const stored = readStorage(key);
  if (stored === 'true' || stored === 'false') return stored === 'true';
  // 默认开启冬季三件套特效，用户可在调色盘面板主动关闭并持久化。
  return true;
}

const rememberedTheme = readStorage(themeKey);
let selectedTheme = choices.some((choice) => choice.dataset.themeChoice === rememberedTheme)
  ? rememberedTheme
  : 'system';
const rememberedAutoHoliday = readStorage(autoHolidayKey);
let autoHoliday = rememberedAutoHoliday === null ? true : rememberedAutoHoliday === 'true';
const winterState = {
  snowfall: readWinterFlag(winterKeys.snowfall),
  frost: readWinterFlag(winterKeys.frost),
  snowcap: readWinterFlag(winterKeys.snowcap),
};
let minimalEffects = readStorage(minimalKey) === 'true';
const storedGlass = Number(readStorage(glassOpacityKey));
let glassOpacity =
  readStorage(glassOpacityKey) !== null && Number.isFinite(storedGlass)
    ? Math.max(0, Math.min(100, Math.round(storedGlass)))
    : DEFAULT_GLASS_OPACITY;

const sparkBursts = [];

function spawnFestivalBurst() {
  if (minimalEffects || reducedMotion.matches) return;
  const now = performance.now();
  const originX = Math.max(40, window.innerWidth - 50);
  const originY = Math.max(40, window.innerHeight - 60);
  for (let i = 0; i < 16; i += 1) {
    const angle = -Math.PI + (Math.PI * i) / 15 + (Math.random() - 0.5) * 0.25;
    const speed = 75 + Math.random() * 115;
    sparkBursts.push({
      x: originX,
      y: originY,
      vx: Math.cos(angle) * speed,
      vy: Math.sin(angle) * speed - 30,
      born: now,
      life: 900 + Math.random() * 450,
      size: 2.2 + Math.random() * 2.4,
      hue: i % 3 === 0 ? '255, 224, 130' : i % 3 === 1 ? '255, 118, 128' : '255, 255, 255',
    });
  }
}

function activeThemeName() {
  if (selectedTheme !== 'system') return selectedTheme;
  if (autoHoliday) {
    const todayFest = detectHolidayTheme(new Date());
    if (todayFest) return todayFest;
  }
  return deviceScheme.matches ? 'graphite' : 'white';
}

function syncHolidayChip(todayFest) {
  autoHolidayButton?.setAttribute('aria-pressed', String(autoHoliday));
  if (!holidayAutoChip) return;
  if (todayFest) {
    const name = translate(FESTIVAL_LABELS[todayFest] || todayFest);
    holidayAutoChip.textContent = name;
    holidayAutoChip.hidden = false;
  } else {
    holidayAutoChip.hidden = true;
    holidayAutoChip.textContent = '';
  }
}

function applyTheme() {
  const prevScheme = root.dataset.scheme;
  const prevTheme = root.dataset.theme;
  const now = new Date();
  const todayFest = detectHolidayTheme(now);
  const dayKey = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
  writeStorage(resolvedHolidayKey, `${dayKey}|${todayFest || ''}`);
  const themeName = activeThemeName();
  const nextScheme = lightThemes.has(themeName) ? 'light' : 'dark';
  const isSchemeOrThemeChange = Boolean(prevTheme) && (prevScheme !== nextScheme || prevTheme !== themeName);
  if (isSchemeOrThemeChange) {
    root.dataset.themeSwitching = 'true';
  }
  const isFest = isFestivalTheme(themeName);
  const nonWintryFest = isFest && !isWintryFestival(themeName);
  root.dataset.theme = themeName;
  root.dataset.festival = String(isFest);
  root.dataset.festivalNonwintry = String(nonWintryFest);
  root.dataset.scheme = nextScheme;
  if (isSchemeOrThemeChange) {
    // 强制在当前微任务提交跨主题样式并延后两帧恢复交互动效，避免按钮文字和背景各自过渡产生半秒色差。
    void root.offsetWidth;
    requestAnimationFrame(() => {
      requestAnimationFrame(() => {
        delete root.dataset.themeSwitching;
      });
    });
  }
  syncHolidayChip(todayFest);
  syncFestivalChrome(themeName, (mode) => {
    spawnFestivalBurst();
    syncWinterState();
    const modeLabel = mode === 'steady' ? '常亮' : mode === 'quiet' ? '静谧微光' : '呼吸闪烁';
    announceA11y(`${translate(FESTIVAL_LABELS[themeName] || '节日灯效')} · ${modeLabel}`);
  });
  const color = getComputedStyle(root).getPropertyValue('--background').trim();
  for (const tag of themeColors) {
    tag.content = color;
  }
  for (const choice of choices) {
    const isDirect = choice.dataset.themeChoice === selectedTheme;
    const isAutoActive =
      selectedTheme === 'system' && autoHoliday && choice.dataset.themeChoice === themeName && todayFest === themeName;
    choice.setAttribute('aria-pressed', String(isDirect || isAutoActive));
  }
  if (/^#[0-9a-f]{6}$/iu.test(color)) {
    window.PodHoursAppearance?.postMessage?.(
      JSON.stringify({ background: color, scheme: root.dataset.scheme, theme: themeName })
    );
  }
  syncWinterState();
}

const winterRenderer = createWinterRenderer({
  canvas: winterCanvas,
  root,
  reducedMotion,
  activeThemeName,
  getWinterState: () => winterState,
  getMinimalEffects: () => minimalEffects,
  getSparkBursts: () => sparkBursts,
});

const winterCollapse = document.getElementById('winter-collapse');
const winterCollapseSummary = winterCollapse?.querySelector('summary');
const a11yAnnouncer = document.getElementById('a11y-announcer');

function announceA11y(text) {
  if (!a11yAnnouncer || !text) return;
  a11yAnnouncer.textContent = '';
  requestAnimationFrame(() => {
    a11yAnnouncer.textContent = text;
  });
}

function syncWinterAllLabel() {
  if (!winterAllButton) return;
  const allEnabled = winterState.snowfall && winterState.frost && winterState.snowcap;
  const action = translate(allEnabled ? '全部关闭' : '全部开启');
  winterAllButton.textContent = action;
  winterAllButton.setAttribute('aria-label', `${translate('冬季特效')} · ${action}`);
}

function syncWinterState() {
  const themeName = root.dataset.theme || activeThemeName();
  const fest = isFestivalTheme(themeName);
  const drawSnow = !minimalEffects && winterState.snowfall && (!fest || isWintryFestival(themeName));
  const drawFest = !minimalEffects && (fest || sparkBursts.length > 0);
  root.dataset.minimalEffects = String(minimalEffects);
  root.dataset.winterSnowfall = String(drawSnow);
  root.dataset.winterFrost = String(!minimalEffects && winterState.frost && (!fest || isWintryFestival(themeName)));
  root.dataset.winterSnowcap = String(!minimalEffects && winterState.snowcap && (!fest || isWintryFestival(themeName)));
  minimalToggleButton?.setAttribute('aria-pressed', String(minimalEffects));
  for (const [part, button] of Object.entries(winterButtons)) {
    button?.setAttribute('aria-pressed', String(!minimalEffects && winterState[part]));
    if (button) button.disabled = minimalEffects;
  }
  syncWinterAllLabel();
  if (!winterCanvas) return;
  const runCanvas = drawSnow || drawFest;
  winterCanvas.hidden = !runCanvas;
  winterRenderer.stop();
  if (runCanvas && !document.hidden) {
    winterRenderer.start();
  }
}

// 玻璃面板光标随动高光折射追踪（利用 rAF 节流降低重绘开销）
let activeGlassCard = null;
let glassX = 0;
let glassY = 0;
let glassRaf = 0;

window.addEventListener(
  'pointermove',
  (event) => {
    if (minimalEffects || reducedMotion.matches || event.pointerType === 'touch') return;
    if (winterState.snowfall) {
      winterRenderer.setPointerTilt((event.clientX / Math.max(1, window.innerWidth) - 0.5) * 1.4);
    }
    const panel = event.target instanceof Element ? event.target.closest('.glass-panel') : null;
    if (!panel) return;
    activeGlassCard = panel;
    glassX = event.clientX;
    glassY = event.clientY;
    if (!glassRaf) {
      glassRaf = requestAnimationFrame(() => {
        glassRaf = 0;
        if (!activeGlassCard) return;
        const rect = activeGlassCard.getBoundingClientRect();
        activeGlassCard.style.setProperty('--gx', `${Math.round(glassX - rect.left)}px`);
        activeGlassCard.style.setProperty('--gy', `${Math.round(glassY - rect.top)}px`);
      });
    }
  },
  { passive: true }
);

document.addEventListener('visibilitychange', () => {
  if (document.hidden) winterRenderer.stop();
  else applyTheme();
});

window.addEventListener('resize', () => {
  if (winterState.snowfall && reducedMotion.matches) winterRenderer.drawStatic();
});

function applyGlassOpacity(nextPct, persist = false) {
  glassOpacity = Math.max(0, Math.min(100, Math.round(Number(nextPct) || 0)));
  if (persist) writeStorage(glassOpacityKey, String(glassOpacity));

  const solidMix = glassOpacity < 55 ? `${(((55 - glassOpacity) / 55) * 82).toFixed(1)}%` : '0%';
  const keepMix = glassOpacity > 55 ? `${(100 - ((glassOpacity - 55) / 45) * 58).toFixed(1)}%` : '100%';
  const menuKeepMix = glassOpacity > 55 ? `${(100 - ((glassOpacity - 55) / 45) * 6).toFixed(1)}%` : '100%';
  const blurPx = `${Math.round(20 + (glassOpacity / 100) * 18)}px`;

  root.style.setProperty('--glass-solid-pct', solidMix);
  root.style.setProperty('--glass-keep-pct', keepMix);
  root.style.setProperty('--menu-keep-pct', menuKeepMix);
  root.style.setProperty('--glass-blur-px', blurPx);

  const pctText = `${glassOpacity}%`;
  if (glassRange) {
    glassRange.value = String(glassOpacity);
    glassRange.style.setProperty('--range-pct', pctText);
  }
  if (glassVal) glassVal.textContent = pctText;
  if (glassBadge) glassBadge.textContent = pctText;
  for (const btn of glassPresetButtons) {
    btn.setAttribute('aria-pressed', String(Number(btn.dataset.glassPct) === glassOpacity));
  }
}

applyGlassOpacity(glassOpacity, false);
applyTheme();
reducedMotion.addEventListener('change', syncWinterState);
window.addEventListener(localeEvent, () => {
  syncWinterAllLabel();
  applyTheme();
});

deviceScheme.addEventListener('change', () => {
  if (selectedTheme === 'system') applyTheme();
  if (winterState.snowfall && reducedMotion.matches) winterRenderer.drawStatic();
});

function filterThemes(rawQuery) {
  const q = (rawQuery ?? '').trim().toLowerCase();
  let visibleCount = 0;
  let holidayMatches = 0;
  for (const choice of choices) {
    const hay = `${choice.textContent} ${choice.dataset.searchTags ?? ''}`.toLowerCase();
    const matched = !q || hay.includes(q);
    choice.hidden = !matched;
    if (matched) {
      visibleCount += 1;
      if (holidayCollapse?.contains(choice)) holidayMatches += 1;
    }
  }
  if (holidayCollapse) {
    if (q && holidayMatches > 0) {
      if (!holidayCollapse.open) holidayCollapse.dataset.searchAutoOpen = '1';
      holidayCollapse.open = true;
    } else if (!q && holidayCollapse.dataset.searchAutoOpen === '1') {
      holidayCollapse.open = false;
      delete holidayCollapse.dataset.searchAutoOpen;
    }
    holidayCollapseSummary?.setAttribute('aria-expanded', String(holidayCollapse.open));
  }
  if (themeEmpty) themeEmpty.hidden = visibleCount > 0;
}

themeSearch?.addEventListener('input', () => filterThemes(themeSearch.value));
holidayCollapse?.addEventListener('toggle', () => {
  holidayCollapseSummary?.setAttribute('aria-expanded', String(holidayCollapse.open));
});
autoHolidayButton?.addEventListener('click', () => {
  autoHoliday = !autoHoliday;
  writeStorage(autoHolidayKey, String(autoHoliday));
  function applyGlassOpacity(nextPct, persist = false) {
    glassOpacity = Math.max(0, Math.min(100, Math.round(Number(nextPct) || 0)));
    if (persist) writeStorage(glassOpacityKey, String(glassOpacity));

    const solidMix = glassOpacity < 55 ? `${(((55 - glassOpacity) / 55) * 82).toFixed(1)}%` : '0%';
    const keepMix = glassOpacity > 55 ? `${(100 - ((glassOpacity - 55) / 45) * 58).toFixed(1)}%` : '100%';
    const menuKeepMix = glassOpacity > 55 ? `${(100 - ((glassOpacity - 55) / 45) * 26).toFixed(1)}%` : '100%';
    const blurPx = `${Math.round(18 + (glassOpacity / 100) * 18)}px`;

    root.style.setProperty('--glass-solid-pct', solidMix);
    root.style.setProperty('--glass-keep-pct', keepMix);
    root.style.setProperty('--menu-keep-pct', menuKeepMix);
    root.style.setProperty('--glass-blur-px', blurPx);

    const pctText = `${glassOpacity}%`;
    if (glassRange) {
      glassRange.value = String(glassOpacity);
      glassRange.style.setProperty('--range-pct', pctText);
    }
    if (glassVal) glassVal.textContent = pctText;
    if (glassBadge) glassBadge.textContent = pctText;
    for (const btn of glassPresetButtons) {
      btn.setAttribute('aria-pressed', String(Number(btn.dataset.glassPct) === glassOpacity));
    }
  }

  applyGlassOpacity(glassOpacity, false);
  applyTheme();
  announceA11y(`${translate('按节日日期自动切换')} · ${translate(autoHoliday ? '已开启' : '已关闭')}`);
});
winterCollapse?.addEventListener('toggle', () => {
  winterCollapseSummary?.setAttribute('aria-expanded', String(winterCollapse.open));
});
appearanceMenu.addEventListener('toggle', () => {
  themeSummary?.setAttribute('aria-expanded', String(appearanceMenu.open));
  if (appearanceMenu.open && themeSearch) {
    filterThemes(themeSearch.value);
    requestAnimationFrame(() => themeSearch.focus({ preventScroll: true }));
  } else if (!appearanceMenu.open && themeSearch && themeSearch.value) {
    themeSearch.value = '';
    filterThemes('');
  }
});

for (const choice of choices) {
  choice.addEventListener('click', () => {
    selectedTheme = choice.dataset.themeChoice;
    function applyGlassOpacity(nextPct, persist = false) {
      glassOpacity = Math.max(0, Math.min(100, Math.round(Number(nextPct) || 0)));
      if (persist) writeStorage(glassOpacityKey, String(glassOpacity));

      const solidMix = glassOpacity < 55 ? `${(((55 - glassOpacity) / 55) * 82).toFixed(1)}%` : '0%';
      const keepMix = glassOpacity > 55 ? `${(100 - ((glassOpacity - 55) / 45) * 58).toFixed(1)}%` : '100%';
      const menuKeepMix = glassOpacity > 55 ? `${(100 - ((glassOpacity - 55) / 45) * 26).toFixed(1)}%` : '100%';
      const blurPx = `${Math.round(18 + (glassOpacity / 100) * 18)}px`;

      root.style.setProperty('--glass-solid-pct', solidMix);
      root.style.setProperty('--glass-keep-pct', keepMix);
      root.style.setProperty('--menu-keep-pct', menuKeepMix);
      root.style.setProperty('--glass-blur-px', blurPx);

      const pctText = `${glassOpacity}%`;
      if (glassRange) {
        glassRange.value = String(glassOpacity);
        glassRange.style.setProperty('--range-pct', pctText);
      }
      if (glassVal) glassVal.textContent = pctText;
      if (glassBadge) glassBadge.textContent = pctText;
      for (const btn of glassPresetButtons) {
        btn.setAttribute('aria-pressed', String(Number(btn.dataset.glassPct) === glassOpacity));
      }
    }

    applyGlassOpacity(glassOpacity, false);
    applyTheme();
    writeStorage(themeKey, selectedTheme);
    if (winterState.snowfall && reducedMotion.matches) winterRenderer.drawStatic();
    announceA11y(`${translate('网页配色')} · ${choice.textContent.trim()}`);
    appearanceMenu.open = false;
    themeSummary.focus();
  });
}

for (const [part, button] of Object.entries(winterButtons)) {
  button?.addEventListener('click', () => {
    winterState[part] = !winterState[part];
    writeStorage(winterKeys[part], String(winterState[part]));
    syncWinterState();
    announceA11y(button.textContent.trim());
  });
}

winterAllButton?.addEventListener('click', (event) => {
  // 点击“全部开启/关闭”时仅切换开关状态，不顺带触发父级 summary 折叠或展开。
  event.preventDefault();
  event.stopPropagation();
  if (minimalEffects) {
    minimalEffects = false;
    writeStorage(minimalKey, 'false');
  }
  const enableAll = !(winterState.snowfall && winterState.frost && winterState.snowcap);
  for (const part of Object.keys(winterKeys)) {
    winterState[part] = enableAll;
    writeStorage(winterKeys[part], String(enableAll));
  }
  syncWinterState();
  announceA11y(`${translate('冬季特效')} · ${translate(enableAll ? '全部开启' : '全部关闭')}`);
});

minimalToggleButton?.addEventListener('click', () => {
  minimalEffects = !minimalEffects;
  writeStorage(minimalKey, String(minimalEffects));
  syncWinterState();
  announceA11y(minimalToggleButton.textContent.trim());
});

glassCollapse?.addEventListener('toggle', () => {
  glassCollapseSummary?.setAttribute('aria-expanded', String(glassCollapse.open));
});

glassRange?.addEventListener('input', () => {
  applyGlassOpacity(glassRange.value, true);
});

for (const btn of glassPresetButtons) {
  btn.addEventListener('click', () => {
    applyGlassOpacity(btn.dataset.glassPct, true);
    announceA11y(`${translate('液态玻璃通透度')} · ${glassOpacity}%`);
  });
}

glassResetButton?.addEventListener('click', () => {
  applyGlassOpacity(DEFAULT_GLASS_OPACITY, true);
  announceA11y(`${translate('液态玻璃通透度')} · ${DEFAULT_GLASS_OPACITY}%`);
});

appearanceMenu.addEventListener('keydown', (event) => {
  if (event.key === 'Escape' && appearanceMenu.open) {
    event.preventDefault();
    if (event.target === themeSearch && themeSearch.value) {
      themeSearch.value = '';
      filterThemes('');
      return;
    }
    appearanceMenu.open = false;
    themeSummary.focus();
  }
});

function closeMenuOutside(event) {
  if (appearanceMenu.open && !appearanceMenu.contains(event.target)) appearanceMenu.open = false;
}
document.addEventListener('pointerdown', closeMenuOutside);
document.addEventListener('focusin', closeMenuOutside);

installDisplayInsets({ announceA11y });

window.PodHoursGlass = {
  get: () => glassOpacity,
  set: (value) => applyGlassOpacity(value, true),
};
