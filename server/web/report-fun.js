import { element, find } from './elements.js';
import { formatDuration as duration, formatNumber, locale, localeEvent, t } from './locale.js';

const badgesFilterState = { mode: 'all', selectedId: null };
let activeReportTab = 'overview';
let compareDirty = false;
let latestReport = null;
let latestAliases = new Map();
let requestCompareFn = null;
let pkTimer = null;

function isCompareEligible(report = latestReport) {
  return Boolean(report && (report.devices || []).filter((d) => d.totalSeconds > 0).length >= 2);
}

function dispatchCompareIfNeeded() {
  const pkFirst = find('pk-first');
  const pkSecond = find('pk-second');
  const pkResults = find('pk-results');
  const pkVerdict = find('pk-verdict');
  if (activeReportTab !== 'compare' || !requestCompareFn || !isCompareEligible()) return;
  if (!pkFirst?.value || !pkSecond?.value || pkFirst.value === pkSecond.value) return;
  if (!compareDirty && pkResults?.children.length) return;
  compareDirty = false;
  if (pkVerdict) pkVerdict.hidden = true;
  pkResults?.replaceChildren(element('p', t('正在对比分析两副耳机数据…'), 'muted'));
  requestCompareFn(pkFirst.value, pkSecond.value);
}

export function setReportTab(tabId) {
  const validTabs = new Set(['overview', 'habits', 'fun', 'compare']);
  const next = validTabs.has(tabId) ? tabId : 'overview';
  activeReportTab = next;
  for (const btn of document.querySelectorAll('#report-tabs [data-report-tab]')) {
    btn.setAttribute('aria-selected', String(btn.dataset.reportTab === next));
  }
  for (const panel of document.querySelectorAll('.report-tab-panel[data-report-panel]')) {
    panel.hidden = panel.dataset.reportPanel !== next;
  }
  if (next === 'habits' && latestReport) {
    renderHourlyRadar(latestReport);
  } else if (next === 'compare') {
    dispatchCompareIfNeeded();
  }
}

export function clearReportFun() {
  clearTimeout(pkTimer);
  pkTimer = null;
  latestReport = null;
  latestAliases = new Map();
  compareDirty = false;
  badgesFilterState.mode = 'all';
  badgesFilterState.selectedId = null;

  const badgeButtons = [...document.querySelectorAll('[data-badge-filter]')];
  for (const btn of badgeButtons) {
    btn.setAttribute('aria-pressed', String(btn.dataset.badgeFilter === 'all'));
  }

  for (const id of ['timemachine-grid', 'badges-grid', 'pk-results', 'pk-first', 'pk-second']) {
    find(id)?.replaceChildren();
  }
  for (const id of ['timemachine-quote', 'badges-summary', 'report-who-hint']) {
    const node = find(id);
    if (node) node.textContent = '';
  }
  const whoPct = find('report-who-pct');
  if (whoPct) whoPct.textContent = '–';
  const whoFill = find('report-who-fill');
  if (whoFill) {
    whoFill.style.width = '0%';
    whoFill.className = 'who-safety-fill is-safe';
  }
  const badgeDetail = find('badge-selected-detail');
  if (badgeDetail) {
    badgeDetail.textContent = '';
    badgeDetail.hidden = true;
  }
  const pkVerdict = find('pk-verdict');
  if (pkVerdict) {
    pkVerdict.textContent = '';
    pkVerdict.hidden = true;
  }
  setReportTab('overview');
}

function sumHours(hourlyTotals, hours) {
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
  const hasWinter = document.documentElement.dataset.winterSnowfall === 'true'
    || document.documentElement.dataset.winterFrost === 'true'
    || document.documentElement.dataset.winterSnowcap === 'true';
  return { hasCare, hasLab, hasWinter };
}

