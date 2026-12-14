// 24 枚 Apple Watch 精工质感聆听成就勋章评估、6 大系列筛选、珍藏翻转陈列台与趣味总结。

import { attachMedalTilt, createMedalSvg, getPaletteMeta } from './badge-medals.js';
import { element, find } from './elements.js';
import { formatNumber, t } from './locale.js';

export const BADGE_CATEGORIES = [
  { id: 'all', label: '全部分类' },
  { id: 'milestone', label: '里程碑' },
  { id: 'streak', label: '全勤' },
  { id: 'hearing', label: '护耳' },
  { id: 'rhythm', label: '节律' },
  { id: 'gear', label: '装备' },
  { id: 'explore', label: '探索' },
];

export function sumHours(hourlyTotals, hours) {
  return hours.reduce((acc, h) => acc + (hourlyTotals?.[h] || 0), 0);
}

function readToolActivityFlags() {
  let hasCare = false;
  let hasLab = false;
  try {
    hasCare = Number(localStorage.getItem('podhours.web.lastHeadphoneCare')) > 0;
    hasLab = localStorage.getItem('podhours.web.labUsed') === 'true';
  } catch {
    // 隐私模式忽略读取异常
  }
  const hasWinter =
    document.documentElement.dataset.winterSnowfall === 'true' ||
    document.documentElement.dataset.winterFrost === 'true' ||
    document.documentElement.dataset.winterSnowcap === 'true';
  return { hasCare, hasLab, hasWinter };
}

