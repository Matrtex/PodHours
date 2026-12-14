// 聆听报告核心图表渲染：趋势波浪图、月历热力图、时段分布与指标条。

import { element, find } from './elements.js';
import { formatDuration as duration, formatNumber, locale, t } from './locale.js';

const dayMs = 86_400_000;
const dateFormats = new Map();
let chartTooltip;
let trendStyle = 'wave';

export function dateFormat(key, options) {
  if (!dateFormats.has(key)) dateFormats.set(key, new Intl.DateTimeFormat(locale, options));
  return dateFormats.get(key);
}

export function clearDateFormats() {
  dateFormats.clear();
}

export function dayKey(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
}

export function dateValue(key) {
  return new Date(`${key}T00:00:00`);
}

export function plusDays(date, days) {
  const next = new Date(date);
  next.setDate(next.getDate() + days);
  return next;
}

export function dateLabel(key, short = false) {
  if (key.length === 4) return formatNumber(Number(key), { useGrouping: false });
  const options = { month: short ? 'short' : 'numeric', calendar: 'gregory' };
  if (!short || key.length === 7) options.year = 'numeric';
  if (key.length === 10) options.day = 'numeric';
  return dateFormat(`${key.length}-${short}`, options).format(dateValue(key.length === 7 ? `${key}-01` : key));
}

export function rangeLabel(start, end) {
  return start === end ? start : `${start} – ${end}`;
}

export function level(value) {
  return Number.isFinite(value)
    ? `${formatNumber(value, { minimumFractionDigits: 1, maximumFractionDigits: 1 })} dB`
    : '—';
}

export function clockTime(value) {
  return dateFormat('clock', { hour: '2-digit', minute: '2-digit' }).format(value);
}

export function setTrendStyle(style) {
  trendStyle = style;
}

export function metricBars(id, entries, { markLoud = false } = {}) {
  const container = find(id);
  const maximum = Math.max(...entries.map(([, value]) => value), 1);
  container.replaceChildren(
    ...entries.map(([name, value]) => {
      const row = element('div', undefined, 'metric-bar');
      const track = element('div', undefined, 'metric-bar-track');
      const fill = element('div', undefined, 'metric-bar-fill');
      // 仅对下限达到或超过 80 dB 的高音量档位标记警告色，避免误伤 70–80 dB 区间
      if (markLoud && /(?:^(?:80|85|90|95|100)\b|(?:≥|>=|>)\s*(?:80|85|90))/u.test(name)) {
        fill.classList.add('is-loud');
      }
      fill.style.width = `${(100 * value) / maximum}%`;
      track.setAttribute('aria-hidden', 'true');
      track.append(fill);
      row.append(
        element('span', name, 'metric-bar-label'),
        track,
        element('span', duration(value), 'metric-bar-value')
      );
      return row;
    })
  );
  if (!entries.length) container.append(element('p', t('所选范围暂无数据。')));
}

function showChartTooltip(target, text) {
  if (!chartTooltip) {
    chartTooltip = element('div', undefined, 'chart-tooltip');
    chartTooltip.setAttribute('role', 'tooltip');
    document.body.append(chartTooltip);
  }
  const rect = target.getBoundingClientRect();
  chartTooltip.textContent = text;
  chartTooltip.style.left = `${rect.left + rect.width / 2}px`;
  chartTooltip.style.top = `${rect.top}px`;
  chartTooltip.classList.add('is-visible');
}

export function hideChartTooltip() {
  chartTooltip?.classList.remove('is-visible');
}

window.addEventListener('scroll', hideChartTooltip, { passive: true });

