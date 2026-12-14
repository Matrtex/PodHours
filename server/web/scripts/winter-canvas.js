// 冬季飘雪粒子 Canvas 渲染器（支持帧率节流与减弱动态模式）。

import { drawFestivalCanvas, getFestivalParticleStyle, isFestivalTheme, isWintryFestival } from './holidays.js';

// 苹果液态玻璃风格冬日雪景 Canvas 渲染器（多层真实分形积雪 + 景深飘雪）
export function createWinterRenderer({
  canvas,
  root,
  reducedMotion,
  activeThemeName,
  getWinterState,
  getMinimalEffects,
  getSparkBursts,
}) {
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
    const core = isChristmas && kind === 'goldStar' ? '255, 232, 166' : isLight ? '230, 244, 255' : '244, 250, 255';
    const rim = isChristmas && kind === 'goldStar' ? '247, 186, 86' : isLight ? '98, 162, 224' : '174, 224, 255';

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
      const blobs = [
        [0, 0, 6.2, 0.85],
        [-2.4, -1.6, 4.2, 0.65],
        [2.6, 1.4, 4.5, 0.6],
        [-1.8, 2.3, 3.8, 0.55],
        [2.1, -2.1, 3.6, 0.52],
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

  function buildGroundLayer(width, layerHeight, spec, isLight, isChristmas) {
    const margin = 48;
    const total = width + margin * 2;
    const offscreen = document.createElement('canvas');
    offscreen.width = Math.ceil(total * spec.dpr);
    offscreen.height = Math.ceil(layerHeight * spec.dpr);
    const g = offscreen.getContext('2d');
    if (!g) return { canvas: offscreen, margin, ridgeY: () => layerHeight * 0.72 };

    g.scale(spec.dpr, spec.dpr);
    const noise = groundNoise(spec.seed);
    const ridgeY = (x) => {
      let value = 0;
      let amp = 1;
      let freq = 0.65;
      let norm = 0;
      for (let o = 0; o < 3; o += 1) {
        value += (noise((x * freq) / 160 + o * 11.7) - 0.5) * amp;
        norm += amp;
        amp *= 0.45;
        freq *= 1.9;
      }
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

    return { canvas: offscreen, margin, ridgeY };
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

  function stop() {
    lastFrame = 0;
    if (winterRaf) {
      cancelAnimationFrame(winterRaf);
      winterRaf = 0;
    }
  }

  function drawWinterFrame(timestamp) {
    if (getMinimalEffects() || !canvas || document.hidden) return;
    const themeName = root.dataset.theme || activeThemeName();
    const fest = isFestivalTheme(themeName);
    const winterState = getWinterState();
    const sparkBursts = getSparkBursts();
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
    const dpr = Math.min(window.devicePixelRatio || 1, 2, Math.sqrt(3_000_000 / Math.max(1, width * height)));
    if (canvas.width !== Math.round(width * dpr) || canvas.height !== Math.round(height * dpr)) {
      canvas.width = Math.round(width * dpr);
      canvas.height = Math.round(height * dpr);
    }
    const ctx = canvas.getContext('2d');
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
      const tintRgb = isLight ? '68, 136, 198' : festStyle?.topMist || '178, 228, 255';
      const topMist = ctx.createLinearGradient(0, 0, 0, height * 0.42);
      topMist.addColorStop(0, `rgba(${tintRgb}, ${isLight ? 0.09 : isChristmas ? 0.09 : 0.11})`);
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

      const isStarryWinter = isChristmas || themeName === 'newyear' || themeName === 'orthodox';
      const sprites = getFlakeSprites(isLight, isStarryWinter);
      const count = Math.min(118, Math.max(58, Math.round(width / 13)));
      for (let i = 0; i < count; i += 1) {
        const layer = i % 3;
        const depth = layer === 0 ? 0.45 : layer === 1 ? 0.88 : 1.38;
        const seed = i * 1.37;
        const baseX = width * (((i * 139 + 29) % 499) / 499);
        const sway = 11 * depth * Math.sin(phase * (0.42 + (i % 4) * 0.12) + seed);
        const wind = smoothedTilt * 52 * depth;
        const x = ((((baseX + sway + wind) % (width + 44)) + (width + 44)) % (width + 44)) - 22;
        const speed = (12 + ((i * 7) % 12)) * depth;
        const y = ((i * 173 + phase * speed) % (height + 44)) - 22;
        const twinkle = 0.72 + 0.28 * Math.sin(phase * 1.3 + seed * 2.1);
        const alpha = (layer === 0 ? 0.46 : layer === 1 ? 0.74 : 0.86) * twinkle;

        const isGold = isStarryWinter && i % 4 === 0;
        const isCrystal = !isGold && (layer === 2 || (layer === 1 && i % 2 === 1));
        const sprite = isGold ? sprites[3] : isCrystal ? sprites[1 + (i % 2)] : sprites[0];
        const drawSize = isGold
          ? 9 + (i % 3) * 3.0
          : layer === 0
            ? 7 + (i % 3) * 1.5
            : isCrystal
              ? 11 + (i % 4) * 3.5
              : 10 + (i % 3) * 2.5;
        const spin = isCrystal || isGold ? seed * 1.7 + phase * (0.35 + (i % 5) * 0.14) * (i % 2 === 0 ? 1 : -1) : seed;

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

  return {
    start() {
      stop();
      if (!document.hidden) winterRaf = requestAnimationFrame(drawWinterFrame);
    },
    stop,
    drawStatic() {
      drawWinterFrame(0);
    },
    setPointerTilt(value) {
      pointerTilt = value;
    },
  };
}