export function computeAchievements(report) {
  if (!report || !report.totalSeconds) return [];
  const totalHours = report.totalSeconds / 3600;
  const nightHours = sumHours(report.hourlyTotals, [22, 23, 0, 1, 2, 3, 4, 5]) / 3600;
  const morningHours = sumHours(report.hourlyTotals, [6, 7, 8, 9]) / 3600;
  const weekendSeconds = (report.weekdayTotals?.[0] || 0) + (report.weekdayTotals?.[6] || 0);
  const weekdaySeconds = Math.max(1, report.totalSeconds - weekendSeconds);
  const weekendBoost = (weekendSeconds / 2) > (weekdaySeconds / 5) * 1.15 && report.activeDayCount >= 7;
  const deviceCount = (report.devices || []).filter((d) => d.totalSeconds > 60).length;
  const streakDays = report.longestStreak?.days || 0;
  const longestHours = (report.longestSessionSeconds || 0) / 3600;
  const loudHours = Number.isFinite(report.ge80Percent) && report.measuredSeconds
    ? (report.measuredSeconds * (report.ge80Percent / 100)) / 3600
    : 0;
  const quietGuard = Number.isFinite(report.avgDb) && report.avgDb < 72 && (report.ge80Percent || 0) < 5 && totalHours >= 5;
  const { hasCare, hasLab, hasWinter } = readToolActivityFlags();

  const definitions = [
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
      progress: quietGuard ? 1 : Math.min(0.92, totalHours / 5 * 0.5 + (Number.isFinite(report.avgDb) && report.avgDb < 75 ? 0.42 : 0.1)),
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
      progress: (hasCare || hasLab) ? 1 : 0,
      detail: (hasCare || hasLab) ? t('已完成') : t('待体验'),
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
  return definitions;
}

export function buildFunSummary(report) {
  if (!report || !report.totalSeconds) return null;
  const hours = report.totalSeconds / 3600;
  const albums = Math.max(1, Math.round((report.totalSeconds / 60) / 45));
  const flights = (hours / 14).toFixed(1);
  const concerts = Math.max(1, Math.round((report.totalSeconds / 60) / 90));
  const charges = Math.max(1, Math.round(hours / 5));
  const achievements = computeAchievements(report);
  const unlocked = achievements.filter((item) => item.unlocked);
  const quote = hours >= 100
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

function renderTimeMachine(report) {
  const grid = find('timemachine-grid');
  const quoteNode = find('timemachine-quote');
  if (!grid || !quoteNode) return;
  const totalMinutes = report.totalSeconds / 60;
  const hours = report.totalSeconds / 3600;
  const albums = Math.round(totalMinutes / 45);
  const flights = hours / 14;
  const lotr = hours / 11.4;
  const charges = Math.round(hours / 5);
  const kwh = (charges * 0.45 / 1000).toFixed(2);
  const concerts = Math.round(totalMinutes / 90);
  const continuousDays = (hours / 24).toFixed(1);

  const cards = [
    { icon: '💿', value: formatNumber(albums), label: '张完整黑胶专辑', sub: '按每张 45 分钟换算' },
    { icon: '✈️', value: formatNumber(flights, { minimumFractionDigits: 1, maximumFractionDigits: 1 }), label: '趟北京飞纽约航程', sub: '按单程 14 小时飞行估算' },
    { icon: '🎬', value: formatNumber(lotr, { minimumFractionDigits: 1, maximumFractionDigits: 1 }), label: '遍《指环王》三部曲', sub: '按加长版 11.4 小时计' },
    { icon: '🔋', value: formatNumber(charges), label: '轮 AirPods 满电续航', sub: `约合耗电 ${kwh} 度` },
    { icon: '🎹', value: formatNumber(concerts), label: '场现场音乐会', sub: '按标准 90 分钟一场计' },
    { icon: '🌍', value: `${continuousDays} d`, label: '昼夜不眠连播天数', sub: '全天候沉浸折算' },
  ];

  grid.replaceChildren(...cards.map((item) => {
    const card = element('div', undefined, 'timemachine-item');
    const icon = element('span', item.icon, 'timemachine-icon');
    icon.setAttribute('aria-hidden', 'true');
    const strong = element('strong', item.value, 'timemachine-value');
    const title = element('span', t(item.label), 'timemachine-label');
    const sub = element('small', item.sub.startsWith('约合耗电') ? t('约合耗电 {value} 度', { value: kwh }) : t(item.sub), 'timemachine-sub');
    card.append(icon, strong, title, sub);
    return card;
  }));

  const summary = buildFunSummary(report);
  quoteNode.textContent = summary ? summary.quote : '';

  // WHO 周暴露参考负荷计算（以 80 dB = 40 h/wk 为基准）
  const whoPctNode = find('report-who-pct');
  const whoFillNode = find('report-who-fill');
  const whoHintNode = find('report-who-hint');
  if (whoPctNode && whoFillNode && whoHintNode) {
    const avgDb = Number.isFinite(report.avgDb) ? report.avgDb : 65;
    const weeklyBudgetHours = 40 * (2 ** ((80 - avgDb) / 3));
    const weeklyActualHours = (report.dailyAvgSeconds * 7) / 3600;
    const loadPct = Math.min(100, Math.round((weeklyActualHours / Math.max(0.5, weeklyBudgetHours)) * 100));
    whoPctNode.textContent = `${loadPct}%`;
    whoFillNode.style.width = `${Math.max(4, loadPct)}%`;
    whoFillNode.className = `who-safety-fill ${loadPct >= 85 ? 'is-danger' : loadPct >= 55 ? 'is-warn' : 'is-safe'}`;
    whoHintNode.textContent = loadPct >= 85
      ? t('本周或当前周期暴露负荷偏高，建议适度降低音量。')
      : t('基于 WHO 模型的平均声暴露负荷处于安全范围。');
  }
}

function renderHourlyRadar(report) {
  const canvas = find('hour-radar-canvas');
  const peakNode = find('hour-peak-summary');
  if (!canvas || !peakNode) return;

  const ctx = canvas.getContext('2d');
  if (!ctx) return;
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const size = 148;
  canvas.width = size * dpr;
  canvas.height = size * dpr;
  ctx.scale(dpr, dpr);
  ctx.clearRect(0, 0, size, size);

  const hourly = report.hourlyTotals || {};
  const values = Array.from({ length: 24 }, (_, h) => hourly[h] || 0);
  const peak = Math.max(1, ...values);
  const accent = getComputedStyle(document.documentElement).getPropertyValue('--accent').trim() || '#7ce8d3';
  const mutedLine = 'rgba(148, 163, 184, 0.25)';

  const cx = size / 2;
  const cy = size / 2;
  const baseR = 38;
  let bestHour = 0;
  for (let h = 0; h < 24; h += 1) {
    if (values[h] > values[bestHour]) bestHour = h;
    const frac = values[h] / peak;
    const angle = (h / 24) * Math.PI * 2 - Math.PI / 2;
    for (let tier = 0; tier < 3; tier += 1) {
      const r = baseR + tier * 10.5;
      const x = cx + Math.cos(angle) * r;
      const y = cy + Math.sin(angle) * r;
      const lit = frac > tier / 3;
      const radius = lit ? (2.2 + frac * 1.9) : 1.7;
      ctx.beginPath();
      ctx.arc(x, y, radius, 0, Math.PI * 2);
      ctx.fillStyle = lit ? accent : mutedLine;
      ctx.globalAlpha = lit ? (0.42 + 0.58 * frac) : 0.7;
      ctx.fill();
    }
  }
  ctx.globalAlpha = 1;
  ctx.fillStyle = accent;
  ctx.font = '700 13px system-ui, sans-serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(`${String(bestHour).padStart(2, '0')}:00`, cx, cy);

  const nextHour = (bestHour + 1) % 24;
  const share = report.totalSeconds ? Math.round((values[bestHour] / report.totalSeconds) * 100) : 0;
  peakNode.textContent = t('黄金时段：{start}–{end}（占比 {share}%）', {
    start: `${String(bestHour).padStart(2, '0')}:00`,
    end: `${String(nextHour).padStart(2, '0')}:00`,
    share,
  });
}

function renderBadges(report) {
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
    if (badgesFilterState.mode === 'unlocked') return item.unlocked;
    if (badgesFilterState.mode === 'locked') return !item.unlocked;
    return true;
  });

  if (!visible.length) {
    list.replaceChildren(element('p', t('当前筛选下没有徽章。'), 'muted'));
    if (detailNode) detailNode.hidden = true;
    return;
  }

  list.replaceChildren(...visible.map((badge) => {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = `badge-card ${badge.unlocked ? 'is-unlocked' : 'is-locked'}`;
    if (badgesFilterState.selectedId === badge.id) btn.classList.add('is-selected');
    btn.setAttribute('aria-pressed', String(badgesFilterState.selectedId === badge.id));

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
      badgesFilterState.selectedId = badgesFilterState.selectedId === badge.id ? null : badge.id;
      renderBadges(report);
      if (detailNode && badgesFilterState.selectedId) {
        detailNode.hidden = false;
        detailNode.textContent = `${badge.icon} ${t(badge.name)} · ${t(badge.desc)}（${badge.detail}）`;
      } else if (detailNode) {
        detailNode.hidden = true;
      }
    });
    return btn;
  }));
}

