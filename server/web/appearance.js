import { translate, localeEvent } from './locale.js';
import {
  detectHolidayTheme,
  drawFestivalCanvas,
  FESTIVAL_LABELS,
  getFestivalParticleStyle,
  isFestivalTheme,
  isWintryFestival,
  syncFestivalChrome,
} from './holidays.js';

const themeKey = 'podhours.web.theme';
const autoHolidayKey = 'podhours.web.autoHoliday';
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
const rememberedAutoHoliday = readStorage(autoHolidayKey);
let autoHoliday = rememberedAutoHoliday === null ? true : rememberedAutoHoliday === 'true';
const winterState = {
  snowfall: readWinterFlag(winterKeys.snowfall),
  frost: readWinterFlag(winterKeys.frost),
  snowcap: readWinterFlag(winterKeys.snowcap),
};
let minimalEffects = readStorage(minimalKey) === 'true';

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
      hue: i % 3 === 0 ? '255, 224, 130' : (i % 3 === 1 ? '255, 118, 128' : '255, 255, 255'),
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
  const todayFest = detectHolidayTheme(new Date());
  const themeName = activeThemeName();
  const isFest = isFestivalTheme(themeName);
  const nonWintryFest = isFest && !isWintryFestival(themeName);
  root.dataset.theme = themeName;
  root.dataset.festival = String(isFest);
  root.dataset.festivalNonwintry = String(nonWintryFest);
  root.dataset.scheme = lightThemes.has(themeName) ? 'light' : 'dark';
  syncHolidayChip(todayFest);
  syncFestivalChrome(themeName, (mode) => {
    spawnFestivalBurst();
    syncWinterState();
    const modeLabel = mode === 'steady' ? '常亮' : (mode === 'quiet' ? '静谧微光' : '呼吸闪烁');
    announceA11y(`${translate(FESTIVAL_LABELS[themeName] || '节日灯效')} · ${modeLabel}`);
  });
  const color = getComputedStyle(root).getPropertyValue('--background').trim();
  for (const tag of themeColors) {
    tag.content = color;
  }
  for (const choice of choices) {
    const isDirect = choice.dataset.themeChoice === selectedTheme;
    const isAutoActive = selectedTheme === 'system' && autoHoliday && choice.dataset.themeChoice === themeName && todayFest === themeName;
    choice.setAttribute('aria-pressed', String(isDirect || isAutoActive));
  }
  if (/^#[0-9a-f]{6}$/iu.test(color)) {
    window.PodHoursAppearance?.postMessage?.(JSON.stringify({ background: color, scheme: root.dataset.scheme, theme: themeName }));
  }
  syncWinterState();
}

// 苹果液态玻璃风格冬日雪景 Canvas 渲染器（多层真实分形积雪 + 景深飘雪）
let winterRaf = 0;
let lastFrame = 0;
let pointerTilt = 0;
let smoothedTilt = 0;

const groundCache = { key: '', layers: [], sparkles: [] };
const flakeCache = { key: '', sprites: [] };

