// Apple Watch 风格 3D 金属切面奖章矢量渲染引擎（5 种切面外廓、10 套阳极氧化金属色板、24 枚立体浮雕中徽与双面翻转卡）。

const PALETTES = {
  gold: {
    label: '香槟耀金',
    rim: ['#fff9dc', '#f6cd62', '#a86b14', '#fbe293'],
    face: ['#3a280a', '#9c6816', '#f2bd46'],
    emblem: ['#fffdf2', '#f7cf6c'],
    glow: 'rgba(246, 205, 98, 0.45)',
    ring: '#f6cd62',
  },
  emerald: {
    label: '翡翠极光',
    rim: ['#e2fff5', '#3fe6b0', '#0c684f', '#89f8d4'],
    face: ['#062d24', '#0f7359', '#32d4a0'],
    emblem: ['#f3fffb', '#69f2c6'],
    glow: 'rgba(63, 230, 176, 0.42)',
    ring: '#3fe6b0',
  },
  cobalt: {
    label: '深海钴蓝',
    rim: ['#e6f2ff', '#58a8ff', '#164594', '#98cbff'],
    face: ['#0a1d42', '#1b50a8', '#4d9bff'],
    emblem: ['#f2f8ff', '#8ac2ff'],
    glow: 'rgba(88, 168, 255, 0.42)',
    ring: '#58a8ff',
  },
  crimson: {
    label: '日落绯红',
    rim: ['#ffe8ec', '#ff647f', '#9a1432', '#ff9eb0'],
    face: ['#3a0917', '#a61b3c', '#ff5475'],
    emblem: ['#fff4f6', '#ff98ab'],
    glow: 'rgba(255, 100, 127, 0.44)',
    ring: '#ff647f',
  },
  amethyst: {
    label: '极光紫晶',
    rim: ['#f5eaff', '#b47cff', '#52229c', '#d5b3ff'],
    face: ['#1e0c3c', '#5b28ad', '#a46bff'],
    emblem: ['#faf5ff', '#cfa8ff'],
    glow: 'rgba(180, 124, 255, 0.42)',
    ring: '#b47cff',
  },
  amber: {
    label: '熔岩琥珀',
    rim: ['#fff2db', '#ff9f43', '#a64708', '#ffc685'],
    face: ['#3b1905', '#b5520e', '#ff9538'],
    emblem: ['#fff8ee', '#ffc178'],
    glow: 'rgba(255, 159, 67, 0.44)',
    ring: '#ff9f43',
  },
  glacier: {
    label: '冰川钛青',
    rim: ['#ebfcff', '#62dcf5', '#176c8c', '#a9ecfa'],
    face: ['#082836', '#197394', '#50d1ee'],
    emblem: ['#f4feff', '#9beaf9'],
    glow: 'rgba(98, 220, 245, 0.42)',
    ring: '#62dcf5',
  },
  rose: {
    label: '玫瑰铜金',
    rim: ['#fff0ed', '#f2958b', '#933e3a', '#fbc4bd'],
    face: ['#381414', '#9a4340', '#ec8b82'],
    emblem: ['#fff7f6', '#fabab3'],
    glow: 'rgba(242, 149, 139, 0.42)',
    ring: '#f2958b',
  },
  obsidian: {
    label: '黑曜铂金',
    rim: ['#f7f9fc', '#95a5bc', '#263142', '#e8ca7e'],
    face: ['#0e131b', '#222c3c', '#45546b'],
    emblem: ['#fff8df', '#e9c46a'],
    glow: 'rgba(232, 202, 126, 0.40)',
    ring: '#e8ca7e',
  },
  mint: {
    label: '薄荷银翠',
    rim: ['#e8fffb', '#6ae8d6', '#16756b', '#aff5ea'],
    face: ['#092e2b', '#1b7a71', '#5adbc8'],
    emblem: ['#f4fffd', '#9ef3e6'],
    glow: 'rgba(106, 232, 214, 0.40)',
    ring: '#6ae8d6',
  },
  locked: {
    label: '拉丝钛钢',
    rim: ['#7a8698', '#465060', '#1e242e', '#626e80'],
    face: ['#161b23', '#232a35', '#343e4e'],
    emblem: ['#768396', '#4a5566'],
    glow: 'rgba(148, 163, 184, 0.16)',
    ring: '#64748b',
  },
};

