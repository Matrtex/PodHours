// 首屏同步主题启动脚本：在样式绘制首帧前还原用户配色、深浅模式与冬季特效状态，杜绝黑闪白。

(() => {
  const THEME_KEY = 'podhours.web.theme';
  const AUTO_HOLIDAY_KEY = 'podhours.web.autoHoliday';
  const RESOLVED_HOLIDAY_KEY = 'podhours.web.resolvedHoliday';
  const MINIMAL_KEY = 'podhours.web.minimalEffects';
  const GLASS_OPACITY_KEY = 'podhours.web.glassOpacity';
  const SNOWFALL_KEY = 'podhours.web.winter.snowfall';
  const FROST_KEY = 'podhours.web.winter.frost';
  const SNOWCAP_KEY = 'podhours.web.winter.snowcap';

  const LIGHT_THEMES = new Set(['white', 'frost', 'sakura', 'lavender', 'mint']);
  const FESTIVAL_IDS = new Set([
    'christmas',
    'newyear',
    'orthodox',
    'spring',
    'valentine',
    'lantern',
    'stpatrick',
    'sakurafest',
    'easter',
    'musicday',
    'duanwu',
    'midautumn',
    'halloween',
    'thanksgiving',
    'eid',
  ]);
  const WINTRY_FESTIVALS = new Set(['christmas', 'newyear', 'orthodox']);
  const VALID_THEMES = new Set([
    'system',
    'white',
    'frost',
    'sakura',
    'lavender',
    'mint',
    'graphite',
    'ocean',
    'plum',
    'midnight',
    'forest',
    'amber',
    'rose',
    ...FESTIVAL_IDS,
  ]);
  const THEME_COLORS = {
    white: '#f4f8fb',
    frost: '#ebf3fb',
    sakura: '#fbf1f5',
    lavender: '#f4effa',
    mint: '#ecf6f2',
    graphite: '#0b0f14',
    ocean: '#08121a',
    plum: '#140e18',
    midnight: '#0b1024',
    forest: '#091511',
    amber: '#16100a',
    rose: '#190c14',
    christmas: '#07140e',
    spring: '#170609',
    lantern: '#110b1c',
    valentine: '#170811',
  };

  function readStorage(key) {
    try {
      return window.localStorage.getItem(key);
    } catch {
      return null;
    }
  }

  function readWinterFlag(key) {
    const stored = readStorage(key);
    if (stored === 'true' || stored === 'false') return stored === 'true';
    // 默认全部开启冬季特效，不受历史旧版总开关遗留状态影响。
    return true;
  }

  function detectFixedHoliday(now) {
    const month = now.getMonth() + 1;
    const day = now.getDate();
    if (month === 12 && day >= 24 && day <= 26) return 'christmas';
    if ((month === 12 && day === 31) || (month === 1 && day <= 2)) return 'newyear';
    if (month === 1 && (day === 6 || day === 7)) return 'orthodox';
    if ((month === 10 && day === 31) || (month === 11 && day === 1)) return 'halloween';
    if (month === 6 && day === 21) return 'musicday';
    if (month === 3 && day === 17) return 'stpatrick';
    if (month === 2 && day === 14) return 'valentine';
    if ((month === 3 && day >= 25) || (month === 4 && day <= 8)) return 'sakurafest';
    if (month === 4 && day === 22) return 'easter';
    return null;
  }

  const root = document.documentElement;
  const rawTheme = readStorage(THEME_KEY);
  const selectedTheme = VALID_THEMES.has(rawTheme) ? rawTheme : 'system';
  const rawAutoHoliday = readStorage(AUTO_HOLIDAY_KEY);
  const autoHoliday = rawAutoHoliday === null ? true : rawAutoHoliday === 'true';
  const prefersDark = Boolean(window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches);

  const now = new Date();
  const dayKey = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;

  let themeName = selectedTheme;
  if (selectedTheme === 'system') {
    let holiday = null;
    if (autoHoliday) {
      const cached = readStorage(RESOLVED_HOLIDAY_KEY);
      if (cached && cached.startsWith(`${dayKey}|`)) {
        const cachedId = cached.slice(dayKey.length + 1);
        holiday = FESTIVAL_IDS.has(cachedId) ? cachedId : null;
      } else {
        holiday = detectFixedHoliday(now);
      }
    }
    themeName = holiday || (prefersDark ? 'graphite' : 'white');
  }

  const isFest = FESTIVAL_IDS.has(themeName);
  const isWintry = !isFest || WINTRY_FESTIVALS.has(themeName);
  const minimalEffects = readStorage(MINIMAL_KEY) === 'true';

  root.dataset.theme = themeName;
  root.dataset.scheme = LIGHT_THEMES.has(themeName) ? 'light' : 'dark';
  root.dataset.festival = String(isFest);
  root.dataset.festivalNonwintry = String(isFest && !WINTRY_FESTIVALS.has(themeName));
  root.dataset.minimalEffects = String(minimalEffects);
  root.dataset.winterSnowfall = String(!minimalEffects && readWinterFlag(SNOWFALL_KEY) && isWintry);
  root.dataset.winterFrost = String(!minimalEffects && readWinterFlag(FROST_KEY) && isWintry);
  root.dataset.winterSnowcap = String(!minimalEffects && readWinterFlag(SNOWCAP_KEY) && isWintry);

  const rawGlass = Number(readStorage(GLASS_OPACITY_KEY));
  const glassPct = Number.isFinite(rawGlass) && rawGlass >= 0 && rawGlass <= 100 ? Math.round(rawGlass) : 55;
  const solidMix = glassPct < 55 ? `${(((55 - glassPct) / 55) * 82).toFixed(1)}%` : '0%';
  const keepMix = glassPct > 55 ? `${(100 - ((glassPct - 55) / 45) * 58).toFixed(1)}%` : '100%';
  const blurPx = `${Math.round(18 + (glassPct / 100) * 18)}px`;
  root.style.setProperty('--glass-solid-pct', solidMix);
  root.style.setProperty('--glass-keep-pct', keepMix);
  root.style.setProperty('--glass-blur-px', blurPx);

  const bg = THEME_COLORS[themeName];
  if (bg) {
    for (const meta of document.querySelectorAll('meta[name="theme-color"]')) {
      meta.content = bg;
    }
  }
})();