export function computeAchievements(report) {
  if (!report || !report.totalSeconds) return [];
  const totalHours = report.totalSeconds / 3600;
  const nightHours = sumHours(report.hourlyTotals, [22, 23, 0, 1, 2, 3, 4, 5]) / 3600;
  const morningHours = sumHours(report.hourlyTotals, [6, 7, 8, 9]) / 3600;
  const commuteHours = sumHours(report.hourlyTotals, [7, 8, 9, 17, 18, 19]) / 3600;
  const weekendSeconds = (report.weekdayTotals?.[0] || 0) + (report.weekdayTotals?.[6] || 0);
  const weekdaySeconds = Math.max(1, report.totalSeconds - weekendSeconds);
  const weekendBoost = weekendSeconds / 2 > (weekdaySeconds / 5) * 1.15 && report.activeDayCount >= 7;
  const activeDevices = (report.devices || []).filter((d) => d.totalSeconds > 60);
  const deviceCount = activeDevices.length;
  const topShare = activeDevices.length ? activeDevices[0].totalSeconds / Math.max(1, report.totalSeconds) : 0;
  const streakDays = report.longestStreak?.days || 0;
  const activeDays = report.activeDayCount || 0;
  const sessions = report.sessionCount || 0;
  const longestHours = (report.longestSessionSeconds || 0) / 3600;
  const longestDayHours = (report.longestDay?.seconds || 0) / 3600;
  const hasDb = Number.isFinite(report.avgDb) && (report.measuredSeconds || 0) > 0;
  const loudHours =
    Number.isFinite(report.ge80Percent) && report.measuredSeconds
      ? (report.measuredSeconds * (report.ge80Percent / 100)) / 3600
      : 0;
  const quietGuard = hasDb && report.avgDb < 72 && (report.ge80Percent || 0) < 5 && totalHours >= 5;
  const whisperZen = hasDb && report.avgDb < 65 && (report.measuredSeconds || 0) >= 5 * 3600;
  const weeklyBudgetHours = hasDb ? 40 * 2 ** ((80 - report.avgDb) / 3) : 40;
  const weeklyActualHours = ((report.dailyAvgSeconds || 0) * 7) / 3600;
  const whoLoadPct = hasDb
    ? Math.min(200, Math.round((weeklyActualHours / Math.max(0.5, weeklyBudgetHours)) * 100))
    : 100;
  const whoSafe = hasDb && totalHours >= 5 && whoLoadPct < 50;
  const loyalReady = topShare >= 0.75 && totalHours >= 10;
  const ultraReady = longestHours >= 5 || longestDayHours >= 8;
  const { hasCare, hasLab, hasWinter } = readToolActivityFlags();

  return [
    // 系列一：里程碑殿堂（六边形切面）
    {
      id: 'first-spark',
      category: 'milestone',
      shape: 'hexagon',
      palette: 'mint',
      stamp: '10H',
      name: '初声启程',
      desc: '累计有效聆听时长突破 10 小时，开启你的声音档案',
      progress: Math.min(1, totalHours / 10),
      detail: `${formatNumber(totalHours, { maximumFractionDigits: 1 })} / 10 h`,
      unlocked: totalHours >= 10,
    },
    {
      id: 'club-100',
      category: 'milestone',
      shape: 'hexagon',
      palette: 'glacier',
      stamp: '100H',
      name: '百小时俱乐部',
      desc: '累计有效聆听时长突破 100 小时',
      progress: Math.min(1, totalHours / 100),
      detail: `${formatNumber(totalHours, { maximumFractionDigits: 0 })} / 100 h`,
      unlocked: totalHours >= 100,
    },
    {
      id: 'master-500',
      category: 'milestone',
      shape: 'hexagon',
      palette: 'rose',
      stamp: '500H',
      name: '五百小时大师',
      desc: '累计有效聆听时长突破 500 小时',
      progress: Math.min(1, totalHours / 500),
      detail: `${formatNumber(totalHours, { maximumFractionDigits: 0 })} / 500 h`,
      unlocked: totalHours >= 500,
    },
    {
      id: 'hall-1000',
      category: 'milestone',
      shape: 'hexagon',
      palette: 'gold',
      stamp: '1000H',
      name: '千小时殿堂',
      desc: '累计有效聆听时长突破 1,000 小时',
      progress: Math.min(1, totalHours / 1000),
      detail: `${formatNumber(totalHours, { maximumFractionDigits: 0 })} / 1,000 h`,
      unlocked: totalHours >= 1000,
    },
    // 系列二：全勤与坚持（表圈圆章）
    {
      id: 'streak-7',
      category: 'streak',
      shape: 'ring',
      palette: 'emerald',
      stamp: '7D',
      name: '七日律动',
      desc: '最长连续打卡聆听达到 7 天及以上',
      progress: Math.min(1, streakDays / 7),
      detail: `${streakDays} / 7`,
      unlocked: streakDays >= 7,
    },
    {
      id: 'streak-14',
      category: 'streak',
      shape: 'ring',
      palette: 'cobalt',
      stamp: '14D',
      name: '全勤听友',
      desc: '最长连续打卡聆听达到 14 天及以上',
      progress: Math.min(1, streakDays / 14),
      detail: `${streakDays} / 14`,
      unlocked: streakDays >= 14,
    },
    {
      id: 'streak-30',
      category: 'streak',
      shape: 'ring',
      palette: 'amethyst',
      stamp: '30D',
      name: '满月长情',
      desc: '最长连续打卡聆听达到 30 天及以上',
      progress: Math.min(1, streakDays / 30),
      detail: `${streakDays} / 30`,
      unlocked: streakDays >= 30,
    },
    {
      id: 'active-100',
      category: 'streak',
      shape: 'ring',
      palette: 'gold',
      stamp: '100D',
      name: '百日相伴',
      desc: '报告中累计活跃聆听天数达到 100 天',
      progress: Math.min(1, activeDays / 100),
      detail: `${activeDays} / 100`,
      unlocked: activeDays >= 100,
    },
    // 系列三：护耳与声压（圆弧盾牌）
    {
      id: 'ear-guardian',
      category: 'hearing',
      shape: 'shield',
      palette: 'emerald',
      stamp: 'SAFE',
      name: '护耳卫士',
      desc: '平均音量低于 72 dB 且 ≥80 dB 高音量占比不到 5%',
      progress: quietGuard ? 1 : Math.min(0.92, (totalHours / 5) * 0.5 + (hasDb && report.avgDb < 75 ? 0.42 : 0.1)),
      detail: hasDb ? `${formatNumber(report.avgDb, { maximumFractionDigits: 1 })} dB` : '—',
      unlocked: quietGuard,
    },
    {
      id: 'whisper-zen',
      category: 'hearing',
      shape: 'shield',
      palette: 'mint',
      stamp: 'ZEN',
      name: '轻声禅意',
      desc: '平均音量保持在 65 dB 以下且实测累计超过 5 小时',
      progress: whisperZen
        ? 1
        : hasDb
          ? Math.min(0.9, Math.max(0.1, (75 - report.avgDb) / 10) * Math.min(1, totalHours / 5))
          : 0,
      detail: hasDb ? `${formatNumber(report.avgDb, { maximumFractionDigits: 1 })} dB` : '—',
      unlocked: whisperZen,
    },
    {
      id: 'who-safe',
      category: 'hearing',
      shape: 'shield',
      palette: 'glacier',
      stamp: 'WHO',
      name: 'WHO 安全模范',
      desc: '基于 WHO 80 dB / 40h 模型的平均周暴露负荷低于 50%',
      progress: whoSafe ? 1 : hasDb ? Math.max(0.15, Math.min(0.92, (100 - whoLoadPct) / 60)) : 0,
      detail: hasDb ? `${whoLoadPct}%` : '—',
      unlocked: whoSafe,
    },
    {
      id: 'bass-thunder',
      category: 'hearing',
      shape: 'shield',
      palette: 'crimson',
      stamp: '80+dB',
      name: '澎湃声浪',
      desc: '累计 ≥80 dB 高音量播放达到 5 小时（记得适时降音量哦）',
      progress: Math.min(1, loudHours / 5),
      detail: `${formatNumber(loudHours, { maximumFractionDigits: 1 })} / 5 h`,
      unlocked: loudHours >= 5,
    },
    // 系列四：昼夜与节律（表圈圆章）
    {
      id: 'early-bird',
      category: 'rhythm',
      shape: 'ring',
      palette: 'amber',
      stamp: 'AM',
      name: '清晨醒耳派',
      desc: '在早间 06:00 至 09:00 累计聆听达到 5 小时',
      progress: Math.min(1, morningHours / 5),
      detail: `${formatNumber(morningHours, { maximumFractionDigits: 1 })} / 5 h`,
      unlocked: morningHours >= 5,
    },
    {
      id: 'commute-pro',
      category: 'rhythm',
      shape: 'ring',
      palette: 'cobalt',
      stamp: 'RUSH',
      name: '通勤节奏师',
      desc: '早晚通勤时段（07:00–09:00 与 17:00–19:00）累计达到 15 小时',
      progress: Math.min(1, commuteHours / 15),
      detail: `${formatNumber(commuteHours, { maximumFractionDigits: 1 })} / 15 h`,
      unlocked: commuteHours >= 15,
    },
    {
      id: 'night-owl',
      category: 'rhythm',
      shape: 'ring',
      palette: 'amethyst',
      stamp: 'LATE',
      name: '深夜电台主',
      desc: '在 22:00 至凌晨 05:00 累计聆听达到 10 小时',
      progress: Math.min(1, nightHours / 10),
      detail: `${formatNumber(nightHours, { maximumFractionDigits: 1 })} / 10 h`,
      unlocked: nightHours >= 10,
    },
    {
      id: 'weekend-hifi',
      category: 'rhythm',
      shape: 'ring',
      palette: 'rose',
      stamp: 'WKND',
      name: '周末发烧友',
      desc: '周末日均聆听时长比工作日高出 15% 以上',
      progress: weekendBoost ? 1 : 0.45,
      detail: weekendBoost ? t('已达成') : t('差一点'),
      unlocked: weekendBoost,
    },
    // 系列五：装备与发烧（八角切面）
    {
      id: 'loyal-pair',
      category: 'gear',
      shape: 'octagon',
      palette: 'obsidian',
      stamp: 'MAIN',
      name: '本命主力机',
      desc: '单一主力耳机占总聆听时长 75% 以上且累计超过 10 小时',
      progress: loyalReady ? 1 : Math.min(0.92, (topShare / 0.75) * Math.min(1, totalHours / 10)),
      detail: `${Math.round(topShare * 100)}%`,
      unlocked: loyalReady,
    },
    {
      id: 'multi-rig',
      category: 'gear',
      shape: 'octagon',
      palette: 'glacier',
      stamp: '3 RIG',
      name: '多修玩家',
      desc: '报告中至少累计使用 3 款不同的耳机或音频设备',
      progress: Math.min(1, deviceCount / 3),
      detail: `${deviceCount} / 3`,
      unlocked: deviceCount >= 3,
    },
    {
      id: 'gear-collector',
      category: 'gear',
      shape: 'octagon',
      palette: 'gold',
      stamp: '5 RIG',
      name: '耳机收藏家',
      desc: '报告中累计体验 5 款及以上不同的音频设备',
      progress: Math.min(1, deviceCount / 5),
      detail: `${deviceCount} / 5`,
      unlocked: deviceCount >= 5,
    },
    {
      id: 'session-100',
      category: 'gear',
      shape: 'octagon',
      palette: 'emerald',
      stamp: '100×',
      name: '百次佩戴',
      desc: '累计有效佩戴次数达到 100 次及以上',
      progress: Math.min(1, sessions / 100),
      detail: `${formatNumber(sessions)} / 100`,
      unlocked: sessions >= 100,
    },
    // 系列六：极限与探索（桂冠圆章）
    {
      id: 'marathon',
      category: 'explore',
      shape: 'crest',
      palette: 'amber',
      stamp: '3H+',
      name: '马拉松听众',
      desc: '单次连续佩戴聆听最长达到 3 小时',
      progress: Math.min(1, longestHours / 3),
      detail: `${formatNumber(longestHours, { maximumFractionDigits: 1 })} / 3 h`,
      unlocked: longestHours >= 3,
    },
    {
      id: 'ultra-marathon',
      category: 'explore',
      shape: 'crest',
      palette: 'obsidian',
      stamp: 'ULTRA',
      name: '深潜沉浸者',
      desc: '单次连续佩戴突破 5 小时，或单日累计聆听突破 8 小时',
      progress: Math.min(1, Math.max(longestHours / 5, longestDayHours / 8)),
      detail: `${formatNumber(Math.max(longestHours, longestDayHours), { maximumFractionDigits: 1 })} h`,
      unlocked: ultraReady,
    },
    {
      id: 'care-master',
      category: 'explore',
      shape: 'crest',
      palette: 'mint',
      stamp: 'LAB',
      name: '设备管家',
      desc: '在耳机工具完成一次除尘护理打卡或听音实验',
      progress: hasCare || hasLab ? 1 : 0,
      detail: hasCare || hasLab ? t('已完成') : t('待体验'),
      unlocked: hasCare || hasLab,
    },
    {
      id: 'winter-warm',
      category: 'explore',
      shape: 'crest',
      palette: 'glacier',
      stamp: 'SNOW',
      name: '冬夜暖耳',
      desc: '开启任意冬日氛围特效并细读你的聆听报告',
      progress: hasWinter ? 1 : 0,
      detail: hasWinter ? t('氛围满格') : t('去配色开启'),
      unlocked: hasWinter,
    },
  ];
}