// 5 种 Apple Watch 经典奖章几何外廓（viewBox 0 0 120 120，中心 60,60）
const SHAPES = {
  hexagon: {
    outer:
      'M60 8 L102 31 Q106 33.5 106 38 L106 82 Q106 86.5 102 89 L60 112 Q56 114 52 112 L18 89 Q14 86.5 14 82 L14 38 Q14 33.5 18 31 L56 8 Q60 6 60 8 Z',
    bevel: 'M60 13 L100 35.5 L100 84.5 L60 107 L20 84.5 L20 35.5 Z',
    inner: 'M60 18.5 L95 38.5 L95 81.5 L60 101.5 L25 81.5 L25 38.5 Z',
    facets: 'M60 8 L60 18.5 M105 34 L95 38.5 M105 86 L95 81.5 M60 112 L60 101.5 M15 86 L25 81.5 M15 34 L25 38.5',
  },
  shield: {
    outer: 'M60 9 C78 15 95 16 103 20 L103 61 C103 87 82 103 60 112 C38 103 17 87 17 61 L17 20 C25 16 42 15 60 9 Z',
    bevel:
      'M60 14 C76 19.5 91 20.5 98 24 L98 60 C98 83 79 98 60 106.5 C41 98 22 83 22 60 L22 24 C29 20.5 44 19.5 60 14 Z',
    inner:
      'M60 19.5 C74 24.5 87 25.5 93 28.5 L93 59.5 C93 79.5 76.5 93 60 100.5 C43.5 93 27 79.5 27 59.5 L27 28.5 C33 25.5 46 24.5 60 19.5 Z',
    facets: 'M60 9 L60 19.5 M103 20 L93 28.5 M17 20 L27 28.5 M60 112 L60 100.5',
  },
  ring: {
    outer: 'M60 8 A52 52 0 1 1 59.99 8 Z',
    bevel: 'M60 14 A46 46 0 1 1 59.99 14 Z',
    inner: 'M60 20 A40 40 0 1 1 59.99 20 Z',
    facets: '',
    ticks: true,
  },
  octagon: {
    outer: 'M40 10 L80 10 L110 40 L110 80 L80 110 L40 110 L10 80 L10 40 Z',
    bevel: 'M42.5 15.5 L77.5 15.5 L104.5 42.5 L104.5 77.5 L77.5 104.5 L42.5 104.5 L15.5 77.5 L15.5 42.5 Z',
    inner: 'M45 21 L75 21 L99 45 L99 75 L75 99 L45 99 L21 75 L21 45 Z',
    facets:
      'M40 10 L45 21 M80 10 L75 21 M110 40 L99 45 M110 80 L99 75 M80 110 L75 99 M40 110 L45 99 M10 80 L21 75 M10 40 L21 45',
  },
  crest: {
    outer: 'M60 10 A50 50 0 1 1 59.99 10 Z',
    bevel: 'M60 16 A44 44 0 1 1 59.99 16 Z',
    inner: 'M60 22 A38 38 0 1 1 59.99 22 Z',
    facets: '',
    laurel: true,
  },
};