function renderCompareResults(firstReport, secondReport, firstLabel, secondLabel) {
  const container = find('pk-results');
  const verdict = find('pk-verdict');
  if (!container || !verdict) return;

  if (!firstReport?.totalSeconds && !secondReport?.totalSeconds) {
    container.replaceChildren(element('p', t('这两副耳机在当前时间范围内均无记录。'), 'muted'));
    verdict.hidden = true;
    return;
  }

  const nightShare = (rep) => {
    if (!rep?.totalSeconds) return 0;
    return sumHours(rep.hourlyTotals, [22, 23, 0, 1, 2, 3, 4, 5]) / rep.totalSeconds * 100;
  };

  const rows = [
    {
      label: '累计时长',
      aVal: firstReport.totalSeconds,
      bVal: secondReport.totalSeconds,
      aHas: firstReport.totalSeconds > 0,
      bHas: secondReport.totalSeconds > 0,
      aText: duration(firstReport.totalSeconds),
      bText: duration(secondReport.totalSeconds),
      preferHigher: true,
    },
    {
      label: '平均音量',
      aVal: Number.isFinite(firstReport.avgDb) ? firstReport.avgDb : 0,
      bVal: Number.isFinite(secondReport.avgDb) ? secondReport.avgDb : 0,
      aHas: Number.isFinite(firstReport.avgDb),
      bHas: Number.isFinite(secondReport.avgDb),
      aText: Number.isFinite(firstReport.avgDb) ? `${formatNumber(firstReport.avgDb, { maximumFractionDigits: 1 })} dB` : '—',
      bText: Number.isFinite(secondReport.avgDb) ? `${formatNumber(secondReport.avgDb, { maximumFractionDigits: 1 })} dB` : '—',
      preferHigher: false,
    },
    {
      label: '高音量占比（≥80 dB）',
      aVal: firstReport.ge80Percent || 0,
      bVal: secondReport.ge80Percent || 0,
      aHas: firstReport.measuredSeconds > 0,
      bHas: secondReport.measuredSeconds > 0,
      aText: firstReport.measuredSeconds > 0 ? `${formatNumber(firstReport.ge80Percent || 0, { maximumFractionDigits: 1 })}%` : '—',
      bText: secondReport.measuredSeconds > 0 ? `${formatNumber(secondReport.ge80Percent || 0, { maximumFractionDigits: 1 })}%` : '—',
      preferHigher: false,
    },
    {
      label: '活跃天数',
      aVal: firstReport.activeDayCount,
      bVal: secondReport.activeDayCount,
      aHas: firstReport.activeDayCount > 0,
      bHas: secondReport.activeDayCount > 0,
      aText: formatNumber(firstReport.activeDayCount, { style: 'unit', unit: 'day' }),
      bText: formatNumber(secondReport.activeDayCount, { style: 'unit', unit: 'day' }),
      preferHigher: true,
    },
    {
      label: '单次最长',
      aVal: firstReport.longestSessionSeconds,
      bVal: secondReport.longestSessionSeconds,
      aHas: firstReport.longestSessionSeconds > 0,
      bHas: secondReport.longestSessionSeconds > 0,
      aText: duration(firstReport.longestSessionSeconds),
      bText: duration(secondReport.longestSessionSeconds),
      preferHigher: true,
    },
    {
      label: '深夜偏好',
      aVal: nightShare(firstReport),
      bVal: nightShare(secondReport),
      aHas: firstReport.totalSeconds > 0,
      bHas: secondReport.totalSeconds > 0,
      aText: `${formatNumber(nightShare(firstReport), { maximumFractionDigits: 0 })}%`,
      bText: `${formatNumber(nightShare(secondReport), { maximumFractionDigits: 0 })}%`,
      preferHigher: true,
    },
  ];

  container.replaceChildren(...rows.map((item) => {
    const row = element('div', undefined, 'pk-row');
    const max = Math.max(item.aVal, item.bVal, 0.001);
    const aPct = item.aHas ? Math.max(4, Math.round((item.aVal / max) * 100)) : 0;
    const bPct = item.bHas ? Math.max(4, Math.round((item.bVal / max) * 100)) : 0;

    const header = element('div', undefined, 'pk-row-head');
    const bothValid = item.aHas && item.bHas;
    const leftWin = bothValid && (item.preferHigher ? item.aVal > item.bVal : item.aVal < item.bVal);
    const rightWin = bothValid && (item.preferHigher ? item.bVal > item.aVal : item.bVal < item.aVal);
    const aSpan = element('span', item.aText, leftWin ? 'is-winner' : '');
    const titleSpan = element('span', t(item.label), 'pk-metric-title');
    const bSpan = element('span', item.bText, rightWin ? 'is-winner' : '');
    header.append(aSpan, titleSpan, bSpan);

    const bars = element('div', undefined, 'pk-dual-track');
    const aBar = element('div', undefined, 'pk-bar-a');
    aBar.style.width = `${aPct}%`;
    const bBar = element('div', undefined, 'pk-bar-b');
    bBar.style.width = `${bPct}%`;
    bars.append(aBar, bBar);

    row.append(header, bars);
    return row;
  }));

  const winnerName = firstReport.totalSeconds >= secondReport.totalSeconds ? firstLabel : secondLabel;
  const saferName = (Number.isFinite(firstReport.avgDb) && Number.isFinite(secondReport.avgDb))
    ? (firstReport.avgDb <= secondReport.avgDb ? firstLabel : secondLabel)
    : null;
  verdict.hidden = false;
  verdict.textContent = saferName && saferName !== winnerName
    ? t('主力担当：{main} · 护耳优等生：{safe}', { main: winnerName, safe: saferName })
    : t('综合主力优胜：{main}', { main: winnerName });
}