export function buildFunSummary(report) {
  if (!report || !report.totalSeconds) return null;
  const hours = report.totalSeconds / 3600;
  const albums = Math.max(1, Math.round(report.totalSeconds / 60 / 45));
  const flights = (hours / 14).toFixed(1);
  const concerts = Math.max(1, Math.round(report.totalSeconds / 60 / 90));
  const charges = Math.max(1, Math.round(hours / 5));
  const achievements = computeAchievements(report);
  const unlocked = achievements.filter((item) => item.unlocked);
  const quote =
    hours >= 100
      ? t('累计听了 {albums} 张专辑，相当于绕飞跨洋航线 {flights} 趟', {
          albums: formatNumber(albums),
          flights,
        })
      : t('已循环约 {albums} 张黑胶专辑 · 解锁 {count} 枚聆听勋章', {
          albums: formatNumber(albums),
          count: unlocked.length,
        });
  return {
    albums,
    flights,
    concerts,
    charges,
    unlockedCount: unlocked.length,
    totalBadges: achievements.length,
    quote,
  };
}

function renderCategoryBar(report, filterState) {
  const bar = find('badges-categories');
  if (!bar) return;
  const currentCat = filterState.category || 'all';
  bar.replaceChildren(
    ...BADGE_CATEGORIES.map((cat) => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'badge-cat-pill';
      btn.dataset.badgeCategory = cat.id;
      btn.setAttribute('aria-pressed', String(currentCat === cat.id));
      btn.textContent = t(cat.label);
      btn.addEventListener('click', () => {
        filterState.category = cat.id;
        renderBadges(report, filterState);
      });
      return btn;
    })
  );
}