// 24 枚精绘浮雕矢量中徽（中心区域约 36..84，线条简洁醒目、适合冲压浮雕效果）
const EMBLEMS = {
  'first-spark':
    '<path d="M60 31 L65 49 L83 54 L65 59 L60 77 L55 59 L37 54 L55 49 Z"/><circle cx="76" cy="39" r="3.2"/><circle cx="44" cy="70" r="2.4"/>',
  'club-100':
    '<path d="M34 73 L51 43 L61 58 L70 46 L86 73 Z"/><path d="M47 50 L51 43 L56 50 L51 48 Z" opacity="0.55"/>',
  'master-500':
    '<circle cx="60" cy="55" r="19" fill="none" stroke="currentColor" stroke-width="4.5"/><circle cx="60" cy="55" r="7"/><path d="M41 44 A24 24 0 0 1 79 44" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round"/>',
  'hall-1000':
    '<path d="M35 69 L39 42 L51 54 L60 35 L69 54 L81 42 L85 69 Z"/><rect x="37" y="72" width="46" height="5.5" rx="2.7"/>',
  'streak-7':
    '<path d="M36 58 Q45 36 54 58 T72 58 T84 48" fill="none" stroke="currentColor" stroke-width="5" stroke-linecap="round"/><circle cx="45" cy="44" r="3.2"/><circle cx="63" cy="66" r="3.2"/><circle cx="80" cy="44" r="3.2"/>',
  'streak-14':
    '<rect x="38" y="38" width="44" height="38" rx="7" fill="none" stroke="currentColor" stroke-width="4.2"/><path d="M48 33 V43 M72 33 V43 M38 49 H82" stroke="currentColor" stroke-width="4" stroke-linecap="round"/><path d="M50 61 L57 68 L71 54" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>',
  'streak-30':
    '<path d="M67 35 A20 20 0 1 0 80 68 A16 16 0 1 1 67 35 Z"/><path d="M74 39 L76 44 L81 46 L76 48 L74 53 L72 48 L67 46 L72 44 Z"/>',
  'active-100':
    '<circle cx="60" cy="55" r="11"/><path d="M60 33 V39 M60 71 V77 M38 55 H44 M76 55 H82 M44 39 L48.5 43.5 M71.5 66.5 L76 71 M76 39 L71.5 43.5 M48.5 66.5 L44 71" stroke="currentColor" stroke-width="4" stroke-linecap="round"/>',
  'ear-guardian':
    '<path d="M60 32 L79 39 V55 C79 67 70 75 60 80 C50 75 41 67 41 55 V39 Z" fill="none" stroke="currentColor" stroke-width="4.2"/><path d="M51 56 L57.5 62.5 L70 49.5" fill="none" stroke="currentColor" stroke-width="4.4" stroke-linecap="round" stroke-linejoin="round"/>',
  'whisper-zen':
    '<path d="M42 71 C46 47 64 36 80 35 C76 54 66 67 46 72 Z"/><path d="M42 73 Q56 58 72 44" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" opacity="0.5"/>',
  'who-safe':
    '<circle cx="60" cy="55" r="18" fill="none" stroke="currentColor" stroke-width="3.8"/><ellipse cx="60" cy="55" rx="8.5" ry="18" fill="none" stroke="currentColor" stroke-width="3"/><path d="M43 55 H77 M46 46 H74 M46 64 H74" stroke="currentColor" stroke-width="2.6"/>',
  'bass-thunder':
    '<path d="M61 32 C69 42 76 49 76 60 A16 16 0 1 1 44 60 C44 52 49 46 53 42 C53 48 56 50 58 48 C58 42 59 36 61 32 Z"/>',
  'early-bird':
    '<path d="M36 66 H84" stroke="currentColor" stroke-width="4" stroke-linecap="round"/><path d="M45 66 A15 15 0 0 1 75 66 Z"/><path d="M60 36 V44 M44 43 L49 48 M76 43 L71 48" stroke="currentColor" stroke-width="3.8" stroke-linecap="round"/>',
  'commute-pro':
    '<rect x="43" y="36" width="34" height="32" rx="7" fill="none" stroke="currentColor" stroke-width="4"/><path d="M43 52 H77 M49 68 L45 76 M71 68 L75 76" stroke="currentColor" stroke-width="3.8" stroke-linecap="round"/><circle cx="51" cy="60" r="2.6"/><circle cx="69" cy="60" r="2.6"/>',
  'night-owl':
    '<path d="M68 35 A19 19 0 1 0 80 66 A15 15 0 1 1 68 35 Z"/><circle cx="71" cy="45" r="2.3"/><circle cx="77" cy="53" r="1.8"/><circle cx="64" cy="39" r="1.6"/>',
  'weekend-hifi':
    '<path d="M41 49 H72 V61 A13 13 0 0 1 59 74 H54 A13 13 0 0 1 41 61 Z" fill="none" stroke="currentColor" stroke-width="4"/><path d="M72 52 H77 A5 5 0 0 1 77 62 H72" fill="none" stroke="currentColor" stroke-width="3.6"/><path d="M51 39 Q53 35 51 32 M61 39 Q63 35 61 32" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"/>',
  'loyal-pair':
    '<path d="M40 58 V53 A20 20 0 0 1 80 53 V58" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round"/><rect x="37" y="55" width="9" height="16" rx="4.5"/><rect x="74" y="55" width="9" height="16" rx="4.5"/><path d="M60 47 L63 53 L69 54 L64.5 58.5 L65.5 64.5 L60 61.5 L54.5 64.5 L55.5 58.5 L51 54 L57 53 Z"/>',
  'multi-rig':
    '<path d="M39 58 V53 A21 21 0 0 1 81 53 V58" fill="none" stroke="currentColor" stroke-width="4.5"/><rect x="36" y="55" width="9.5" height="16" rx="4.5"/><rect x="74.5" y="55" width="9.5" height="16" rx="4.5"/><path d="M53 60 V54 M60 64 V50 M67 60 V54" stroke="currentColor" stroke-width="3.6" stroke-linecap="round"/>',
  'gear-collector':
    '<path d="M45 38 H75 L84 51 L60 77 L36 51 Z" fill="none" stroke="currentColor" stroke-width="4" stroke-linejoin="round"/><path d="M36 51 H84 M45 38 L52 51 L60 77 L68 51 L75 38" fill="none" stroke="currentColor" stroke-width="2.6"/>',
  'session-100':
    '<path d="M36 56 H45 L51 40 L59 71 L66 47 L72 56 H84" fill="none" stroke="currentColor" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/>',
  marathon: '<path d="M64 31 L43 58 H58 L54 79 L77 51 H62 Z"/>',
  'ultra-marathon':
    '<circle cx="60" cy="55" r="18" fill="none" stroke="currentColor" stroke-width="3.6"/><circle cx="60" cy="55" r="10.5" fill="none" stroke="currentColor" stroke-width="3"/><circle cx="60" cy="55" r="4"/><path d="M60 55 L73 43" stroke="currentColor" stroke-width="3.5" stroke-linecap="round"/>',
  'care-master':
    '<path d="M60 32 L64.5 46 L78.5 50.5 L64.5 55 L60 69 L55.5 55 L41.5 50.5 L55.5 46 Z"/><path d="M77 61 L79 66 L84 68 L79 70 L77 75 L75 70 L70 68 L75 66 Z"/>',
  'winter-warm':
    '<path d="M60 33 V77 M41 44 L79 66 M79 44 L41 66" stroke="currentColor" stroke-width="3.8" stroke-linecap="round"/><path d="M55 38 L60 43 L65 38 M55 72 L60 67 L65 72 M45 41 L46 47 L40 49 M75 69 L74 63 L80 61" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round"/>',
};