export function installReportFun(requestCompare) {
  requestCompareFn = requestCompare;
  const tabButtons = [...document.querySelectorAll('#report-tabs [data-report-tab]')];
  for (const btn of tabButtons) {
    btn.addEventListener('click', () => setReportTab(btn.dataset.reportTab));
    btn.addEventListener('keydown', (event) => {
      const idx = tabButtons.indexOf(btn);
      if (idx < 0) return;
      let nextIdx = -1;
      if (event.key === 'ArrowRight') nextIdx = (idx + 1) % tabButtons.length;
      else if (event.key === 'ArrowLeft') nextIdx = (idx - 1 + tabButtons.length) % tabButtons.length;
      if (nextIdx >= 0) {
        event.preventDefault();
        tabButtons[nextIdx].focus();
        setReportTab(tabButtons[nextIdx].dataset.reportTab);
      }
    });
  }

  const filterButtons = [...document.querySelectorAll('[data-badge-filter]')];
  for (const btn of filterButtons) {
    btn.addEventListener('click', () => {
      badgesFilterState.mode = btn.dataset.badgeFilter;
      for (const item of filterButtons) item.setAttribute('aria-pressed', String(item === btn));
      if (latestReport) renderBadges(latestReport);
    });
  }

  const pkFirst = find('pk-first');
  const pkSecond = find('pk-second');
  const triggerCompare = () => {
    compareDirty = true;
    if (activeReportTab === 'compare') dispatchCompareIfNeeded();
  };
  pkFirst?.addEventListener('change', triggerCompare);
  pkSecond?.addEventListener('change', triggerCompare);

  find('pk-swap')?.addEventListener('click', () => {
    if (!pkFirst || !pkSecond) return;
    const prevA = pkFirst.value;
    pkFirst.value = pkSecond.value;
    pkSecond.value = prevA;
    pkFirst.dispatchEvent(new Event('input'));
    pkSecond.dispatchEvent(new Event('input'));
    triggerCompare();
  });

  window.addEventListener(localeEvent, () => {
    if (latestReport) renderReportFun(latestReport, latestAliases);
  });
}

