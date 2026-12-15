// 报告趣味玩法面板：24 小时极坐标雷达、聆听时光机、勋章墙与双耳机 PK。

import { element, find } from './elements.js';
import { formatDuration as duration, formatNumber, locale, localeEvent, t } from './locale.js';
import { buildFunSummary, computeAchievements, renderBadges, sumHours } from './report-achievements.js';

export { buildFunSummary, computeAchievements };

const badgesFilterState = { mode: 'all', category: 'all', selectedId: null };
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
  if (!pkFirst?.value || !pkSecond?.value) return;
  if (pkFirst.value === pkSecond.value) {
    // 选到同一副耳机时主动清空上一轮对比结果，避免界面继续展示旧数据
    compareDirty = false;
    if (pkVerdict) {
      pkVerdict.textContent = '';
      pkVerdict.hidden = true;
    }
    pkResults?.replaceChildren(element('p', t('请选择两副不同的耳机进行对比。'), 'muted'));
    return;
  }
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
  badgesFilterState.category = 'all';
  badgesFilterState.selectedId = null;

  const badgeButtons = [...document.querySelectorAll('[data-badge-filter]')];
  for (const btn of badgeButtons) {
    btn.setAttribute('aria-pressed', String(btn.dataset.badgeFilter === 'all'));
  }

  for (const id of ['timemachine-grid', 'badges-categories', 'badges-grid', 'pk-results', 'pk-first', 'pk-second']) {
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
  const kwh = ((charges * 0.45) / 1000).toFixed(2);
  const concerts = Math.round(totalMinutes / 90);
  const continuousDays = (hours / 24).toFixed(1);

  const cards = [
    { icon: '💿', value: formatNumber(albums), label: '张完整黑胶专辑', sub: '按每张 45 分钟换算' },
    {
      icon: '✈️',
      value: formatNumber(flights, { minimumFractionDigits: 1, maximumFractionDigits: 1 }),
      label: '趟北京飞纽约航程',
      sub: '按单程 14 小时飞行估算',
    },
    {
      icon: '🎬',
      value: formatNumber(lotr, { minimumFractionDigits: 1, maximumFractionDigits: 1 }),
      label: '遍《指环王》三部曲',
      sub: '按加长版 11.4 小时计',
    },
    { icon: '🔋', value: formatNumber(charges), label: '轮 AirPods 满电续航', sub: `约合耗电 ${kwh} 度` },
    { icon: '🎹', value: formatNumber(concerts), label: '场现场音乐会', sub: '按标准 90 分钟一场计' },
    { icon: '🌍', value: `${continuousDays} d`, label: '昼夜不眠连播天数', sub: '全天候沉浸折算' },
  ];

  grid.replaceChildren(
    ...cards.map((item) => {
      const card = element('div', undefined, 'timemachine-item');
      const icon = element('span', item.icon, 'timemachine-icon');
      icon.setAttribute('aria-hidden', 'true');
      const strong = element('strong', item.value, 'timemachine-value');
      const title = element('span', t(item.label), 'timemachine-label');
      const sub = element(
        'small',
        item.sub.startsWith('约合耗电') ? t('约合耗电 {value} 度', { value: kwh }) : t(item.sub),
        'timemachine-sub'
      );
      card.append(icon, strong, title, sub);
      return card;
    })
  );

  const summary = buildFunSummary(report);
  quoteNode.textContent = summary ? summary.quote : '';

  // WHO 周暴露参考负荷计算（以 80 dB = 40 h/wk 为基准）
  const whoPctNode = find('report-who-pct');
  const whoFillNode = find('report-who-fill');
  const whoHintNode = find('report-who-hint');
  if (whoPctNode && whoFillNode && whoHintNode) {
    if (!Number.isFinite(report.avgDb) || !report.measuredSeconds) {
      whoPctNode.textContent = '—';
      whoFillNode.style.width = '0%';
      whoFillNode.className = 'who-safety-fill is-safe';
      whoHintNode.textContent = t('当前记录不包含实测分贝数据，暂无法计算 WHO 声暴露负荷。');
    } else {
      const avgDb = report.avgDb;
      const weeklyBudgetHours = 40 * 2 ** ((80 - avgDb) / 3);
      const weeklyActualHours = (report.dailyAvgSeconds * 7) / 3600;
      const loadPct = Math.min(100, Math.round((weeklyActualHours / Math.max(0.5, weeklyBudgetHours)) * 100));
      whoPctNode.textContent = `${loadPct}%`;
      whoFillNode.style.width = `${Math.max(4, loadPct)}%`;
      whoFillNode.className = `who-safety-fill ${loadPct >= 85 ? 'is-danger' : loadPct >= 55 ? 'is-warn' : 'is-safe'}`;
      whoHintNode.textContent =
        loadPct >= 85
          ? t('本周或当前周期暴露负荷偏高，建议适度降低音量。')
          : t('基于 WHO 模型的平均声暴露负荷处于安全范围。');
    }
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
      const radius = lit ? 2.2 + frac * 1.9 : 1.7;
      ctx.beginPath();
      ctx.arc(x, y, radius, 0, Math.PI * 2);
      ctx.fillStyle = lit ? accent : mutedLine;
      ctx.globalAlpha = lit ? 0.42 + 0.58 * frac : 0.7;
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
    return (sumHours(rep.hourlyTotals, [22, 23, 0, 1, 2, 3, 4, 5]) / rep.totalSeconds) * 100;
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
      aText: Number.isFinite(firstReport.avgDb)
        ? `${formatNumber(firstReport.avgDb, { maximumFractionDigits: 1 })} dB`
        : '—',
      bText: Number.isFinite(secondReport.avgDb)
        ? `${formatNumber(secondReport.avgDb, { maximumFractionDigits: 1 })} dB`
        : '—',
      preferHigher: false,
    },
    {
      label: '高音量占比（≥80 dB）',
      aVal: firstReport.ge80Percent || 0,
      bVal: secondReport.ge80Percent || 0,
      aHas: firstReport.measuredSeconds > 0,
      bHas: secondReport.measuredSeconds > 0,
      aText:
        firstReport.measuredSeconds > 0
          ? `${formatNumber(firstReport.ge80Percent || 0, { maximumFractionDigits: 1 })}%`
          : '—',
      bText:
        secondReport.measuredSeconds > 0
          ? `${formatNumber(secondReport.ge80Percent || 0, { maximumFractionDigits: 1 })}%`
          : '—',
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

  container.replaceChildren(
    ...rows.map((item) => {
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
    })
  );

  const winnerName = firstReport.totalSeconds >= secondReport.totalSeconds ? firstLabel : secondLabel;
  const saferName =
    Number.isFinite(firstReport.avgDb) && Number.isFinite(secondReport.avgDb)
      ? firstReport.avgDb <= secondReport.avgDb
        ? firstLabel
        : secondLabel
      : null;
  verdict.hidden = false;
  verdict.textContent =
    saferName && saferName !== winnerName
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
      if (latestReport) renderBadges(latestReport, badgesFilterState);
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
  if (!pkFirst?.value || !pkSecond?.value || pkFirst.value === pkSecond.value) return;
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
  renderBadges(report, badgesFilterState);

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
    pkResults?.replaceChildren(
      element('p', t('当前报告仅有单副耳机记录，试着用「体验示例报告」对比多副耳机吧！'), 'muted')
    );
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
  pkSecond.value =
    activeDevices.some((d) => d.id === prevSecond) && prevSecond !== pkFirst.value ? prevSecond : fallbackSecond;

  compareDirty = true;
  clearTimeout(pkTimer);
  if (activeReportTab === 'compare') {
    pkTimer = setTimeout(() => dispatchCompareIfNeeded(), 40);
  } else {
    pkResults?.replaceChildren();
    if (pkVerdict) pkVerdict.hidden = true;
  }
}