function buildTicks() {
  let out = '';
  for (let i = 0; i < 24; i += 1) {
    const a = (i / 24) * Math.PI * 2;
    const major = i % 6 === 0;
    const r1 = major ? 42.5 : 44;
    const r2 = 47.5;
    out += `<line x1="${(60 + Math.cos(a) * r1).toFixed(1)}" y1="${(60 + Math.sin(a) * r1).toFixed(1)}" x2="${(60 + Math.cos(a) * r2).toFixed(1)}" y2="${(60 + Math.sin(a) * r2).toFixed(1)}" stroke="#ffffff" stroke-opacity="${major ? 0.55 : 0.28}" stroke-width="${major ? 1.5 : 0.9}" stroke-linecap="round"/>`;
  }
  return out;
}

function buildSunburst(unlocked) {
  let out = '';
  const opacity = unlocked ? 0.14 : 0.06;
  for (let i = 0; i < 18; i += 1) {
    const a = (i / 18) * Math.PI * 2;
    const x2 = (60 + Math.cos(a) * 38).toFixed(1);
    const y2 = (60 + Math.sin(a) * 38).toFixed(1);
    out += `<line x1="60" y1="60" x2="${x2}" y2="${y2}" stroke="#ffffff" stroke-opacity="${opacity}" stroke-width="0.9"/>`;
  }
  return out;
}

