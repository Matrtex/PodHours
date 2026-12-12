import { translate, localeEvent } from './locale.js';

const themeKey = 'podhours.web.theme';
const minimalKey = 'podhours.web.minimalEffects';
const legacyWinterKey = 'podhours.web.winter';
const winterKeys = {
  snowfall: 'podhours.web.winter.snowfall',
  frost: 'podhours.web.winter.frost',
  snowcap: 'podhours.web.winter.snowcap',
};
const lightThemes = new Set(['white', 'frost', 'sakura', 'lavender', 'mint']);
const appearanceMenu = document.getElementById('appearance-menu');
const choices = [...appearanceMenu.querySelectorAll('button[data-theme-choice]')];
const themeSearch = document.getElementById('theme-search');
const themeEmpty = document.getElementById('theme-empty');
const winterButtons = {
  snowfall: document.getElementById('winter-snowfall-toggle'),
  frost: document.getElementById('winter-frost-toggle'),
  snowcap: document.getElementById('winter-snowcap-toggle'),
};
const winterAllButton = document.getElementById('winter-all-toggle');
const minimalToggleButton = document.getElementById('minimal-effects-toggle');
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
  const legacy = readStorage(legacyWinterKey);
  if (legacy === 'true' || legacy === 'false') return legacy === 'true';
  // 默认开启冬季三件套特效，用户可随时在调色盘面板关闭并记住选择。
  return true;
}

const rememberedTheme = readStorage(themeKey);
let selectedTheme = choices.some((choice) => choice.dataset.themeChoice === rememberedTheme)
  ? rememberedTheme
  : 'system';
const winterState = {
  snowfall: readWinterFlag(winterKeys.snowfall),
  frost: readWinterFlag(winterKeys.frost),
  snowcap: readWinterFlag(winterKeys.snowcap),
};
let minimalEffects = readStorage(minimalKey) === 'true';

function activeThemeName() {
  return selectedTheme === 'system'
    ? (deviceScheme.matches ? 'graphite' : 'white')
    : selectedTheme;
}

function applyTheme() {
  const themeName = activeThemeName();
  root.dataset.theme = themeName;
  root.dataset.scheme = lightThemes.has(themeName) ? 'light' : 'dark';
  const color = getComputedStyle(root).getPropertyValue('--background').trim();
  for (const tag of themeColors) {
    tag.content = color;
  }
  for (const choice of choices) {
    choice.setAttribute('aria-pressed', String(choice.dataset.themeChoice === selectedTheme));
  }
}

// 苹果液态玻璃风格冬日雪景 Canvas 渲染器
let winterRaf = 0;
let lastFrame = 0;
let pointerTilt = 0;
let smoothedTilt = 0;

function stopWinterLoop() {
  lastFrame = 0;
  if (winterRaf) {
    cancelAnimationFrame(winterRaf);
    winterRaf = 0;
  }
}