export function receiveDeviceCompare(firstReport, secondReport) {
  if (!latestReport) return;
  const pkFirst = find('pk-first');
  const pkSecond = find('pk-second');
  const firstLabel = pkFirst?.selectedOptions[0]?.textContent || '';
  const secondLabel = pkSecond?.selectedOptions[0]?.textContent || '';
  compareDirty = false;
  renderCompareResults(firstReport, secondReport, firstLabel, secondLabel);
}

export function renderReportFun(report, aliases) {
  latestReport = report;
  latestAliases = aliases || new Map();
  if (!report || !report.totalSeconds) return;

  renderTimeMachine(report);
  if (activeReportTab === 'habits') renderHourlyRadar(report);
  else renderHourlyRadar(report);
  renderBadges(report);

  const pkPanel = find('pk-panel');
  const pkFirst = find('pk-first');
  const pkSecond = find('pk-second');
  const pkResults = find('pk-results');
  const pkVerdict = find('pk-verdict');
  if (!pkPanel || !pkFirst || !pkSecond) return;

  const activeDevices = (report.devices || []).filter((d) => d.totalSeconds > 0);
  if (activeDevices.length < 2) {
    compareDirty = false;
    pkPanel.dataset.singleDevice = 'true';
    pkFirst.replaceChildren(new Option(t('至少需要 2 副耳机才有对比数据'), ''));
    pkSecond.replaceChildren(new Option(t('—'), ''));
    pkFirst.disabled = true;
    pkSecond.disabled = true;
    pkResults?.replaceChildren(element('p', t('当前报告仅有单副耳机记录，试着用「体验示例报告」对比多副耳机吧！'), 'muted'));
    if (pkVerdict) pkVerdict.hidden = true;
    return;
  }

  pkPanel.dataset.singleDevice = 'false';
  pkFirst.disabled = false;
  pkSecond.disabled = false;
  const labelFor = (d) => latestAliases.get(d.id) || (d.name === '未知耳机' ? t('未知耳机') : d.name);
  const prevFirst = pkFirst.value;
  const prevSecond = pkSecond.value;
  pkFirst.replaceChildren(...activeDevices.map((d) => new Option(labelFor(d), d.id)));
  pkSecond.replaceChildren(...activeDevices.map((d) => new Option(labelFor(d), d.id)));

  pkFirst.value = activeDevices.some((d) => d.id === prevFirst) ? prevFirst : activeDevices[0].id;
  const fallbackSecond = activeDevices.find((d) => d.id !== pkFirst.value)?.id || activeDevices[0].id;
  pkSecond.value = (activeDevices.some((d) => d.id === prevSecond) && prevSecond !== pkFirst.value)
    ? prevSecond
    : fallbackSecond;

  compareDirty = true;
  clearTimeout(pkTimer);
  if (activeReportTab === 'compare') {
    pkTimer = setTimeout(() => dispatchCompareIfNeeded(), 40);
  } else {
    pkResults?.replaceChildren();
    if (pkVerdict) pkVerdict.hidden = true;
  }
}