function makeFlakeSprite(kind, isLight, isChristmas) {
  const size = kind === 'crystalA' || kind === 'crystalB' || kind === 'goldStar' ? 32 : 24;
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const g = c.getContext('2d');
  if (!g) return c;
  const cx = size / 2;
  const cy = size / 2;
  const core = isChristmas && kind === 'goldStar'
    ? '255, 232, 166'
    : (isLight ? '230, 244, 255' : '244, 250, 255');
  const rim = isChristmas && kind === 'goldStar'
    ? '247, 186, 86'
    : (isLight ? '98, 162, 224' : '174, 224, 255');

  if (kind === 'goldStar') {
    const glow = g.createRadialGradient(cx, cy, 0, cx, cy, cx);
    glow.addColorStop(0, `rgba(${core}, 0.85)`);
    glow.addColorStop(0.32, `rgba(${rim}, 0.36)`);
    glow.addColorStop(1, `rgba(${rim}, 0)`);
    g.fillStyle = glow;
    g.beginPath();
    g.arc(cx, cy, cx, 0, Math.PI * 2);
    g.fill();

    g.save();
    g.translate(cx, cy);
    g.fillStyle = `rgba(${core}, 0.96)`;
    g.beginPath();
    for (let i = 0; i < 8; i += 1) {
      const ang = (i * Math.PI) / 4;
      const rad = i % 2 === 0 ? 11.5 : 3.2;
      if (i === 0) g.moveTo(Math.cos(ang) * rad, Math.sin(ang) * rad);
      else g.lineTo(Math.cos(ang) * rad, Math.sin(ang) * rad);
    }
    g.closePath();
    g.fill();
    g.restore();
    return c;
  }

  if (kind === 'fluff') {
    // 蓬松微柔雪团：多层轻微错位羽化雪簇，告别死板正圆点
    const blobs = [
      [0, 0, 6.2, 0.85], [-2.4, -1.6, 4.2, 0.65], [2.6, 1.4, 4.5, 0.6],
      [-1.8, 2.3, 3.8, 0.55], [2.1, -2.1, 3.6, 0.52],
    ];
    for (const [dx, dy, r, a] of blobs) {
      const grad = g.createRadialGradient(cx + dx, cy + dy, 0, cx + dx, cy + dy, r);
      grad.addColorStop(0, `rgba(${core}, ${a})`);
      grad.addColorStop(0.55, `rgba(${rim}, ${a * 0.45})`);
      grad.addColorStop(1, `rgba(${rim}, 0)`);
      g.fillStyle = grad;
      g.beginPath();
      g.arc(cx + dx, cy + dy, r, 0, Math.PI * 2);
      g.fill();
    }
    return c;
  }

  // 晶体雪花先加一圈柔和底晕
  const halo = g.createRadialGradient(cx, cy, 0, cx, cy, cx);
  halo.addColorStop(0, `rgba(${core}, 0.42)`);
  halo.addColorStop(0.45, `rgba(${rim}, 0.16)`);
  halo.addColorStop(1, `rgba(${rim}, 0)`);
  g.fillStyle = halo;
  g.beginPath();
  g.arc(cx, cy, cx, 0, Math.PI * 2);
  g.fill();

  g.save();
  g.translate(cx, cy);
  g.strokeStyle = `rgba(${core}, 0.96)`;
  g.lineCap = 'round';

  const armLen = kind === 'crystalA' ? 12.2 : 10.5;
  for (let k = 0; k < 6; k += 1) {
    g.save();
    g.rotate((Math.PI / 3) * k);
    g.lineWidth = kind === 'crystalA' ? 1.25 : 1.05;
    g.beginPath();
    g.moveTo(0, 0);
    g.lineTo(0, -armLen);
    // 两侧对称冰晶分支
    const b1 = armLen * 0.44;
    const s1 = armLen * 0.34;
    g.moveTo(-s1 * 0.72, -b1 - s1 * 0.65);
    g.lineTo(0, -b1);
    g.lineTo(s1 * 0.72, -b1 - s1 * 0.65);
    if (kind === 'crystalA') {
      const b2 = armLen * 0.72;
      const s2 = armLen * 0.22;
      g.moveTo(-s2 * 0.75, -b2 - s2 * 0.6);
      g.lineTo(0, -b2);
      g.lineTo(s2 * 0.75, -b2 - s2 * 0.6);
    }
    g.stroke();
    g.restore();
  }
  g.restore();
  return c;
}

function getFlakeSprites(isLight, isChristmas) {
  const key = `${isLight ? 'light' : 'dark'}|${isChristmas ? 'xmas' : 'std'}`;
  if (flakeCache.key !== key) {
    flakeCache.key = key;
    flakeCache.sprites = [
      makeFlakeSprite('fluff', isLight, isChristmas),
      makeFlakeSprite('crystalA', isLight, isChristmas),
      makeFlakeSprite('crystalB', isLight, isChristmas),
      makeFlakeSprite(isChristmas ? 'goldStar' : 'fluff', isLight, isChristmas),
    ];
  }
  return flakeCache.sprites;
}