export function columns(container, points, formatLabel = (key) => key) {
  const peak = Math.max(...points.map(([, value]) => value), 1);
  const interval = Math.max(1, Math.ceil(points.length / 4));
  const minEdgeGap = Math.max(2, Math.ceil(interval / 2));
  container.replaceChildren(
    ...points.map(([key, seconds], index) => {
      const column = element('div', undefined, 'trend-column');
      column.tabIndex = 0;
      const bar = element('div', undefined, 'trend-bar');
      bar.style.height = `${Math.max(2, (100 * seconds) / peak)}%`;
      bar.style.setProperty('--bar-delay', `${Math.min(index * 16, 280)}ms`);
      // 末位标签固定保留，距末尾过近的前序整点刻度让位隐藏，防止相邻日期文字重叠
      const showTick =
        index === points.length - 1 || (index % interval === 0 && points.length - 1 - index >= minEdgeGap);
      const label = formatLabel(key);
      const tipText = `${label} · ${duration(seconds)}`;
      column.setAttribute('aria-label', tipText);
      column.addEventListener('pointerenter', () => showChartTooltip(bar, tipText));
      column.addEventListener('pointerleave', hideChartTooltip);
      column.addEventListener('focus', () => showChartTooltip(bar, tipText));
      column.addEventListener('blur', hideChartTooltip);
      column.append(bar, element('span', showTick ? label : '', 'trend-label'));
      return column;
    })
  );
}

function renderGlowWaveChart(container, points, formatLabel, peak) {
  const w = 600;
  const h = 152;
  const padX = 14;
  const padY = 16;
  const plotW = w - padX * 2;
  const plotH = h - padY * 2;
  const step = points.length > 1 ? plotW / (points.length - 1) : plotW;
  const coords = points.map(([key, seconds], idx) => ({
    key,
    seconds,
    x: points.length > 1 ? padX + idx * step : w / 2,
    y: padY + plotH - Math.max(4, (seconds / peak) * plotH),
  }));

  const ns = 'http://www.w3.org/2000/svg';
  const svg = document.createElementNS(ns, 'svg');
  svg.setAttribute('viewBox', `0 0 ${w} ${h}`);
  svg.classList.add('glow-wave-svg');

  const defs = document.createElementNS(ns, 'defs');
  const grad = document.createElementNS(ns, 'linearGradient');
  grad.id = 'wave-area-grad';
  grad.setAttribute('x1', '0');
  grad.setAttribute('y1', '0');
  grad.setAttribute('x2', '0');
  grad.setAttribute('y2', '1');
  const s1 = document.createElementNS(ns, 'stop');
  s1.setAttribute('offset', '0%');
  s1.setAttribute('stop-color', 'var(--accent)');
  s1.setAttribute('stop-opacity', '0.38');
  const s2 = document.createElementNS(ns, 'stop');
  s2.setAttribute('offset', '100%');
  s2.setAttribute('stop-color', 'var(--accent)');
  s2.setAttribute('stop-opacity', '0');
  grad.append(s1, s2);
  defs.append(grad);
  svg.append(defs);

  let d = `M ${coords[0].x} ${coords[0].y}`;
  for (let i = 1; i < coords.length; i += 1) {
    const midX = (coords[i - 1].x + coords[i].x) / 2;
    d += ` C ${midX} ${coords[i - 1].y}, ${midX} ${coords[i].y}, ${coords[i].x} ${coords[i].y}`;
  }
  const fillD = `${d} L ${coords.at(-1).x} ${h - 6} L ${coords[0].x} ${h - 6} Z`;

  const area = document.createElementNS(ns, 'path');
  area.setAttribute('d', fillD);
  area.setAttribute('fill', 'url(#wave-area-grad)');
  const line = document.createElementNS(ns, 'path');
  line.setAttribute('d', d);
  line.setAttribute('fill', 'none');
  line.setAttribute('stroke', 'var(--accent)');
  line.setAttribute('stroke-width', '3');
  line.setAttribute('stroke-linecap', 'round');
  line.classList.add('glow-wave-stroke');
  svg.append(area, line);

  for (const pt of coords) {
    const dot = document.createElementNS(ns, 'circle');
    dot.setAttribute('cx', String(pt.x));
    dot.setAttribute('cy', String(pt.y));
    dot.setAttribute('r', '5');
    dot.classList.add('glow-wave-dot');
    const tipText = `${formatLabel(pt.key)} · ${duration(pt.seconds)}`;
    dot.addEventListener('pointerenter', () => showChartTooltip(dot, tipText));
    dot.addEventListener('pointerleave', hideChartTooltip);
    svg.append(dot);
  }

  const labels = element('div', undefined, 'glow-wave-ticks');
  const firstLabel = formatLabel(points[0][0]);
  const midLabel = points.length > 2 ? formatLabel(points[Math.floor(points.length / 2)][0]) : '';
  const lastLabel = formatLabel(points.at(-1)[0]);
  labels.append(element('span', firstLabel), element('span', midLabel), element('span', lastLabel));
  container.replaceChildren(svg, labels);
}