function renderSelectedShowcase(detailNode, badge) {
  if (!detailNode) return;
  if (!badge) {
    detailNode.hidden = true;
    detailNode.replaceChildren();
    return;
  }
  const pal = getPaletteMeta(badge.palette);
  const catLabel = BADGE_CATEGORIES.find((c) => c.id === badge.category)?.label || '全部分类';
  detailNode.hidden = false;
  detailNode.style.setProperty('--medal-glow', badge.unlocked ? pal.glow : 'rgba(148,163,184,0.18)');
  detailNode.style.setProperty('--medal-ring', pal.ring);

  const stage = document.createElement('button');
  stage.type = 'button';
  stage.className = `medal-showcase-stage ${badge.unlocked ? 'is-unlocked' : 'is-locked'}`;
  stage.setAttribute('aria-label', t('点击翻转奖章查看背面刻字'));

  const inner = element('span', undefined, 'medal-flip-inner');
  const front = element('span', undefined, 'medal-face medal-face-front');
  front.innerHTML = createMedalSvg(badge, 'show');
  const sheen = element('span', undefined, 'medal-specular-spot');
  front.append(sheen);

  const back = element('span', undefined, 'medal-face medal-face-back');
  back.append(
    element('span', 'PODHOURS AWARD', 'medal-back-kicker'),
    element('strong', t(badge.name), 'medal-back-title'),
    element('span', badge.detail, 'medal-back-value'),
    element('small', badge.unlocked ? t('已点亮珍藏') : t('继续聆听解锁'), 'medal-back-status')
  );

  inner.append(front, back);
  stage.append(inner);
  attachMedalTilt(stage);
  stage.addEventListener('click', () => {
    stage.classList.toggle('is-flipped');
  });

  const info = element('div', undefined, 'medal-showcase-info');
  const tags = element('div', undefined, 'medal-showcase-tags');
  tags.append(
    element('span', t(catLabel), 'medal-tag'),
    element('span', t(pal.label), 'medal-tag is-finish'),
    element('span', badge.unlocked ? t('已解锁') : t('待解锁'), `medal-tag ${badge.unlocked ? 'is-earned' : ''}`)
  );
  const title = element('h4', t(badge.name), 'medal-showcase-title');
  const desc = element('p', t(badge.desc), 'medal-showcase-desc');
  const meta = element('div', undefined, 'medal-showcase-progress');
  const bar = element('span', undefined, 'badge-progress-track');
  const fill = element('span', undefined, 'badge-progress-fill');
  fill.style.width = `${Math.round(badge.progress * 100)}%`;
  bar.append(fill);
  const progressLine = element('div', undefined, 'medal-showcase-progress-head');
  progressLine.append(
    element('span', badge.detail, 'badge-detail-text'),
    element('span', `${Math.round(badge.progress * 100)}%`, 'badge-detail-pct')
  );
  const flipHint = element('small', t('点击左侧奖章可 3D 翻转查看背面金属刻字'), 'medal-flip-hint');
  meta.append(progressLine, bar);
  info.append(tags, title, desc, meta, flipHint);

  detailNode.replaceChildren(stage, info);
}