function groundNoise(seed) {
  const hash = (n) => {
    const x = Math.sin(n * 127.1 + seed * 311.7) * 43758.5453;
    return x - Math.floor(x);
  };
  return (x) => {
    const i = Math.floor(x);
    const f = x - i;
    const u = f * f * (3 - 2 * f);
    return hash(i) * (1 - u) + hash(i + 1) * u;
  };
}

function mixRgb(a, b, t) {
  const pa = a.split(',').map(Number);
  const pb = b.split(',').map(Number);
  return pa.map((value, idx) => Math.round(value + (pb[idx] - value) * t)).join(', ');
}

function buildGroundLayer(width, layerHeight, spec, isLight, isChristmas) {
  const margin = 48;
  const total = width + margin * 2;
  const canvas = document.createElement('canvas');
  canvas.width = Math.ceil(total * spec.dpr);
  canvas.height = Math.ceil(layerHeight * spec.dpr);
  const g = canvas.getContext('2d');
  if (!g) return { canvas, margin, ridgeY: () => layerHeight * 0.72 };

  g.scale(spec.dpr, spec.dpr);
  const noise = groundNoise(spec.seed);
  const ridgeY = (x) => {
    let value = 0;
    let amp = 1;
    let freq = 0.65;
    let norm = 0;
    for (let o = 0; o < 3; o += 1) {
      value += (noise(x * freq / 160 + o * 11.7) - 0.5) * amp;
      norm += amp;
      amp *= 0.45;
      freq *= 1.9;
    }
    // 彻底去掉贯通波浪：改为左底角与右底角各一处非对称贴地微坡，中段平滑贴合屏幕底沿
    const nx = Math.max(0, Math.min(1, x / total));
    const leftMound = 24 * Math.exp(-Math.pow((nx - 0.08) / 0.14, 2));
    const rightMound = 15 * Math.exp(-Math.pow((nx - 0.89) / 0.11, 2));
    const tinyRoll = (value / norm) * 4.5;
    return Math.min(layerHeight - 4, layerHeight * 0.82 - leftMound - rightMound - tinyRoll);
  };

  const points = [];
  for (let x = 0; x <= total; x += 4) points.push([x, ridgeY(x)]);

  const ridgePath = new Path2D();
  ridgePath.moveTo(points[0][0], points[0][1]);
  for (let i = 1; i < points.length - 1; i += 1) {
    const mx = (points[i][0] + points[i + 1][0]) / 2;
    const my = (points[i][1] + points[i + 1][1]) / 2;
    ridgePath.quadraticCurveTo(points[i][0], points[i][1], mx, my);
  }
  ridgePath.lineTo(points[points.length - 1][0], points[points.length - 1][1]);

  const fill = new Path2D(ridgePath);
  fill.lineTo(total, layerHeight);
  fill.lineTo(0, layerHeight);
  fill.closePath();

  // 单层纯雪贴地柔雾（无多余分层、无水面轮廓线、绝对不像海浪）
  g.save();
  const body = g.createLinearGradient(0, layerHeight * 0.25, 0, layerHeight);
  if (isLight) {
    body.addColorStop(0, 'rgba(255, 255, 255, 0.88)');
    body.addColorStop(0.55, 'rgba(224, 238, 252, 0.52)');
    body.addColorStop(1, 'rgba(208, 228, 248, 0.18)');
  } else if (isChristmas) {
    body.addColorStop(0, 'rgba(255, 249, 238, 0.30)');
    body.addColorStop(0.55, 'rgba(222, 232, 218, 0.12)');
    body.addColorStop(1, 'rgba(180, 206, 192, 0.02)');
  } else {
    body.addColorStop(0, 'rgba(242, 249, 255, 0.32)');
    body.addColorStop(0.55, 'rgba(198, 222, 246, 0.12)');
    body.addColorStop(1, 'rgba(164, 200, 236, 0.02)');
  }
  g.filter = 'blur(2.4px)';
  g.fillStyle = body;
  g.fill(fill);
  g.restore();

  return { canvas, margin, ridgeY };
}

