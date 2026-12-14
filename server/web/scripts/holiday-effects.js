/* 各节日专属 Canvas 物理动画与 SVG 交互装饰渲染 */
import { CHRISTMAS_TREE_SVG } from './christmas-tree-asset.js';

function drawSkyLanterns(ctx, width, height, phase, tilt, theme) {
  const isSpring = theme === 'spring';
  const count = isSpring ? 14 : 20;
  for (let i = 0; i < count; i += 1) {
    const depth = 0.55 + (i % 3) * 0.35;
    const baseX = width * (((i * 173 + 37) % 503) / 503);
    const sway = Math.sin(phase * 0.75 + i * 1.3) * 14 * depth + tilt * 36 * depth;
    const x = ((((baseX + sway) % (width + 60)) + (width + 60)) % (width + 60)) - 30;
    const speed = (14 + (i % 5) * 3.5) * depth;
    const y = height + 36 - ((i * 157 + phase * speed) % (height + 90));
    const s = (isSpring ? 10 : 12) * depth;
    const pulse = 0.78 + 0.22 * Math.sin(phase * 1.9 + i * 1.7);

    const aura = ctx.createRadialGradient(x, y, 0, x, y, s * 2.4);
    aura.addColorStop(0, isSpring ? `rgba(255, 198, 90, ${0.34 * pulse})` : `rgba(255, 168, 76, ${0.42 * pulse})`);
    aura.addColorStop(1, 'rgba(255, 120, 40, 0)');
    ctx.fillStyle = aura;
    ctx.beginPath();
    ctx.arc(x, y, s * 2.4, 0, Math.PI * 2);
    ctx.fill();

    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(Math.sin(phase * 0.8 + i) * 0.08);
    ctx.fillStyle = isSpring ? `rgba(218, 42, 48, ${0.78 * pulse})` : `rgba(242, 118, 52, ${0.8 * pulse})`;
    ctx.beginPath();
    ctx.moveTo(-s * 0.65, -s * 0.9);
    ctx.quadraticCurveTo(0, -s * 1.15, s * 0.65, -s * 0.9);
    ctx.lineTo(s * 0.44, s * 0.55);
    ctx.lineTo(-s * 0.44, s * 0.55);
    ctx.closePath();
    ctx.fill();
    ctx.fillStyle = `rgba(255, 240, 178, ${0.95 * pulse})`;
    ctx.beginPath();
    ctx.arc(0, s * 0.42, s * 0.22, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }
  if (isSpring) {
    for (let j = 0; j < 26; j += 1) {
      const gx = ((((width * ((j * 97 + 19) % 311)) / 311 + Math.sin(phase + j) * 18) % width) + width) % width;
      const gy = (j * 131 + phase * 24) % height;
      const alpha = 0.35 + 0.35 * Math.sin(phase * 2.4 + j);
      ctx.fillStyle = `rgba(255, 214, 102, ${alpha})`;
      ctx.beginPath();
      ctx.arc(gx, gy, 1.8 + (j % 3) * 0.7, 0, Math.PI * 2);
      ctx.fill();
    }
  }
}

function drawFireworksAndChampagne(ctx, width, height, phase) {
  const bursts = [
    { cx: 0.2, cy: 0.24, period: 3.6, offset: 0.2, hue: '251, 211, 106' },
    { cx: 0.8, cy: 0.2, period: 4.1, offset: 1.5, hue: '126, 148, 255' },
    { cx: 0.52, cy: 0.16, period: 3.9, offset: 2.7, hue: '244, 114, 182' },
    { cx: 0.34, cy: 0.32, period: 4.4, offset: 0.9, hue: '255, 224, 166' },
  ];
  for (const b of bursts) {
    const t = ((phase + b.offset) % b.period) / b.period;
    const ox = width * b.cx;
    const oy = height * b.cy + t * t * 34;
    const radius = 14 + Math.pow(t, 0.55) * 92;
    const fade = Math.max(0, 1 - t * 1.08);
    if (fade <= 0.02) continue;
    for (let k = 0; k < 18; k += 1) {
      const a = (Math.PI * 2 * k) / 18 + (k % 2) * 0.12;
      const len = k % 2 === 0 ? radius : radius * 0.72;
      const px = ox + Math.cos(a) * len;
      const py = oy + Math.sin(a) * len;
      ctx.strokeStyle = `rgba(${b.hue}, ${fade * 0.65})`;
      ctx.lineWidth = 1.6;
      ctx.beginPath();
      ctx.moveTo(ox + Math.cos(a) * len * 0.68, oy + Math.sin(a) * len * 0.68);
      ctx.lineTo(px, py);
      ctx.stroke();
      ctx.fillStyle = `rgba(255, 250, 230, ${fade * 0.9})`;
      ctx.beginPath();
      ctx.arc(px, py, 2.0, 0, Math.PI * 2);
      ctx.fill();
    }
  }
  for (let i = 0; i < 36; i += 1) {
    const bx = ((width * ((i * 89 + 11) % 307)) / 307 + Math.sin(phase * 1.4 + i) * 7) % width;
    const by = height - ((i * 119 + phase * (28 + (i % 5) * 5)) % (height + 20));
    const a = 0.25 + 0.35 * Math.sin(phase * 2.2 + i);
    ctx.fillStyle = `rgba(251, 211, 106, ${a})`;
    ctx.beginPath();
    ctx.arc(bx, by, 1.4 + (i % 3) * 0.7, 0, Math.PI * 2);
    ctx.fill();
  }
}

function drawAuroraSky(ctx, width, height, phase, tilt) {
  ctx.save();
  for (let band = 0; band < 3; band += 1) {
    const yBase = height * (0.12 + band * 0.09);
    const grad = ctx.createLinearGradient(0, yBase - 40, width, yBase + 60);
    grad.addColorStop(0, 'rgba(60, 224, 178, 0)');
    grad.addColorStop(0.32, band % 2 === 0 ? 'rgba(98, 228, 198, 0.13)' : 'rgba(130, 184, 255, 0.14)');
    grad.addColorStop(0.68, band % 2 === 0 ? 'rgba(130, 184, 255, 0.14)' : 'rgba(176, 138, 255, 0.10)');
    grad.addColorStop(1, 'rgba(60, 224, 178, 0)');
    ctx.fillStyle = grad;
    ctx.beginPath();
    ctx.moveTo(0, yBase);
    for (let x = 0; x <= width + 60; x += 60) {
      const wave = Math.sin(x * 0.004 + phase * 0.55 + band * 1.4 + tilt) * 28;
      ctx.lineTo(x, yBase + wave);
    }
    ctx.lineTo(width, yBase + 95);
    ctx.lineTo(0, yBase + 95);
    ctx.closePath();
    ctx.fill();
  }
  ctx.restore();
}

function drawFallingPetals(ctx, width, height, phase, tilt, theme) {
  const isSakura = theme === 'sakurafest';
  const isAutumn = theme === 'thanksgiving';
  const isClover = theme === 'stpatrick';
  const isMoon = theme === 'midautumn';
  const count = isSakura ? 46 : 36;
  if (isMoon) {
    const g = ctx.createRadialGradient(width * 0.84, height * 0.18, 10, width * 0.84, height * 0.18, 160);
    g.addColorStop(0, 'rgba(247, 214, 116, 0.20)');
    g.addColorStop(1, 'rgba(247, 214, 116, 0)');
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, width, height * 0.55);
  }
  for (let i = 0; i < count; i += 1) {
    const depth = 0.6 + (i % 3) * 0.35;
    const windDrift = isSakura ? 44 : 18;
    const xBase = width * (((i * 127 + 23) % 487) / 487);
    const x =
      ((((xBase + phase * windDrift * depth + Math.sin(phase * 0.9 + i) * 18 + tilt * 40) % (width + 40)) +
        (width + 40)) %
        (width + 40)) -
      20;
    const y = ((i * 163 + phase * (20 + (i % 5) * 4) * depth) % (height + 40)) - 20;
    const spin = phase * (0.8 + (i % 4) * 0.25) * (i % 2 === 0 ? 1 : -1) + i;
    const sz = (isAutumn ? 7.5 : isMoon ? 4.2 : 6.2) * depth;

    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(spin);
    if (isSakura) {
      ctx.fillStyle = i % 3 === 0 ? 'rgba(255, 206, 224, 0.82)' : 'rgba(255, 168, 200, 0.72)';
      ctx.beginPath();
      ctx.moveTo(0, -sz);
      ctx.quadraticCurveTo(sz * 0.85, -sz * 0.2, 0, sz * 0.85);
      ctx.quadraticCurveTo(-sz * 0.85, -sz * 0.2, 0, -sz);
      ctx.fill();
    } else if (isAutumn) {
      ctx.fillStyle =
        i % 3 === 0 ? 'rgba(232, 92, 42, 0.84)' : i % 3 === 1 ? 'rgba(246, 186, 68, 0.84)' : 'rgba(196, 62, 34, 0.80)';
      ctx.beginPath();
      ctx.moveTo(0, -sz);
      ctx.lineTo(sz * 0.5, -sz * 0.25);
      ctx.lineTo(sz, -sz * 0.35);
      ctx.lineTo(sz * 0.45, sz * 0.35);
      ctx.lineTo(0, sz * 0.9);
      ctx.lineTo(-sz * 0.45, sz * 0.35);
      ctx.lineTo(-sz, -sz * 0.35);
      ctx.lineTo(-sz * 0.5, -sz * 0.25);
      ctx.closePath();
      ctx.fill();
    } else if (isClover) {
      ctx.fillStyle = i % 4 === 0 ? 'rgba(244, 200, 86, 0.82)' : 'rgba(72, 226, 134, 0.74)';
      for (let b = 0; b < 3; b += 1) {
        const a = (b * Math.PI * 2) / 3;
        ctx.beginPath();
        ctx.arc(Math.cos(a) * sz * 0.48, Math.sin(a) * sz * 0.48, sz * 0.45, 0, Math.PI * 2);
        ctx.fill();
      }
    } else if (isMoon) {
      ctx.fillStyle = i % 2 === 0 ? 'rgba(247, 214, 116, 0.82)' : 'rgba(255, 240, 178, 0.68)';
      for (let k = 0; k < 4; k += 1) {
        ctx.beginPath();
        ctx.ellipse(
          k % 2 === 0 ? 0 : k === 1 ? sz * 0.4 : -sz * 0.4,
          k % 2 === 1 ? 0 : k === 0 ? -sz * 0.4 : sz * 0.4,
          sz * 0.36,
          sz * 0.52,
          0,
          0,
          Math.PI * 2
        );
        ctx.fill();
      }
    } else {
      ctx.fillStyle = theme === 'duanwu' ? 'rgba(108, 234, 180, 0.72)' : 'rgba(196, 248, 232, 0.72)';
      ctx.beginPath();
      ctx.ellipse(0, 0, sz * 0.35, sz * 1.15, 0, 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.restore();
  }
  if (theme === 'duanwu') {
    ctx.strokeStyle = 'rgba(108, 234, 180, 0.24)';
    ctx.lineWidth = 1.1;
    for (let r = 0; r < 24; r += 1) {
      const rx = ((width * ((r * 131 + 7) % 383)) / 383 + phase * 18) % width;
      const ry = (r * 199 + phase * 180) % height;
      ctx.beginPath();
      ctx.moveTo(rx, ry);
      ctx.lineTo(rx - 5, ry + 18);
      ctx.stroke();
    }
  }
}

function drawMusicNotesAndRipples(ctx, width, height, phase) {
  const cx = width * 0.78;
  const cy = height * 0.28;
  for (let r = 0; r < 3; r += 1) {
    const t = (phase * 0.38 + r * 0.33) % 1;
    const rad = 24 + t * 140;
    ctx.strokeStyle = `rgba(124, 232, 211, ${(1 - t) * 0.26})`;
    ctx.lineWidth = 1.6;
    ctx.beginPath();
    ctx.arc(cx, cy, rad, 0, Math.PI * 2);
    ctx.stroke();
  }
  ctx.font = '600 18px system-ui, sans-serif';
  for (let i = 0; i < 18; i += 1) {
    const nx = ((width * ((i * 113 + 17) % 359)) / 359 + Math.sin(phase + i) * 14) % width;
    const ny = height + 24 - ((i * 143 + phase * (24 + (i % 4) * 5)) % (height + 50));
    const a = 0.35 + 0.45 * Math.sin(phase * 1.8 + i);
    ctx.fillStyle = i % 2 === 0 ? `rgba(124, 232, 211, ${a})` : `rgba(166, 134, 255, ${a})`;
    ctx.fillText(i % 3 === 0 ? '♫' : '♪', nx, ny);
  }
}

function drawHalloweenNight(ctx, width, height, phase, tilt) {
  for (let w = 0; w < 8; w += 1) {
    const gx = width * (0.1 + ((w * 0.13) % 0.85)) + Math.sin(phase * 0.8 + w) * 28;
    const gy = height * (0.18 + ((w * 0.21) % 0.68)) + Math.cos(phase * 0.7 + w) * 18;
    const col = w % 2 === 0 ? '255, 138, 38' : '158, 86, 245';
    const g = ctx.createRadialGradient(gx, gy, 0, gx, gy, 44);
    g.addColorStop(0, `rgba(${col}, 0.20)`);
    g.addColorStop(1, `rgba(${col}, 0)`);
    ctx.fillStyle = g;
    ctx.beginPath();
    ctx.arc(gx, gy, 44, 0, Math.PI * 2);
    ctx.fill();
  }
  for (let i = 0; i < 12; i += 1) {
    const bx = (((width * ((i * 107 + 29) % 389)) / 389 + phase * (32 + (i % 3) * 12) + tilt * 35) % (width + 60)) - 30;
    const by = height * (0.12 + ((i * 19) % 58) * 0.01) + Math.sin(phase * 2.2 + i) * 12;
    const wingFlap = Math.sin(phase * 8.5 + i * 2) * 5;
    const sz = 9 + (i % 3) * 3;
    ctx.save();
    ctx.translate(bx, by);
    ctx.strokeStyle = 'rgba(24, 10, 34, 0.82)';
    ctx.fillStyle = 'rgba(255, 164, 71, 0.35)';
    ctx.lineWidth = 2.1;
    ctx.beginPath();
    ctx.moveTo(-sz, wingFlap);
    ctx.quadraticCurveTo(-sz * 0.45, -sz * 0.75, 0, 0);
    ctx.quadraticCurveTo(sz * 0.45, -sz * 0.75, sz, wingFlap);
    ctx.stroke();
    ctx.beginPath();
    ctx.arc(0, 1, 2.2, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }
}

function drawValentineBubbles(ctx, width, height, phase) {
  for (let i = 0; i < 22; i += 1) {
    const x = ((width * ((i * 101 + 19) % 373)) / 373 + Math.sin(phase * 0.9 + i) * 16) % width;
    const y = height + 30 - ((i * 149 + phase * (18 + (i % 4) * 4)) % (height + 60));
    const s = 4.5 + (i % 4) * 1.8;
    const a = 0.34 + 0.32 * Math.sin(phase * 1.5 + i);
    ctx.save();
    ctx.translate(x, y);
    ctx.fillStyle = i % 2 === 0 ? `rgba(255, 153, 190, ${a})` : `rgba(235, 72, 134, ${a})`;
    ctx.beginPath();
    ctx.moveTo(0, s * 0.85);
    ctx.bezierCurveTo(-s * 1.3, -s * 0.1, -s * 0.6, -s * 1.1, 0, -s * 0.35);
    ctx.bezierCurveTo(s * 0.6, -s * 1.1, s * 1.3, -s * 0.1, 0, s * 0.85);
    ctx.fill();
    ctx.restore();
  }
}

function drawIslamicGeometricStars(ctx, width, height, phase) {
  for (let i = 0; i < 20; i += 1) {
    const x = width * (((i * 139 + 13) % 419) / 419);
    const y = (i * 151 + phase * 10) % height;
    const rad = 5 + (i % 4) * 2.2;
    const twinkle = 0.32 + 0.55 * (0.5 + 0.5 * Math.sin(phase * 1.6 + i * 1.9));
    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(phase * 0.25 * (i % 2 === 0 ? 1 : -1) + i);
    ctx.strokeStyle = `rgba(244, 204, 98, ${twinkle})`;
    ctx.lineWidth = 1.2;
    for (let sq = 0; sq < 2; sq += 1) {
      ctx.rotate(Math.PI / 4);
      ctx.strokeRect(-rad * 0.6, -rad * 0.6, rad * 1.2, rad * 1.2);
    }
    ctx.restore();
  }
}

export function drawFestivalCanvas(ctx, width, height, phase, tilt, themeId, sparkBursts) {
  if (themeId === 'newyear') {
    drawFireworksAndChampagne(ctx, width, height, phase);
  } else if (themeId === 'orthodox') {
    drawAuroraSky(ctx, width, height, phase, tilt);
  } else if (themeId === 'spring' || themeId === 'lantern') {
    drawSkyLanterns(ctx, width, height, phase, tilt, themeId);
  } else if (themeId === 'valentine') {
    drawValentineBubbles(ctx, width, height, phase);
  } else if (themeId === 'musicday') {
    drawMusicNotesAndRipples(ctx, width, height, phase);
  } else if (themeId === 'halloween') {
    drawHalloweenNight(ctx, width, height, phase, tilt);
  } else if (themeId === 'eid') {
    drawIslamicGeometricStars(ctx, width, height, phase);
  } else if (
    themeId === 'sakurafest' ||
    themeId === 'thanksgiving' ||
    themeId === 'stpatrick' ||
    themeId === 'duanwu' ||
    themeId === 'midautumn' ||
    themeId === 'easter'
  ) {
    drawFallingPetals(ctx, width, height, phase, tilt, themeId);
  }

  if (sparkBursts && sparkBursts.length > 0) {
    const now = performance.now();
    for (let i = sparkBursts.length - 1; i >= 0; i -= 1) {
      const p = sparkBursts[i];
      const elapsed = now - p.born;
      if (elapsed >= p.life) {
        sparkBursts.splice(i, 1);
        continue;
      }
      const sec = elapsed / 1000;
      const fade = 1 - elapsed / p.life;
      const px = p.x + p.vx * sec;
      const py = p.y + p.vy * sec + 85 * sec * sec;
      ctx.fillStyle = `rgba(${p.hue}, ${fade})`;
      ctx.beginPath();
      ctx.arc(px, py, p.size * (0.5 + 0.5 * fade), 0, Math.PI * 2);
      ctx.fill();
    }
  }
}

// 圣诞夜右下角彩灯切换钮采用极简星芒图标，避免与右下角背景圣诞树重叠打架
const CHRISTMAS_LIGHTS_FAB_SVG =
  '<svg aria-hidden="true" viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg"><polygon class="xmas-star-top" points="24,6 28.4,17.2 40.4,18 31.1,25.8 34.1,37.5 24,31 13.9,37.5 16.9,25.8 7.6,18 19.6,17.2" fill="#ffd25e" stroke="#fff3c4" stroke-width="1.2" stroke-linejoin="round"/><circle class="xmas-bulb-a" cx="10" cy="11" r="2.2" fill="#e5484d"/><circle class="xmas-bulb-b" cx="38" cy="12" r="2" fill="#fff1b0"/><circle class="xmas-bulb-c" cx="37" cy="36" r="2.1" fill="#23945a"/></svg>';

function syncChristmasBgTree(isChristmas) {
  let bgTree = document.getElementById('christmas-bg-tree');
  if (!isChristmas) {
    if (bgTree) {
      bgTree.hidden = true;
    }
    return;
  }
  if (!bgTree) {
    bgTree = document.createElement('div');
    bgTree.id = 'christmas-bg-tree';
    bgTree.className = 'christmas-bg-tree';
    bgTree.setAttribute('aria-hidden', 'true');
    const backdrop = document.querySelector('.ambient-backdrop');
    if (backdrop) backdrop.after(bgTree);
    else document.body.prepend(bgTree);
  }
  if (!bgTree.dataset.mounted) {
    bgTree.dataset.mounted = '1';
    bgTree.innerHTML = CHRISTMAS_TREE_SVG;
  }
  bgTree.hidden = false;
}

const HEADER_DECORS = {
  spring:
    '<svg viewBox="0 0 1200 28" preserveAspectRatio="none" fill="none"><g class="fest-lantern-sway"><line x1="78" y1="0" x2="78" y2="8" stroke="#ffd166" stroke-width="1.5"/><ellipse cx="78" cy="15" rx="11" ry="8" fill="#c91d2b" stroke="#ffd166" stroke-width="1.2"/><line x1="78" y1="23" x2="78" y2="28" stroke="#ffd166" stroke-width="1.5"/></g><g class="fest-lantern-sway-b"><line x1="1122" y1="0" x2="1122" y2="8" stroke="#ffd166" stroke-width="1.5"/><ellipse cx="1122" cy="15" rx="11" ry="8" fill="#c91d2b" stroke="#ffd166" stroke-width="1.2"/><line x1="1122" y1="23" x2="1122" y2="28" stroke="#ffd166" stroke-width="1.5"/></g></svg>',
  lantern:
    '<svg viewBox="0 0 1200 28" preserveAspectRatio="none" fill="none"><g class="fest-lantern-sway"><circle cx="160" cy="15" r="7" fill="#ff9f43" stroke="#ffd99c" stroke-width="1.2"/></g><g class="fest-lantern-sway-b"><circle cx="1040" cy="15" r="7" fill="#e86a33" stroke="#ffd99c" stroke-width="1.2"/></g><circle class="xmas-bulb-a" cx="420" cy="14" r="3" fill="#ffbf69"/><circle class="xmas-bulb-b" cx="780" cy="14" r="3" fill="#ffbf69"/></svg>',
  musicday: `<svg viewBox="0 0 1200 14" preserveAspectRatio="none" fill="none">${Array.from({ length: 48 }, (_, idx) => `<rect class="fest-eq-bar" x="${12 + idx * 25}" y="3" width="3" height="11" rx="1.5" fill="${idx % 2 === 0 ? '#7ce8d3' : '#a27dff'}" fill-opacity="0.72"/>`).join('')}</svg>`,
  eid: '<svg viewBox="0 0 1200 26" preserveAspectRatio="none" fill="none"><path d="M0 14 Q600 24 1200 14" stroke="rgba(244,204,98,0.34)" stroke-width="1.4"/><polygon class="xmas-star-top" points="200,10 202,15 207,15 203,18 204,23 200,20 196,23 197,18 193,15 198,15" fill="#f4cc62"/><polygon class="xmas-star-top" points="1000,10 1002,15 1007,15 1003,18 1004,23 1000,20 996,23 997,18 993,15 998,15" fill="#f4cc62"/></svg>',
};

const SIMPLE_FESTIVAL_SVGS = {
  spring:
    '<svg viewBox="0 0 120 120" fill="none"><defs><radialGradient id="sp-glow" cx="50%" cy="46%" r="48%"><stop offset="0%" stop-color="#ff6b4a" stop-opacity="0.45"/><stop offset="100%" stop-color="#c91d2b" stop-opacity="0"/></radialGradient><linearGradient id="sp-body" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#e32934"/><stop offset="100%" stop-color="#870d16"/></linearGradient></defs><circle cx="60" cy="54" r="50" fill="url(#sp-glow)"/><line x1="60" y1="8" x2="60" y2="20" stroke="#ffd166" stroke-width="2.6"/><rect x="45" y="18" width="30" height="6" rx="3" fill="#ffd166"/><ellipse cx="60" cy="54" rx="32" ry="28" fill="url(#sp-body)" stroke="#ffd166" stroke-width="2"/><path d="M45 28 Q60 54 45 80 M75 28 Q60 54 75 80" stroke="#ffd166" stroke-width="1.3" opacity="0.72"/><rect x="47" y="81" width="26" height="6" rx="3" fill="#ffd166"/><path d="M52 87 L50 110 M60 87 L60 113 M68 87 L70 110" stroke="#ffd166" stroke-width="2.2" stroke-linecap="round"/><text x="60" y="61" text-anchor="middle" fill="#ffe18d" font-size="21" font-weight="700">福</text></svg>',
  lantern:
    '<svg viewBox="0 0 120 120" fill="none"><defs><linearGradient id="lt-body" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#ff9f43"/><stop offset="100%" stop-color="#b83424"/></linearGradient></defs><path d="M36 28 Q60 18 84 28 L76 74 Q60 80 44 74 Z" fill="url(#lt-body)" stroke="#ffbf69" stroke-width="2"/><rect x="46" y="75" width="28" height="6" rx="3" fill="#ffbf69"/><circle cx="60" cy="52" r="11" fill="#ffe8aa" opacity="0.88"/><path d="M52 81 L51 106 M60 81 L60 109 M68 81 L69 106" stroke="#ffbf69" stroke-width="2.2" stroke-linecap="round"/></svg>',
  valentine:
    '<svg viewBox="0 0 120 120" fill="none"><defs><linearGradient id="vl-grad" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#ff6b9d"/><stop offset="100%" stop-color="#9e1c4e"/></linearGradient></defs><path d="M60 98 C24 72 16 42 32 27 C45 16 58 26 60 35 C62 26 75 16 88 27 C104 42 96 72 60 98 Z" fill="url(#vl-grad)" stroke="#ffc0d8" stroke-width="2.2"/><path d="M44 40 Q52 30 62 38" stroke="#ffe3ef" stroke-width="2.4" stroke-linecap="round" fill="none"/><circle class="xmas-bulb-a" cx="26" cy="24" r="3.5" fill="#ffd6e6"/><circle class="xmas-bulb-b" cx="94" cy="26" r="3" fill="#ffd6e6"/></svg>',
  duanwu:
    '<svg viewBox="0 0 120 120" fill="none"><defs><linearGradient id="dw-leaf" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#22a872"/><stop offset="100%" stop-color="#0d4f34"/></linearGradient></defs><path d="M22 72 Q60 22 98 72 Q60 96 22 72 Z" fill="url(#dw-leaf)" stroke="#9cf5ce" stroke-width="2"/><path d="M36 68 Q60 34 84 68" stroke="#6ceab4" stroke-width="1.6" fill="none"/><path d="M60 24 L60 98" stroke="#ffd166" stroke-width="2" stroke-dasharray="4 3"/></svg>',
  midautumn:
    '<svg viewBox="0 0 120 120" fill="none"><defs><radialGradient id="ma-moon" cx="42%" cy="38%" r="58%"><stop offset="0%" stop-color="#fff4c4"/><stop offset="100%" stop-color="#e5ae3c"/></radialGradient></defs><circle cx="62" cy="56" r="34" fill="url(#ma-moon)" stroke="#fff3c4" stroke-width="1.8"/><circle cx="74" cy="46" r="7" fill="#d99f2b" opacity="0.38"/><circle cx="48" cy="64" r="10" fill="#d99f2b" opacity="0.32"/><path d="M16 90 Q48 76 80 88 Q98 95 110 86" stroke="#8fb9ff" stroke-width="2.8" stroke-linecap="round" fill="none"/><circle class="xmas-star-top" cx="24" cy="30" r="3.5" fill="#fff3c4"/><circle class="xmas-bulb-b" cx="98" cy="24" r="2.8" fill="#fff3c4"/></svg>',
  halloween:
    '<svg viewBox="0 0 120 120" fill="none"><defs><radialGradient id="hw-pump" cx="50%" cy="42%" r="52%"><stop offset="0%" stop-color="#ff9933"/><stop offset="100%" stop-color="#a83b07"/></radialGradient></defs><path d="M56 26 C56 18 64 14 68 20 L64 30" stroke="#5ed47c" stroke-width="4.5" stroke-linecap="round"/><ellipse cx="60" cy="64" rx="38" ry="29" fill="url(#hw-pump)" stroke="#ffb36b" stroke-width="1.8"/><ellipse cx="60" cy="64" rx="20" ry="29" fill="none" stroke="rgba(110,28,4,0.45)" stroke-width="1.8"/><polygon points="40,56 50,52 46,62" fill="#ffe999"/><polygon points="80,56 70,52 74,62" fill="#ffe999"/><path d="M38 73 Q60 88 82 73 L74 80 L66 75 L60 82 L54 75 L46 80 Z" fill="#ffe999"/></svg>',
  newyear:
    '<svg viewBox="0 0 120 120" fill="none"><circle cx="60" cy="60" r="34" stroke="#fbd36a" stroke-width="2.5" stroke-dasharray="6 4"/><line x1="60" y1="60" x2="60" y2="34" stroke="#ffe59e" stroke-width="3" stroke-linecap="round"/><line x1="60" y1="60" x2="78" y2="54" stroke="#fbd36a" stroke-width="3" stroke-linecap="round"/><circle cx="60" cy="60" r="4" fill="#fff"/><circle class="xmas-star-top" cx="22" cy="26" r="4" fill="#fbd36a"/><circle class="xmas-bulb-b" cx="96" cy="28" r="3.5" fill="#7fa2ff"/><circle class="xmas-bulb-a" cx="92" cy="96" r="3.5" fill="#ff85b3"/></svg>',
  orthodox:
    '<svg viewBox="0 0 120 120" fill="none"><polygon class="xmas-star-top" points="60,12 67,44 98,38 72,58 96,82 64,70 60,104 56,70 24,82 48,58 22,38 53,44" fill="#9ed0ff" stroke="#ffffff" stroke-width="1.8"/><circle cx="60" cy="58" r="8" fill="#f7d674"/></svg>',
  stpatrick:
    '<svg viewBox="0 0 120 120" fill="none"><circle cx="46" cy="44" r="18" fill="#18a35c" stroke="#94f4ba" stroke-width="2"/><circle cx="74" cy="44" r="18" fill="#18a35c" stroke="#94f4ba" stroke-width="2"/><circle cx="46" cy="70" r="18" fill="#18a35c" stroke="#94f4ba" stroke-width="2"/><circle cx="74" cy="70" r="18" fill="#18a35c" stroke="#94f4ba" stroke-width="2"/><path d="M60 72 Q60 96 74 106" stroke="#5fe896" stroke-width="4.5" stroke-linecap="round"/></svg>',
  sakurafest:
    '<svg viewBox="0 0 120 120" fill="none"><g fill="#ffadc9" stroke="#ffe3ef" stroke-width="1.4"><path d="M60 20 C72 28 74 44 60 54 C46 44 48 28 60 20 Z"/><path d="M98 48 C96 62 82 70 68 62 C70 46 84 40 98 48 Z"/><path d="M84 94 C70 98 58 88 62 72 C78 68 88 80 84 94 Z"/><path d="M36 94 C32 80 42 68 58 72 C62 88 50 98 36 94 Z"/><path d="M22 48 C36 40 50 46 52 62 C38 70 24 62 22 48 Z"/></g><circle cx="60" cy="60" r="7" fill="#ffd966"/></svg>',
  easter:
    '<svg viewBox="0 0 120 120" fill="none"><ellipse cx="60" cy="62" rx="28" ry="38" fill="#218c74" stroke="#8ee8c8" stroke-width="2.4"/><path d="M36 52 Q48 44 60 52 T84 52" stroke="#f7d27a" stroke-width="3" fill="none"/><path d="M34 70 Q47 78 60 70 T86 70" stroke="#a6c8ff" stroke-width="3" fill="none"/></svg>',
  musicday:
    '<svg viewBox="0 0 120 120" fill="none"><defs><linearGradient id="md-disc" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="#7ce8d3"/><stop offset="100%" stop-color="#8b62f5"/></linearGradient></defs><circle cx="60" cy="60" r="40" fill="rgba(16,12,34,0.75)" stroke="url(#md-disc)" stroke-width="2.5"/><circle cx="60" cy="60" r="24" fill="none" stroke="rgba(124,232,211,0.35)" stroke-width="1.5"/><circle cx="48" cy="76" r="9" fill="#7ce8d3"/><circle cx="76" cy="69" r="9" fill="#a27dff"/><path d="M56 76 L56 38 L84 32 L84 69" stroke="#ffffff" stroke-width="4" stroke-linecap="round" stroke-linejoin="round" fill="none"/><line x1="56" y1="47" x2="84" y2="41" stroke="#7ce8d3" stroke-width="3"/></svg>',
  thanksgiving:
    '<svg viewBox="0 0 120 120" fill="none"><path d="M60 16 L68 38 L92 32 L78 52 L98 66 L74 72 L78 90 L60 82 L42 90 L46 72 L22 66 L42 52 L28 32 L52 38 Z" fill="#d95c26" stroke="#f6be5a" stroke-width="2.2"/><line x1="60" y1="82" x2="60" y2="106" stroke="#f6be5a" stroke-width="3.5" stroke-linecap="round"/></svg>',
  eid: '<svg viewBox="0 0 120 120" fill="none"><path d="M72 24 C46 24 28 42 28 64 C28 86 46 102 72 102 C56 94 48 80 48 64 C48 46 56 32 72 24 Z" fill="#f4cc62" stroke="#fff2c2" stroke-width="2"/><polygon class="xmas-star-top" points="84,36 88,46 98,46 90,52 93,62 84,56 75,62 78,52 70,46 80,46" fill="#fff2c2"/></svg>',
};

const LIGHT_MODES = ['twinkle', 'steady', 'quiet'];

export function syncFestivalChrome(effectiveTheme, isFestival, festivalLabels, onFabCycle) {
  const heroHost = document.getElementById('festival-hero-ornament');
  const headerDecor = document.getElementById('festival-header-decor');
  const fab = document.getElementById('festival-fab');
  const isFest = isFestival(effectiveTheme);

  const isChristmas = effectiveTheme === 'christmas';
  // 圣诞树不再遮挡首屏耳机，改放在页面右下角背景层氛围呈现
  syncChristmasBgTree(isChristmas);

  const markDecorativeSvg = (markup) => (markup ? markup.replace('<svg ', '<svg aria-hidden="true" ') : '');
  const heroSvg = isChristmas
    ? ''
    : markDecorativeSvg(
        (SIMPLE_FESTIVAL_SVGS[effectiveTheme] || '')
          .replace(/id="([a-z0-9-]+)"/g, 'id="h-$1"')
          .replace(/url\(#([a-z0-9-]+)\)/g, 'url(#h-$1)')
      );

  if (heroHost) {
    if (!isFest || isChristmas) {
      heroHost.innerHTML = '';
      delete heroHost.dataset.renderedTheme;
    } else if (heroHost.dataset.renderedTheme !== effectiveTheme) {
      heroHost.dataset.renderedTheme = effectiveTheme;
      heroHost.innerHTML = heroSvg;
    }
  }

  if (headerDecor) {
    const decorSvg = isFest && !isChristmas ? markDecorativeSvg(HEADER_DECORS[effectiveTheme] || '') : '';
    if (headerDecor.dataset.renderedTheme !== effectiveTheme) {
      headerDecor.dataset.renderedTheme = effectiveTheme;
      headerDecor.innerHTML = decorSvg;
    }
  }

  if (fab) {
    fab.hidden = !isFest;
    if (isFest && fab.dataset.renderedTheme !== effectiveTheme) {
      fab.dataset.renderedTheme = effectiveTheme;
      fab.innerHTML = isChristmas
        ? CHRISTMAS_LIGHTS_FAB_SVG
        : markDecorativeSvg(
            (SIMPLE_FESTIVAL_SVGS[effectiveTheme] || '')
              .replace(/id="([a-z0-9-]+)"/g, 'id="f-$1"')
              .replace(/url\(#([a-z0-9-]+)\)/g, 'url(#f-$1)')
          );
      const label = festivalLabels[effectiveTheme] || effectiveTheme;
      fab.setAttribute('aria-label', isChristmas ? '圣诞树彩灯，点击切换灯效' : `${label}，点击切换灯效`);
      fab.title = isChristmas ? '点击切换圣诞树彩灯' : `${label} · 点击释放节日星芒`;
    }
    if (!fab.dataset.bound) {
      fab.dataset.bound = '1';
      const savedMode = localStorage.getItem('podhours.xmasLights') || 'twinkle';
      document.documentElement.dataset.xmasLights = LIGHT_MODES.includes(savedMode) ? savedMode : 'twinkle';
      fab.addEventListener('click', () => {
        const cur = document.documentElement.dataset.xmasLights || 'twinkle';
        const next = LIGHT_MODES[(LIGHT_MODES.indexOf(cur) + 1) % LIGHT_MODES.length];
        document.documentElement.dataset.xmasLights = next;
        try {
          localStorage.setItem('podhours.xmasLights', next);
        } catch {}
        fab.classList.remove('is-sparking');
        void fab.offsetWidth;
        fab.classList.add('is-sparking');
        onFabCycle?.(next, document.documentElement.dataset.theme);
      });
    }
  }
}