export function renderBadges(report, filterState) {
  const list = find('badges-grid');
  const summaryNode = find('badges-summary');
  const detailNode = find('badge-selected-detail');
  if (!list || !summaryNode) return;

  const all = computeAchievements(report);
  const unlockedCount = all.filter((item) => item.unlocked).length;
  summaryNode.textContent = t('已解锁 {unlocked} / {total} 枚', {
    unlocked: formatNumber(unlockedCount),
    total: formatNumber(all.length),
  });

  renderCategoryBar(report, filterState);

  const category = filterState.category || 'all';
  const visible = all.filter((item) => {
    if (filterState.mode === 'unlocked' && !item.unlocked) return false;
    if (filterState.mode === 'locked' && item.unlocked) return false;
    if (category !== 'all' && item.category !== category) return false;
    return true;
  });

  if (!visible.length) {
    list.replaceChildren(element('p', t('当前筛选下没有徽章。'), 'muted'));
    renderSelectedShowcase(detailNode, null);
    return;
  }

  const selectedBadge = all.find((item) => item.id === filterState.selectedId) || null;
  renderSelectedShowcase(detailNode, selectedBadge);

  list.replaceChildren(
    ...visible.map((badge) => {
      const pal = getPaletteMeta(badge.palette);
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = `badge-card ${badge.unlocked ? 'is-unlocked' : 'is-locked'}`;
      if (filterState.selectedId === badge.id) btn.classList.add('is-selected');
      btn.setAttribute('aria-pressed', String(filterState.selectedId === badge.id));
      btn.style.setProperty('--medal-glow', badge.unlocked ? pal.glow : 'rgba(148,163,184,0.14)');
      btn.style.setProperty('--medal-ring', pal.ring);

      const medalWrap = element('span', undefined, 'badge-medal-wrap');
      medalWrap.innerHTML = createMedalSvg(badge, 'grid');
      const name = element('strong', t(badge.name), 'badge-name');
      const progressText = element('small', badge.detail, 'badge-detail-text');
      const bar = element('span', undefined, 'badge-progress-track');
      const fill = element('span', undefined, 'badge-progress-fill');
      fill.style.width = `${Math.round(badge.progress * 100)}%`;
      bar.append(fill);

      btn.append(medalWrap, name, progressText, bar);
      btn.addEventListener('click', () => {
        navigator.vibrate?.(10);
        filterState.selectedId = filterState.selectedId === badge.id ? null : badge.id;
        renderBadges(report, filterState);
      });
      return btn;
    })
  );
}