function drawSnowGround(ctx, width, height, isLight, isChristmas, phase) {
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const groundHeight = Math.round(Math.max(40, Math.min(height * 0.068, 62)));
  const key = `${Math.round(width)}x${groundHeight}|${isLight}|${isChristmas}|${dpr}`;
  if (groundCache.key !== key) {
    groundCache.key = key;
    const spec = { seed: 11, dpr };
    const layer = { spec, ...buildGroundLayer(width, groundHeight, spec, isLight, isChristmas) };
    groundCache.layers = [layer];
    groundCache.sparkles = Array.from({ length: 14 }, (_, idx) => {
      const x = (((idx * 137 + 41) % 211) / 211) * width;
      return {
        x,
        y: Math.min(groundHeight - 4, layer.ridgeY(x + layer.margin) + 3 + (idx % 3) * 3.5),
        radius: 1.5 + (idx % 3) * 0.9,
        seed: idx * 2.1,
        hue: isChristmas && idx % 3 === 0 ? '247, 201, 110' : '255, 255, 255',
      };
    });
  }

  const top = height - groundHeight;
  const layer = groundCache.layers[0];
  const shift = smoothedTilt * 10;
  ctx.drawImage(layer.canvas, -layer.margin + shift, top, layer.canvas.width / layer.spec.dpr, groundHeight);

  // 贴近地表的零星微光雪晶
  for (const sparkle of groundCache.sparkles) {
    const twinkle = Math.max(0, Math.sin(phase * 1.4 + sparkle.seed));
    if (twinkle < 0.35) continue;
    const alpha = Math.min(0.62, (twinkle - 0.35) * 0.9);
    const x = sparkle.x + shift;
    const y = top + sparkle.y;
    const rad = sparkle.radius * (0.9 + twinkle * 0.5);
    const glow = ctx.createRadialGradient(x, y, 0, x, y, rad * 2.2);
    glow.addColorStop(0, `rgba(${sparkle.hue}, ${alpha})`);
    glow.addColorStop(1, `rgba(${sparkle.hue}, 0)`);
    ctx.fillStyle = glow;
    ctx.beginPath();
    ctx.arc(x, y, rad * 2.2, 0, Math.PI * 2);
    ctx.fill();
  }
}

function stopWinterLoop() {
  lastFrame = 0;
  if (winterRaf) {
    cancelAnimationFrame(winterRaf);
    winterRaf = 0;
  }
}