function buildLaurel(color) {
  return `<g fill="none" stroke="${color}" stroke-width="2.1" stroke-linecap="round" opacity="0.88">
    <path d="M23 78 C15 65 15 47 25 34"/>
    <path d="M97 78 C105 65 105 47 95 34"/>
    <path d="M20 68 L14 64 M18 57 L12 54 M20 46 L15 42 M25 37 L22 31"/>
    <path d="M100 68 L106 64 M102 57 L108 54 M100 46 L105 42 M95 37 L98 31"/>
  </g>`;
}

export function getPaletteMeta(paletteKey) {
  return PALETTES[paletteKey] || PALETTES.gold;
}

export function createMedalSvg(badge, uidPrefix = 'm') {
  const pal = badge.unlocked ? getPaletteMeta(badge.palette) : PALETTES.locked;
  const activePal = getPaletteMeta(badge.palette);
  const shape = SHAPES[badge.shape] || SHAPES.ring;
  const uid = `${uidPrefix}-${badge.id}`;
  const rawEmblem = EMBLEMS[badge.id] || EMBLEMS['first-spark'];
  const shadowEmblem = rawEmblem.replaceAll('currentColor', 'rgba(0,0,0,0.46)');
  const brightEmblem = rawEmblem.replaceAll('currentColor', `url(#${uid}-emb)`);
  const stamp = badge.stamp || '';
  const progress = Math.max(0, Math.min(1, Number(badge.progress) || 0));
  const ringR = 56;
  const ringC = 2 * Math.PI * ringR;
  const ringDash = (ringC * progress).toFixed(1);

  return `<svg class="watch-medal-svg" viewBox="0 0 120 120" aria-hidden="true" focusable="false">
    <defs>
      <linearGradient id="${uid}-rim" x1="12%" y1="6%" x2="88%" y2="94%">
        <stop offset="0%" stop-color="${pal.rim[0]}"/>
        <stop offset="32%" stop-color="${pal.rim[1]}"/>
        <stop offset="68%" stop-color="${pal.rim[2]}"/>
        <stop offset="100%" stop-color="${pal.rim[3]}"/>
      </linearGradient>
      <linearGradient id="${uid}-bevel" x1="88%" y1="90%" x2="12%" y2="10%">
        <stop offset="0%" stop-color="${pal.rim[0]}" stop-opacity="0.85"/>
        <stop offset="50%" stop-color="${pal.rim[2]}" stop-opacity="0.92"/>
        <stop offset="100%" stop-color="${pal.rim[1]}" stop-opacity="0.72"/>
      </linearGradient>
      <radialGradient id="${uid}-face" cx="38%" cy="30%" r="72%">
        <stop offset="0%" stop-color="${pal.face[2]}"/>
        <stop offset="56%" stop-color="${pal.face[1]}"/>
        <stop offset="100%" stop-color="${pal.face[0]}"/>
      </radialGradient>
      <linearGradient id="${uid}-emb" x1="25%" y1="12%" x2="75%" y2="90%">
        <stop offset="0%" stop-color="${pal.emblem[0]}"/>
        <stop offset="100%" stop-color="${pal.emblem[1]}"/>
      </linearGradient>
      <linearGradient id="${uid}-sheen" x1="18%" y1="0%" x2="65%" y2="75%">
        <stop offset="0%" stop-color="#ffffff" stop-opacity="${badge.unlocked ? '0.42' : '0.16'}"/>
        <stop offset="48%" stop-color="#ffffff" stop-opacity="${badge.unlocked ? '0.09' : '0.03'}"/>
        <stop offset="100%" stop-color="#ffffff" stop-opacity="0"/>
      </linearGradient>
      <clipPath id="${uid}-inner-clip"><path d="${shape.inner}"/></clipPath>
    </defs>
    ${
      !badge.unlocked
        ? `<circle cx="60" cy="60" r="${ringR}" fill="none" stroke="rgba(148,163,184,0.16)" stroke-width="2.4"/>
           <circle cx="60" cy="60" r="${ringR}" fill="none" stroke="${activePal.ring}" stroke-opacity="0.78" stroke-width="2.6" stroke-linecap="round" stroke-dasharray="${ringDash} ${ringC.toFixed(1)}" transform="rotate(-90 60 60)"/>`
        : ''
    }
    <path d="${shape.outer}" fill="url(#${uid}-rim)" stroke="rgba(255,255,255,${badge.unlocked ? '0.42' : '0.16'})" stroke-width="0.9"/>
    <path d="${shape.bevel}" fill="url(#${uid}-bevel)"/>
    ${shape.facets ? `<path d="${shape.facets}" stroke="#ffffff" stroke-opacity="${badge.unlocked ? '0.32' : '0.12'}" stroke-width="0.9"/>` : ''}
    ${shape.ticks ? buildTicks() : ''}
    ${shape.laurel ? buildLaurel(pal.rim[0]) : ''}
    <path d="${shape.inner}" fill="url(#${uid}-face)" stroke="rgba(0,0,0,0.34)" stroke-width="1.2"/>
    <g clip-path="url(#${uid}-inner-clip)">
      ${buildSunburst(badge.unlocked)}
      <path d="M8 8 H112 V58 Q60 44 8 66 Z" fill="url(#${uid}-sheen)"/>
    </g>
    <g transform="translate(0 1.8)" fill="rgba(0,0,0,0.46)">${shadowEmblem}</g>
    <g fill="url(#${uid}-emb)">${brightEmblem}</g>
    ${
      stamp
        ? `<text x="60" y="92" text-anchor="middle" font-size="10.2" font-weight="800" letter-spacing="0.8" fill="${pal.emblem[0]}" fill-opacity="${badge.unlocked ? '0.94' : '0.6'}">${stamp}</text>`
        : ''
    }
  </svg>`;
}

export function attachMedalTilt(stageEl) {
  if (!stageEl || window.matchMedia?.('(prefers-reduced-motion: reduce)').matches) return;
  const reset = () => {
    stageEl.style.setProperty('--rx', '0deg');
    stageEl.style.setProperty('--ry', '0deg');
    stageEl.style.setProperty('--gx', '50%');
    stageEl.style.setProperty('--gy', '30%');
  };
  stageEl.addEventListener('pointermove', (event) => {
    const rect = stageEl.getBoundingClientRect();
    if (!rect.width || !rect.height) return;
    const x = (event.clientX - rect.left) / rect.width;
    const y = (event.clientY - rect.top) / rect.height;
    stageEl.style.setProperty('--ry', `${((x - 0.5) * 26).toFixed(1)}deg`);
    stageEl.style.setProperty('--rx', `${((0.5 - y) * 22).toFixed(1)}deg`);
    stageEl.style.setProperty('--gx', `${Math.round(x * 100)}%`);
    stageEl.style.setProperty('--gy', `${Math.round(y * 100)}%`);
  });
  stageEl.addEventListener('pointerleave', reset);
}