export function renderTrend(value, bounds) {
  const container = find('trend-chart');
  if (!bounds.start || !bounds.end) {
    container.replaceChildren(element('p', t('所选范围暂无数据。')));
    return;
  }
  const start = dateValue(bounds.start);
  const end = dateValue(bounds.end);
  const dayCount = Math.round((end - start) / dayMs) + 1;
  const points = [];
  if (dayCount <= 35) {
    for (let day = start; day <= end; day = plusDays(day, 1)) {
      const key = dayKey(day);
      points.push([key, value.dailyTotals[key] || 0]);
    }
  } else {
    const firstMonth = new Date(start.getFullYear(), start.getMonth(), 1);
    const monthCount = (end.getFullYear() - start.getFullYear()) * 12 + end.getMonth() - start.getMonth() + 1;
    const useYears = monthCount > 36;
    if (useYears) {
      const totals = new Map();
      for (const [month, seconds] of Object.entries(value.monthly)) {
        const year = month.slice(0, 4);
        totals.set(year, (totals.get(year) || 0) + seconds);
      }
      for (let year = start.getFullYear(); year <= end.getFullYear(); year += 1) {
        points.push([String(year), totals.get(String(year)) || 0]);
      }
    } else {
      for (let month = firstMonth; month <= end; month.setMonth(month.getMonth() + 1)) {
        const key = dayKey(month).slice(0, 7);
        points.push([key, value.monthly[key] || 0]);
      }
    }
  }
  const peak = Math.max(...points.map(([, seconds]) => seconds), 1);
  if (trendStyle === 'wave' && points.length >= 3) {
    renderGlowWaveChart(container, points, (key) => dateLabel(key, true), peak);
  } else {
    columns(container, points, (key) => dateLabel(key, true));
  }
}

export function renderCalendar(value, bounds, onDaySelect) {
  const container = find('calendar-chart');
  const detail = find('day-detail');
  const sessionList = find('day-sessions');
  container.replaceChildren();
  detail.textContent = '';
  sessionList.replaceChildren();
  if (!bounds.start || !bounds.end) return;
  const end = dateValue(bounds.end);
  const showFrom = plusDays(end, -111);
  const start = dateValue(bounds.start);
  const first = start > showFrom ? start : showFrom;
  const peak = Math.max(...Object.values(value.dailyTotals), 1);
  const days = document.createDocumentFragment();
  for (let offset = 0; offset < (first.getDay() + 6) % 7; offset += 1) {
    days.append(element('span', undefined, 'calendar-spacer'));
  }
  for (let date = first; date <= end; date = plusDays(date, 1)) {
    const day = dayKey(date);
    const seconds = value.dailyTotals[day] || 0;
    const button = element('button', undefined, 'calendar-day');
    button.type = 'button';
    button.dataset.day = day;
    button.setAttribute('aria-pressed', 'false');
    button.dataset.level = seconds ? String(Math.ceil((seconds / peak) * 4)) : '0';
    button.title = `${dateLabel(day)} · ${duration(seconds)}`;
    button.setAttribute('aria-label', button.title);
    button.addEventListener('click', () => {
      container.querySelector('[aria-pressed="true"]')?.setAttribute('aria-pressed', 'false');
      button.setAttribute('aria-pressed', 'true');
      detail.textContent = button.title;
      sessionList.replaceChildren();
      onDaySelect(day, seconds);
    });
    days.append(button);
  }
  container.append(days);
  detail.textContent = t('{range}。选择日期查看时长。', {
    range: rangeLabel(dateLabel(dayKey(first)), dateLabel(bounds.end)),
  });
}