function drawWinterFrame(timestamp) {
  if (minimalEffects || !winterCanvas || document.hidden) return;
  const themeName = root.dataset.theme || activeThemeName();
  const fest = isFestivalTheme(themeName);
  const drawSnow = winterState.snowfall && (!fest || isWintryFestival(themeName));
  const drawFest = fest || sparkBursts.length > 0;
  if (!drawSnow && !drawFest) return;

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
  const isChristmas = themeName === 'christmas';
  const festStyle = getFestivalParticleStyle(themeName);
  const phase = reducedMotion.matches ? 0 : timestamp * 0.001;
  smoothedTilt = smoothedTilt * 0.92 + pointerTilt * 0.08;

  if (drawSnow) {
    const tintRgb = isLight ? '68, 136, 198' : (festStyle?.topMist || '178, 228, 255');
    const topMist = ctx.createLinearGradient(0, 0, 0, height * 0.42);
    topMist.addColorStop(0, `rgba(${tintRgb}, ${isLight ? 0.09 : (isChristmas ? 0.09 : 0.11)})`);
    topMist.addColorStop(1, `rgba(${tintRgb}, 0)`);
    ctx.fillStyle = topMist;
    ctx.fillRect(0, 0, width, height * 0.42);

    if (festStyle?.bokeh) {
      for (let b = 0; b < festStyle.bokeh.length; b += 1) {
        const [bx, by, br, rgb, baseAlpha] = festStyle.bokeh[b];
        const pulse = 0.72 + 0.28 * Math.sin(phase * 0.85 + b * 1.4);
        const px = width * bx + smoothedTilt * 16 * (b % 2 === 0 ? 1 : -1);
        const py = height * by;
        const g = ctx.createRadialGradient(px, py, 0, px, py, br);
        g.addColorStop(0, `rgba(${rgb}, ${baseAlpha * pulse})`);
        g.addColorStop(0.55, `rgba(${rgb}, ${baseAlpha * 0.36 * pulse})`);
        g.addColorStop(1, `rgba(${rgb}, 0)`);
        ctx.fillStyle = g;
        ctx.beginPath();
        ctx.arc(px, py, br, 0, Math.PI * 2);
        ctx.fill();
      }
    }

    // 三层景深真实飘雪（远景柔焦绒雪片、中景晶莹冰晶、近景旋转雪花/节日金星）
    const isStarryWinter = isChristmas || themeName === 'newyear' || themeName === 'orthodox';
    const sprites = getFlakeSprites(isLight, isStarryWinter);
    const count = Math.min(118, Math.max(58, Math.round(width / 13)));
    for (let i = 0; i < count; i += 1) {
      const layer = i % 3;
      const depth = layer === 0 ? 0.45 : (layer === 1 ? 0.88 : 1.38);
      const seed = i * 1.37;
      const baseX = width * (((i * 139 + 29) % 499) / 499);
      const sway = 11 * depth * Math.sin(phase * (0.42 + (i % 4) * 0.12) + seed);
      const wind = smoothedTilt * 52 * depth;
      const x = ((baseX + sway + wind) % (width + 44) + (width + 44)) % (width + 44) - 22;
      const speed = (12 + ((i * 7) % 12)) * depth;
      const y = (i * 173 + phase * speed) % (height + 44) - 22;
      const twinkle = 0.72 + 0.28 * Math.sin(phase * 1.3 + seed * 2.1);
      const alpha = (layer === 0 ? 0.46 : (layer === 1 ? 0.74 : 0.86)) * twinkle;

      const isGold = isStarryWinter && i % 4 === 0;
      const isCrystal = !isGold && (layer === 2 || (layer === 1 && i % 2 === 1));
      const sprite = isGold ? sprites[3] : (isCrystal ? sprites[1 + (i % 2)] : sprites[0]);
      const drawSize = isGold
        ? 9 + (i % 3) * 3.0
        : (layer === 0 ? 7 + (i % 3) * 1.5 : (isCrystal ? 11 + (i % 4) * 3.5 : 10 + (i % 3) * 2.5));
      const spin = isCrystal || isGold
        ? (seed * 1.7 + phase * (0.35 + (i % 5) * 0.14) * (i % 2 === 0 ? 1 : -1))
        : seed;

      ctx.save();
      ctx.globalAlpha = Math.min(1, alpha);
      ctx.translate(x, y);
      ctx.rotate(spin);
      ctx.drawImage(sprite, -drawSize * 0.5, -drawSize * 0.5, drawSize, drawSize);
      ctx.restore();
    }

    drawSnowGround(ctx, width, height, isLight, isChristmas, phase);
  }

  if (drawFest) {
    drawFestivalCanvas(ctx, width, height, phase, smoothedTilt, themeName, sparkBursts);
  }

  ctx.restore();

  if (!reducedMotion.matches && !document.hidden && (drawSnow || fest || sparkBursts.length > 0)) {
    winterRaf = requestAnimationFrame(drawWinterFrame);
  }
}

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
  stopWinterLoop();
  if (runCanvas && !document.hidden) {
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
  else applyTheme();
});

window.addEventListener('resize', () => {
  if (winterState.snowfall && reducedMotion.matches) drawWinterFrame(0);
});

applyTheme();
reducedMotion.addEventListener('change', syncWinterState);
window.addEventListener(localeEvent, () => {
  syncWinterAllLabel();
  applyTheme();
});

deviceScheme.addEventListener('change', () => {
  if (selectedTheme === 'system') applyTheme();
  if (winterState.snowfall && reducedMotion.matches) drawWinterFrame(0);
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
    applyTheme();
    writeStorage(themeKey, selectedTheme);
    if (winterState.snowfall && reducedMotion.matches) drawWinterFrame(0);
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