function drawWinterFrame(timestamp) {
  if (!winterState.snowfall || minimalEffects || !winterCanvas || document.hidden) return;
  if (!reducedMotion.matches && lastFrame && timestamp - lastFrame < 1000 / 30 - 1) {
    winterRaf = requestAnimationFrame(drawWinterFrame);
    return;
  }
  lastFrame = timestamp;
  const width = window.innerWidth;
  const height = window.innerHeight;
  // 大屏限制画布像素总量，避免每帧重绘整张高分屏。
  const dpr = Math.min(window.devicePixelRatio || 1, 2, Math.sqrt(3_000_000 / Math.max(1, width * height)));
  if (winterCanvas.width !== Math.round(width * dpr) || winterCanvas.height !== Math.round(height * dpr)) {
    winterCanvas.width = Math.round(width * dpr);
    winterCanvas.height = Math.round(height * dpr);
  }
  const ctx = winterCanvas.getContext('2d');
  if (!ctx) return;

  ctx.save();
  ctx.scale(dpr, dpr);
  ctx.clearRect(0, 0, width, height);

  const isLight = root.dataset.scheme === 'light';
  const phase = reducedMotion.matches ? 0 : timestamp * 0.001;
  smoothedTilt = smoothedTilt * 0.92 + pointerTilt * 0.08;

  const coreRgb = isLight ? '250, 253, 255' : '255, 255, 255';
  const tintRgb = isLight ? '68, 136, 198' : '178, 228, 255';

  // 顶部极地冷霜晕彩
  const topMist = ctx.createLinearGradient(0, 0, 0, height * 0.45);
  topMist.addColorStop(0, `rgba(${tintRgb}, ${isLight ? 0.10 : 0.12})`);
  topMist.addColorStop(1, `rgba(${tintRgb}, 0)`);
  ctx.fillStyle = topMist;
  ctx.fillRect(0, 0, width, height * 0.45);

  // 三层景深雪晶粒子（远景细雪、中景柔雪、近景 Bokeh 光斑）
  const count = Math.min(125, Math.max(64, Math.round(width / 12)));
  for (let i = 0; i < count; i += 1) {
    const layer = i % 3;
    const depth = layer === 0 ? 0.45 : (layer === 1 ? 0.85 : 1.35);
    const seed = i * 1.37;
    const baseX = width * (((i * 139 + 29) % 499) / 499);
    const sway = 9 * depth * Math.sin(phase * (0.45 + (i % 4) * 0.12) + seed);
    const wind = smoothedTilt * 48 * depth;
    const x = ((baseX + sway + wind) % (width + 32) + (width + 32)) % (width + 32) - 16;
    const speed = (12 + ((i * 7) % 12)) * depth;
    const y = (i * 173 + phase * speed) % (height + 36) - 18;
    const radius = layer === 0 ? 1.7 : (layer === 1 ? 3.2 : 6.4);
    const twinkle = 0.74 + 0.26 * Math.sin(phase * 1.4 + seed * 2.1);
    const alpha = (layer === 0 ? 0.34 : (layer === 1 ? 0.48 : 0.28)) * twinkle;

    if (layer === 2) {
      const bokeh = ctx.createRadialGradient(x, y, 0, x, y, radius);
      bokeh.addColorStop(0, `rgba(${coreRgb}, ${Math.min(1, alpha * 1.2)})`);
      bokeh.addColorStop(0.55, `rgba(${tintRgb}, ${alpha * 0.54})`);
      bokeh.addColorStop(1, `rgba(${tintRgb}, 0)`);
      ctx.fillStyle = bokeh;
      ctx.beginPath();
      ctx.arc(x, y, radius, 0, Math.PI * 2);
      ctx.fill();

      // 偶发柔光十字星芒，增加冬日晶莹闪烁质感
      if (i % 6 === 2 && twinkle > 0.88) {
        ctx.strokeStyle = `rgba(${coreRgb}, ${alpha * 0.72})`;
        ctx.lineWidth = 0.75;
        const arm = radius * 1.15;
        ctx.beginPath();
        ctx.moveTo(x - arm, y);
        ctx.lineTo(x + arm, y);
        ctx.moveTo(x, y - arm);
        ctx.lineTo(x, y + arm);
        ctx.stroke();
      }
    } else {
      ctx.fillStyle = `rgba(${i % 2 === 0 ? coreRgb : tintRgb}, ${alpha})`;
      ctx.beginPath();
      ctx.arc(x, y, radius, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  // 底部柔和液态霜丘曲线与高光冰线
  const horizonY = height - 42;
  ctx.beginPath();
  ctx.moveTo(0, height);
  ctx.lineTo(0, horizonY + 12);
  ctx.bezierCurveTo(
    width * 0.34 + smoothedTilt * 26, horizonY - 14,
    width * 0.68 + smoothedTilt * 26, horizonY + 24,
    width, horizonY + 4,
  );
  ctx.lineTo(width, height);
  ctx.closePath();

  const hillGrad = ctx.createLinearGradient(0, horizonY - 16, 0, height);
  hillGrad.addColorStop(0, `rgba(${coreRgb}, ${isLight ? 0.34 : 0.08})`);
  hillGrad.addColorStop(1, `rgba(${tintRgb}, ${isLight ? 0.12 : 0.02})`);
  ctx.fillStyle = hillGrad;
  ctx.fill();

  ctx.beginPath();
  ctx.moveTo(0, horizonY + 12);
  ctx.bezierCurveTo(
    width * 0.34 + smoothedTilt * 26, horizonY - 14,
    width * 0.68 + smoothedTilt * 26, horizonY + 24,
    width, horizonY + 4,
  );
  const ridgeGrad = ctx.createLinearGradient(0, 0, width, 0);
  ridgeGrad.addColorStop(0, `rgba(${coreRgb}, 0)`);
  ridgeGrad.addColorStop(0.5, `rgba(${coreRgb}, ${isLight ? 0.72 : 0.28})`);
  ridgeGrad.addColorStop(1, `rgba(${coreRgb}, 0)`);
  ctx.strokeStyle = ridgeGrad;
  ctx.lineWidth = 1;
  ctx.stroke();

  // 折射珠光冰晶球
  const orbs = [
    [0.16, 6.5, 4],
    [0.38, 8.5, -2],
    [0.64, 5.5, 5],
    [0.84, 7.5, 0],
  ];
  orbs.forEach(([base, radius, lift], idx) => {
    const floatY = Math.sin(phase * 1.1 + idx * 1.7) * 2.5;
    const cx = width * base + smoothedTilt * (16 + idx * 6);
    const cy = horizonY + 10 + lift + floatY;
    const orbGrad = ctx.createRadialGradient(
      cx - radius * 0.3, cy - radius * 0.3, 1,
      cx, cy, radius,
    );
    orbGrad.addColorStop(0, `rgba(${coreRgb}, ${isLight ? 0.75 : 0.42})`);
    orbGrad.addColorStop(0.7, `rgba(${tintRgb}, ${isLight ? 0.26 : 0.16})`);
    orbGrad.addColorStop(1, `rgba(${tintRgb}, 0.04)`);
    ctx.fillStyle = orbGrad;
    ctx.beginPath();
    ctx.arc(cx, cy, radius, 0, Math.PI * 2);
    ctx.fill();

    ctx.strokeStyle = `rgba(${coreRgb}, ${isLight ? 0.85 : 0.48})`;
    ctx.lineWidth = 0.85;
    ctx.stroke();
  });

  ctx.restore();

  if (!reducedMotion.matches && !document.hidden) {
    winterRaf = requestAnimationFrame(drawWinterFrame);
  }
}

function syncWinterAllLabel() {
  if (!winterAllButton) return;
  const allEnabled = winterState.snowfall && winterState.frost && winterState.snowcap;
  winterAllButton.textContent = translate(allEnabled ? '全部关闭' : '全部开启');
}

function syncWinterState() {
  root.dataset.minimalEffects = String(minimalEffects);
  root.dataset.winterSnowfall = String(!minimalEffects && winterState.snowfall);
  root.dataset.winterFrost = String(!minimalEffects && winterState.frost);
  root.dataset.winterSnowcap = String(!minimalEffects && winterState.snowcap);
  minimalToggleButton?.setAttribute('aria-pressed', String(minimalEffects));
  for (const [part, button] of Object.entries(winterButtons)) {
    button?.setAttribute('aria-pressed', String(!minimalEffects && winterState[part]));
    if (button) button.disabled = minimalEffects;
  }
  syncWinterAllLabel();
  if (!winterCanvas) return;
  const runSnow = !minimalEffects && winterState.snowfall;
  winterCanvas.hidden = !runSnow;
  stopWinterLoop();
  if (runSnow && !document.hidden) {
    winterRaf = requestAnimationFrame(drawWinterFrame);
  }
}

// 玻璃面板光标随动高光折射追踪（利用 rAF 节流降低重绘开销）
let activeGlassCard = null;
let glassX = 0;
let glassY = 0;
let glassRaf = 0;

window.addEventListener('pointermove', (event) => {
  if (minimalEffects || reducedMotion.matches || event.pointerType === 'touch') return;
  if (winterState.snowfall) {
    pointerTilt = ((event.clientX / Math.max(1, window.innerWidth)) - 0.5) * 1.4;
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
}, { passive: true });

document.addEventListener('visibilitychange', () => {
  if (document.hidden) stopWinterLoop();
  else syncWinterState();
});

window.addEventListener('resize', () => {
  if (winterState.snowfall && reducedMotion.matches) drawWinterFrame(0);
});

applyTheme();
syncWinterState();
reducedMotion.addEventListener('change', syncWinterState);
window.addEventListener(localeEvent, syncWinterAllLabel);

deviceScheme.addEventListener('change', () => {
  if (selectedTheme === 'system') applyTheme();
  if (winterState.snowfall && reducedMotion.matches) drawWinterFrame(0);
});

function filterThemes(rawQuery) {
  const q = (rawQuery ?? '').trim().toLowerCase();
  let visibleCount = 0;
  for (const choice of choices) {
    const hay = `${choice.textContent} ${choice.dataset.searchTags ?? ''}`.toLowerCase();
    const matched = !q || hay.includes(q);
    choice.hidden = !matched;
    if (matched) visibleCount += 1;
  }
  if (themeEmpty) themeEmpty.hidden = visibleCount > 0;
}

themeSearch?.addEventListener('input', () => filterThemes(themeSearch.value));
appearanceMenu.addEventListener('toggle', () => {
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
    applyTheme();
    writeStorage(themeKey, selectedTheme);
    if (winterState.snowfall && reducedMotion.matches) drawWinterFrame(0);
    appearanceMenu.open = false;
    themeSummary.focus();
  });
}

for (const [part, button] of Object.entries(winterButtons)) {
  button?.addEventListener('click', () => {
    winterState[part] = !winterState[part];
    writeStorage(winterKeys[part], String(winterState[part]));
    syncWinterState();
  });
}

winterAllButton?.addEventListener('click', () => {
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
});

minimalToggleButton?.addEventListener('click', () => {
  minimalEffects = !minimalEffects;
  writeStorage(minimalKey, String(minimalEffects));
  syncWinterState();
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
