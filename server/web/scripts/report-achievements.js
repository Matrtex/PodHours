// 12 枚全彩聆听成就勋章评估与趣味总结统计。

import { element, find } from './elements.js';
import { formatNumber, t } from './locale.js';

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
  const weekendSeconds = (report.weekdayTotals?.[0] || 0) + (report.weekdayTotals?.[6] || 0);
  const weekdaySeconds = Math.max(1, report.totalSeconds - weekendSeconds);
  const weekendBoost = weekendSeconds / 2 > (weekdaySeconds / 5) * 1.15 && report.activeDayCount >= 7;
  const deviceCount = (report.devices || []).filter((d) => d.totalSeconds > 60).length;
  const streakDays = report.longestStreak?.days || 0;
  const longestHours = (report.longestSessionSeconds || 0) / 3600;
  const loudHours =
    Number.isFinite(report.ge80Percent) && report.measuredSeconds
      ? (report.measuredSeconds * (report.ge80Percent / 100)) / 3600
      : 0;
  const quietGuard =
    Number.isFinite(report.avgDb) && report.avgDb < 72 && (report.ge80Percent || 0) < 5 && totalHours >= 5;
  const { hasCare, hasLab, hasWinter } = readToolActivityFlags();

  return [
    {
      id: 'night-owl',
      icon: '🌙',
      name: '深夜电台主',
      desc: '在 22:00 至凌晨 05:00 累计聆听达到 10 小时',
      progress: Math.min(1, nightHours / 10),
      detail: `${formatNumber(nightHours, { maximumFractionDigits: 1 })} / 10 h`,
      unlocked: nightHours >= 10,
    },
    {
      id: 'ear-guardian',
      icon: '🛡️',
      name: '护耳卫士',
      desc: '平均音量低于 72 dB 且 ≥80 dB 高音量占比不到 5%',
      progress: quietGuard
        ? 1
        : Math.min(0.92, (totalHours / 5) * 0.5 + (Number.isFinite(report.avgDb) && report.avgDb < 75 ? 0.42 : 0.1)),
      detail: Number.isFinite(report.avgDb) ? `${formatNumber(report.avgDb, { maximumFractionDigits: 1 })} dB` : '—',
      unlocked: quietGuard,
    },
    {
      id: 'multi-rig',
      icon: '🎧',
      name: '多修玩家',
      desc: '报告中至少累计使用 3 款不同的耳机或音频设备',
      progress: Math.min(1, deviceCount / 3),
      detail: `${deviceCount} / 3`,
      unlocked: deviceCount >= 3,
    },
    {
      id: 'streak-14',
      icon: '📆',
      name: '全勤听友',
      desc: '最长连续打卡聆听达到 14 天及以上',
      progress: Math.min(1, streakDays / 14),
      detail: `${streakDays} / 14`,
      unlocked: streakDays >= 14,
    },
    {
      id: 'club-100',
      icon: '🏔️',
      name: '百小时俱乐部',
      desc: '累计有效聆听时长突破 100 小时',
      progress: Math.min(1, totalHours / 100),
      detail: `${formatNumber(totalHours, { maximumFractionDigits: 0 })} / 100 h`,
      unlocked: totalHours >= 100,
    },
    {
      id: 'hall-1000',
      icon: '👑',
      name: '千小时殿堂',
      desc: '累计有效聆听时长突破 1,000 小时',
      progress: Math.min(1, totalHours / 1000),
      detail: `${formatNumber(totalHours, { maximumFractionDigits: 0 })} / 1,000 h`,
      unlocked: totalHours >= 1000,
    },
    {
      id: 'marathon',
      icon: '⚡',
      name: '马拉松听众',
      desc: '单次连续佩戴聆听最长达到 3 小时',
      progress: Math.min(1, longestHours / 3),
      detail: `${formatNumber(longestHours, { maximumFractionDigits: 1 })} / 3 h`,
      unlocked: longestHours >= 3,
    },
    {
      id: 'weekend-hifi',
      icon: '☕',
      name: '周末发烧友',
      desc: '周末日均聆听时长比工作日高出 15% 以上',
      progress: weekendBoost ? 1 : 0.45,
      detail: weekendBoost ? t('已达成') : t('差一点'),
      unlocked: weekendBoost,
    },
    {
      id: 'early-bird',
      icon: '🎵',
      name: '清晨醒耳派',
      desc: '在早间 06:00 至 09:00 累计聆听达到 5 小时',
      progress: Math.min(1, morningHours / 5),
      detail: `${formatNumber(morningHours, { maximumFractionDigits: 1 })} / 5 h`,
      unlocked: morningHours >= 5,
    },
    {
      id: 'bass-thunder',
      icon: '🔥',
      name: '澎湃声浪',
      desc: '累计 ≥80 dB 高音量播放达到 5 小时（记得适时降音量哦）',
      progress: Math.min(1, loudHours / 5),
      detail: `${formatNumber(loudHours, { maximumFractionDigits: 1 })} / 5 h`,
      unlocked: loudHours >= 5,
    },
    {
      id: 'care-master',
      icon: '✨',
      name: '设备管家',
      desc: '在耳机工具完成一次除尘护理打卡或听音实验',
      progress: hasCare || hasLab ? 1 : 0,
      detail: hasCare || hasLab ? t('已完成') : t('待体验'),
      unlocked: hasCare || hasLab,
    },
    {
      id: 'winter-warm',
      icon: '❄️',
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

  const visible = all.filter((item) => {
    if (filterState.mode === 'unlocked') return item.unlocked;
    if (filterState.mode === 'locked') return !item.unlocked;
    return true;
  });

  if (!visible.length) {
    list.replaceChildren(element('p', t('当前筛选下没有徽章。'), 'muted'));
    if (detailNode) detailNode.hidden = true;
    return;
  }

  list.replaceChildren(
    ...visible.map((badge) => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = `badge-card ${badge.unlocked ? 'is-unlocked' : 'is-locked'}`;
      if (filterState.selectedId === badge.id) btn.classList.add('is-selected');
      btn.setAttribute('aria-pressed', String(filterState.selectedId === badge.id));

      const icon = element('span', badge.icon, 'badge-icon');
      icon.setAttribute('aria-hidden', 'true');
      const name = element('strong', t(badge.name), 'badge-name');
      const progressText = element('small', badge.detail, 'badge-detail-text');
      const bar = element('span', undefined, 'badge-progress-track');
      const fill = element('span', undefined, 'badge-progress-fill');
      fill.style.width = `${Math.round(badge.progress * 100)}%`;
      bar.append(fill);

      btn.append(icon, name, progressText, bar);
      btn.addEventListener('click', () => {
        navigator.vibrate?.(10);
        filterState.selectedId = filterState.selectedId === badge.id ? null : badge.id;
        renderBadges(report, filterState);
        if (detailNode && filterState.selectedId) {
          detailNode.hidden = false;
          detailNode.textContent = `${badge.icon} ${t(badge.name)} · ${t(badge.desc)}（${badge.detail}）`;
        } else if (detailNode) {
          detailNode.hidden = true;
        }
      });
      return btn;
    })
  );
}
