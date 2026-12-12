import { listeningPersona, openReportPoster } from './report-poster.js';
import { bindCatalogSuggestions, installCatalog } from './headphone-catalog.js';
import { installHeadphoneTools } from './headphone-tools.js';
import { inAndroidApp } from './audio-devices.js';
import { installImportSources, saveAndroidReport } from './import-sources.js';
import { formatDuration as duration, formatNumber, installLanguage, locale, localeEvent, localizeStatus, t } from './locale.js';
import { installWorkspaceLock } from './workspace-lock.js';
import { installListeningBreak } from './listening-break.js';

const find = (id) => document.getElementById(id);
const scopes = { week: '周榜', month: '月榜', year: '年榜' };
const credentialKey = 'podhours.rank.credential';
const dayMs = 86_400_000;
const dateStart = find('date-start');
const dateEnd = find('date-end');
const deviceFilter = find('device-filter');
const deviceAliases = new Map();
const deviceDialog = find('device-dialog');
const deviceAliasInput = find('device-alias');
const suggestDeviceNames = bindCatalogSuggestions(deviceDialog, deviceAliasInput);
let worker;
let report;
let watchSummary;
let requestId = 0;
let dayRequest = 0;
let activeScope = 'month';
let boardRequest;
let insightsCache;
let insightsRequest;
let rankingRequest = 0;
let ranking;
let rankingBusy = false;

function element(tag, text, className) {
  const node = document.createElement(tag);
  if (text !== undefined) node.textContent = text;
  if (className) node.className = className;
  return node;
}

function dayKey(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
}

function dateValue(key) {
  return new Date(`${key}T00:00:00`);
}

function plusDays(date, days) {
  const next = new Date(date);
  next.setDate(next.getDate() + days);
  return next;
}

function dateLabel(key, short = false) {
  if (key.length === 4) return formatNumber(Number(key), { useGrouping: false });
  const options = { month: short ? 'short' : 'numeric', calendar: 'gregory' };
  if (!short || key.length === 7) options.year = 'numeric';
  if (key.length === 10) options.day = 'numeric';
  return new Intl.DateTimeFormat(locale, options).format(dateValue(key.length === 7 ? `${key}-01` : key));
}

function rangeLabel(start, end) {
  return start === end ? start : `${start} – ${end}`;
}

function level(value) {
  return Number.isFinite(value) ? `${formatNumber(value, { minimumFractionDigits: 1, maximumFractionDigits: 1 })} dB` : '—';
}

function metricBars(id, entries, { markLoud = false } = {}) {
  const container = find(id);
  const maximum = Math.max(...entries.map(([, value]) => value), 1);
  container.replaceChildren(...entries.map(([name, value]) => {
    const row = element('div', undefined, 'metric-bar');
    const track = element('div', undefined, 'metric-bar-track');
    const fill = element('div', undefined, 'metric-bar-fill');
    // 仅对下限达到或超过 80 dB 的高音量档位标记警告色，避免误伤 70–80 dB 区间
    if (markLoud && /(?:^(?:80|85|90|95|100)\b|(?:≥|>=|>)\s*(?:80|85|90))/u.test(name)) {
      fill.classList.add('is-loud');
    }
    fill.style.width = `${100 * value / maximum}%`;
    track.setAttribute('aria-hidden', 'true');
    track.append(fill);
    row.append(
      element('span', name, 'metric-bar-label'),
      track,
      element('span', duration(value), 'metric-bar-value'),
    );
    return row;
  }));
  if (!entries.length) container.append(element('p', t('所选范围暂无数据。')));
}

function dateBounds(value) {
  return {
    start: dateStart.value || (value.first != null ? dayKey(new Date(value.first)) : ''),
    end: dateEnd.value || (value.last != null ? dayKey(new Date(value.last - 1)) : ''),
  };
}

let chartTooltip;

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

function hideChartTooltip() {
  chartTooltip?.classList.remove('is-visible');
}

window.addEventListener('scroll', hideChartTooltip, { passive: true });

function columns(container, points, formatLabel = (key) => key) {
  const peak = Math.max(...points.map(([, value]) => value), 1);
  container.replaceChildren(...points.map(([key, seconds], index) => {
    const column = element('div', undefined, 'trend-column');
    column.tabIndex = 0;
    const bar = element('div', undefined, 'trend-bar');
    bar.style.height = `${Math.max(2, 100 * seconds / peak)}%`;
    bar.style.setProperty('--bar-delay', `${Math.min(index * 16, 280)}ms`);
    const interval = Math.max(1, Math.ceil(points.length / 4));
    // 末位标签固定保留，距末尾过近的前序整点刻度让位隐藏，防止相邻日期文字重叠
    const minEdgeGap = Math.max(2, Math.ceil(interval / 2));
    const showTick = index === points.length - 1
      || (index % interval === 0 && (points.length - 1 - index) >= minEdgeGap);
    const label = showTick ? formatLabel(key) : '';
    const tipText = `${formatLabel(key)} · ${duration(seconds)}`;
    column.setAttribute('aria-label', tipText);
    column.addEventListener('pointerenter', () => showChartTooltip(bar, tipText));
    column.addEventListener('pointerleave', hideChartTooltip);
    column.addEventListener('focus', () => showChartTooltip(bar, tipText));
    column.addEventListener('blur', hideChartTooltip);
    column.append(bar, element('span', label, 'trend-label'));
    return column;
  }));
}

function renderTrend(value, bounds) {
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
      for (let year = start.getFullYear(); year <= end.getFullYear(); year += 1) {
        const seconds = Object.entries(value.monthly)
          .filter(([key]) => key.startsWith(`${year}-`))
          .reduce((sum, [, elapsed]) => sum + elapsed, 0);
        points.push([String(year), seconds]);
      }
    } else {
      for (let month = firstMonth; month <= end; month.setMonth(month.getMonth() + 1)) {
        const key = dayKey(month).slice(0, 7);
        points.push([key, value.monthly[key] || 0]);
      }
    }
  }
  columns(container, points, (key) => dateLabel(key, true));
}

function clockTime(value) {
  return new Intl.DateTimeFormat(locale, { hour: '2-digit', minute: '2-digit' }).format(value);
}

function deviceName(deviceId, originalName) {
  return deviceAliases.get(deviceId) ?? (originalName === '未知耳机' ? t(originalName) : originalName);
}

function sessionText({ start, end, duration: seconds, deviceId, deviceName: originalName }, includeDate = false) {
  const date = includeDate ? `${dateLabel(dayKey(new Date(start)))} ` : '';
  return `${date}${rangeLabel(clockTime(start), clockTime(end))} · ${deviceName(deviceId, originalName)} · ${duration(seconds)}`;
}

function renderCalendar(value, bounds) {
  const container = find('calendar-chart');
  const detail = find('day-detail');
  const sessionList = find('day-sessions');
  dayRequest += 1;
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
    button.dataset.level = seconds ? String(Math.ceil(seconds / peak * 4)) : '0';
    button.title = `${dateLabel(day)} · ${duration(seconds)}`;
    button.setAttribute('aria-label', button.title);
    button.addEventListener('click', () => {
      container.querySelector('[aria-pressed="true"]')?.setAttribute('aria-pressed', 'false');
      button.setAttribute('aria-pressed', 'true');
      detail.textContent = button.title;
      sessionList.replaceChildren();
      if (seconds) {
        worker.postMessage({
          type: 'day', requestId: ++dayRequest, deviceId: deviceFilter.value,
          start: dateValue(day).getTime(), end: plusDays(dateValue(day), 1).getTime(),
        });
      } else {
        dayRequest += 1;
      }
    });
    days.append(button);
  }
  container.append(days);
  detail.textContent = t('{range}。选择日期查看时长。', { range: rangeLabel(dateLabel(dayKey(first)), dateLabel(bounds.end)) });
}

function renderReport(value) {
  report = value;
  const bounds = dateBounds(value);
  if (inAndroidApp) {
    watchSummary = value.totalSeconds > 0 && bounds.start && bounds.end ? {
      start: bounds.start,
      end: bounds.end,
      seconds: Math.ceil(value.totalSeconds),
      activeDays: value.activeDayCount,
      sessions: value.sessionCount,
      averageDb: Number.isFinite(value.avgDb) ? Math.round(value.avgDb) : null,
    } : undefined;
  }
  const selectedDevice = value.devices.find(({ id }) => id === deviceFilter.value);
  find('report-title').textContent = selectedDevice
    ? `${deviceName(selectedDevice.id, selectedDevice.name)} · ${t('聆听报告')}`
    : t('聆听报告');
  find('device-rename').hidden = !selectedDevice;
  find('report-range').textContent = bounds.start && bounds.end
    ? rangeLabel(dateLabel(bounds.start), dateLabel(bounds.end)) : t('全部记录');
  find('total-duration').textContent = duration(value.totalSeconds);
  find('active-days').textContent = formatNumber(value.activeDayCount, { style: 'unit', unit: 'day' });
  find('daily-average').textContent = duration(value.dailyAvgSeconds);
  find('average-volume').textContent = level(value.avgDb);
  find('high-volume').textContent = Number.isFinite(value.ge80Percent)
    ? formatNumber(value.ge80Percent / 100, { style: 'percent', minimumFractionDigits: 1, maximumFractionDigits: 1 }) : '—';
  find('session-count').textContent = formatNumber(value.sessionCount);
  find('longest-session').textContent = duration(value.longestSessionSeconds);
  find('report-empty').hidden = value.totalSeconds > 0;
  find('report-content').hidden = !value.totalSeconds;
  find('export-csv').disabled = !value.totalSeconds;
  find('export-image').disabled = !value.totalSeconds;
  renderTrend(value, bounds);
  renderCalendar(value, bounds);
  metricBars('device-chart', value.devices
    .filter(({ id }) => !deviceFilter.value || id === deviceFilter.value)
    .map(({ id, name, totalSeconds }) => [deviceName(id, name), totalSeconds]));
  metricBars('volume-chart', value.volumeBuckets.map(({ label, seconds }) => [label, seconds]), { markLoud: true });
  const hours = Array.from({ length: 24 }, (_, hour) => [hour, value.hourlyTotals[hour] || 0]);
  columns(find('hour-chart'), hours, (hour) => clockTime(new Date(2026, 0, 1, hour)));
  const weekday = new Intl.DateTimeFormat(locale, { weekday: 'long', timeZone: 'UTC' });
  metricBars('weekday-chart', [1, 2, 3, 4, 5, 6, 0].map((day) => [
    weekday.format(Date.UTC(2026, 0, 4 + day)), value.weekdayTotals[day] || 0,
  ]));
  metricBars('source-chart', Object.entries(value.sourceTotals).sort((first, second) => second[1] - first[1]));
  const details = [
    [t('活跃日平均'), duration(value.activeDayAverage)],
    [t('最长连续聆听'), value.longestStreak ? formatNumber(value.longestStreak.days, { style: 'unit', unit: 'day' }) : '—'],
    [t('最忙的一天'), value.longestDay ? `${dateLabel(value.longestDay.day)} · ${duration(value.longestDay.seconds)}` : '—'],
    [t('时长最多的月份'), value.bestMonth ? `${dateLabel(value.bestMonth.month)} · ${duration(value.bestMonth.seconds)}` : '—'],
  ];
  find('report-details').replaceChildren(...details.map(([label, value]) => {
    const row = element('div');
    row.append(element('dt', label), element('dd', value));
    return row;
  }));
  const sessions = element('ul', undefined, 'day-sessions');
  sessions.append(...(value.recentSessions || []).map((session) => element('li', sessionText(session, true))));
  find('sessions-list').replaceChildren(sessions);
  const profile = listeningPersona(value);
  find('profile-label').textContent = profile.title;
  find('profile-detail').replaceChildren(...profile.traits.map((trait) => element('span', trait, 'trait-pill')));
}

function saveDeviceName(alias) {
  const device = report?.devices.find(({ id }) => id === deviceFilter.value);
  if (!device) return;
  if (alias && alias !== device.name) deviceAliases.set(device.id, alias);
  else deviceAliases.delete(device.id);
  deviceFilter.selectedOptions[0].textContent = deviceName(device.id, device.name);
  deviceDialog.close();
  renderReport(report);
}

function filterReport() {
  dateEnd.setCustomValidity('');
  if (dateStart.value && dateEnd.value && dateEnd.value < dateStart.value) {
    dateEnd.setCustomValidity(t('结束日期必须晚于或等于开始日期。'));
    dateEnd.reportValidity();
    return;
  }
  worker?.postMessage({
    type: 'report',
    deviceId: deviceFilter.value,
    start: dateStart.value ? dateValue(dateStart.value).getTime() : undefined,
    end: dateEnd.value ? plusDays(dateValue(dateEnd.value), 1).getTime() : undefined,
    requestId: ++requestId,
  });
}

function resetFilters() {
  dateStart.value = '';
  dateEnd.value = '';
  dateEnd.setCustomValidity('');
}

function selectRange(days) {
  resetFilters();
  setRangePreset(days);
  if (days) {
    const today = new Date();
    dateEnd.value = dayKey(today);
    dateStart.value = dayKey(plusDays(today, 1 - days));
  }
  filterReport();
}

function setRangePreset(days) {
  for (const button of document.querySelectorAll('[data-range-days]')) {
    button.setAttribute('aria-pressed', String(button.dataset.rangeDays === String(days)));
  }
}

function importStatus(message, importing = false) {
  importSources.setBusy(importing);
  localizeStatus(find('import-status'), message);
  find('import-progress').hidden = !importing;
  find('import-cancel').hidden = !importing;
}

function clearImport() {
  importSources.clear();
  worker?.terminate();
  worker = undefined;
  report = undefined;
  watchSummary = undefined;
  deviceAliases.clear();
  if (deviceDialog.open) deviceDialog.close();
  ranking = undefined;
  rankingRequest += 1;
  resetFilters();
  setRangePreset(0);
  find('report').hidden = true;
  find('report-nav').hidden = true;
  find('loaded-report-banner').hidden = true;
  find('loaded-report-summary').textContent = '';
  find('ranking-form').hidden = true;
  find('ranking-import-link').hidden = false;
  find('ranking-consent').checked = false;
  find('ranking-preview').replaceChildren();
  window.dispatchEvent(new Event('podhours:report-state'));
}

function importFile(file) {
  if (!file || document.documentElement.classList.contains('workspace-restricted') || !find('import-progress').hidden) return;
  clearImport();
  const progress = find('import-progress');
  progress.value = 0;
  importStatus('正在本地读取健康文件…', true);
  const current = new Worker('/assets/import.js', { type: 'module' });
  worker = current;
  current.onmessage = ({ data }) => {
    if (worker !== current) return;
    if (data.type === 'progress') {
      progress.value = Number(data.progress) * progress.max;
    } else if (data.type === 'error') {
      if (data.operation === 'import') {
        clearImport();
        importStatus(data.message);
      } else if (data.operation === 'report' && data.requestId === requestId) {
        find('report-range').textContent = t(data.message);
      } else if (data.operation === 'day' && data.requestId === dayRequest) {
        find('day-sessions').replaceChildren(element('li', t(data.message)));
      } else if (data.operation === 'ranking' && data.requestId === rankingRequest) {
        rankingPreviewError(data.message);
      }
    } else if (data.type === 'result') {
      const firstReport = data.requestId === undefined;
      if (firstReport) {
        importStatus('已完成本地分析。');
        deviceFilter.replaceChildren(new Option(t('全部耳机'), ''), ...data.report.devices
          .map(({ id, name }) => new Option(deviceName(id, name), id)));
        find('report').hidden = false;
        find('report-nav').hidden = false;
        find('loaded-report-banner').hidden = false;
        find('loaded-report-summary').textContent = `${duration(data.report.totalSeconds)} · ${formatNumber(data.report.devices.length)} ${t('耳机')}`;
        find('ranking-form').hidden = inAndroidApp;
        find('ranking-import-link').hidden = true;
        if (!inAndroidApp) refreshRankingPreview();
        window.dispatchEvent(new Event('podhours:report-state'));
      } else if (data.requestId !== requestId) {
        return;
      }
      renderReport(data.report);
      if (firstReport && location.hash !== '#catalog' && location.hash !== '#tools' && location.hash !== '#leaderboard') {
        location.hash = 'report';
        find('report').focus({ preventScroll: true });
      }
    } else if (data.type === 'ranking' && data.requestId === rankingRequest) {
      showRankingPreview(data.results);
    } else if (data.type === 'day' && data.requestId === dayRequest) {
      find('day-sessions').replaceChildren(...data.sessions.map((session) => element('li', sessionText(session))));
    }
  };
  current.onerror = () => {
    if (worker !== current) return;
    clearImport();
    importStatus('健康文件分析器加载失败，请刷新页面后重试。');
  };
  current.postMessage({ type: 'import', file });
}

async function api(path, options) {
  const response = await fetch(path, { cache: 'no-store', ...options });
  if (!response.ok) throw new Error((await response.json().catch(() => null))?.error || 'request_failed');
  return response.json();
}

function renderInsights(data) {
  const container = find('leaderboard-insights');
  if (!container) return;
  const periods = data?.periods;
  if (!periods) {
    container.hidden = true;
    return;
  }
  const cards = ['week', 'month', 'year'].map((key) => {
    const item = periods[key];
    if (!item) return null;
    const card = element('div', undefined, 'insight-scope-card');
    card.append(element('h3', `${t(scopes[key])} · ${item.period}`));
    const countLine = element('p');
    countLine.append(
      document.createTextNode(`${t('参与人数')} `),
      element('strong', formatNumber(item.participants || 0)),
    );
    card.append(countLine);
    if (Number.isFinite(item.averageMinutes) && Number.isFinite(item.medianMinutes)) {
      const avgLine = element('p');
      avgLine.append(
        document.createTextNode(`${t('平均时长')} `),
        element('strong', duration(item.averageMinutes * 60)),
        document.createTextNode(` · ${t('中位数')} `),
        element('strong', duration(item.medianMinutes * 60)),
      );
      card.append(avgLine);
    }
    return card;
  }).filter(Boolean);
  container.replaceChildren(...cards);
  container.hidden = cards.length === 0;
}

async function loadInsights() {
  if (inAndroidApp || insightsRequest) return;
  const request = new AbortController();
  insightsRequest = request;
  try {
    insightsCache = await api('/api/v2/insights', { signal: request.signal });
    renderInsights(insightsCache);
  } catch {
    if (!request.signal.aborted) find('leaderboard-insights').hidden = true;
  } finally {
    if (insightsRequest === request) insightsRequest = undefined;
  }
}

function refreshBoard() {
  insightsRequest?.abort();
  insightsRequest = undefined;
  insightsCache = undefined;
  loadBoard(activeScope);
}

async function loadBoard(scope) {
  const controller = new AbortController();
  boardRequest?.abort();
  boardRequest = controller;
  activeScope = scope;
  const status = find('leaderboard-status');
  const empty = find('leaderboard-empty');
  const rows = find('leaderboard-rows');
  for (const button of document.querySelectorAll('[data-period]')) {
    button.setAttribute('aria-pressed', String(button.dataset.period === scope));
  }
  rows.replaceChildren();
  find('leaderboard-period').textContent = `${t(scopes[scope])} · UTC`;
  status.textContent = t('正在加载榜单…');
  empty.hidden = false;
  if (!insightsCache) void loadInsights();
  try {
    const { period, entries } = await api(`/api/v2/board/${scope}`, { signal: controller.signal });
    if (boardRequest !== controller) return;
    find('leaderboard-period').textContent = `${period} · ${t(scopes[scope])} · UTC`;
    status.textContent = entries.length ? '' : t('本期暂无参榜记录。');
    empty.hidden = entries.length > 0;
    rows.replaceChildren(...entries.map((entry) => {
      const row = element('tr');
      const rankCell = element('td');
      if (entry.rank <= 3) {
        rankCell.append(element('span', formatNumber(entry.rank), `rank-badge rank-${entry.rank}`));
      } else {
        rankCell.textContent = formatNumber(entry.rank);
      }
      const nickname = element('td', entry.nickname);
      nickname.dir = 'auto';
      row.append(rankCell, nickname, element('td', duration(entry.minutes * 60)));
      return row;
    }));
  } catch {
    if (boardRequest !== controller) return;
    const retry = element('button', t('重试'), 'text-button');
    retry.type = 'button';
    retry.addEventListener('click', () => loadBoard(scope));
    status.replaceChildren(document.createTextNode(`${t('暂时无法加载榜单。')} `), retry);
  }
}

async function refreshRankingPreview() {
  const current = worker;
  if (!current) return;
  const id = ++rankingRequest;
  ranking = undefined;
  find('ranking-submit').disabled = true;
  find('ranking-preview').textContent = t('正在计算当前 UTC 周期…');
  try {
    const { now, periods } = await api('/api/v2/periods');
    if (worker === current && id === rankingRequest) {
      current.postMessage({ type: 'ranking', requestId: id, now, periods });
    }
  } catch {
    if (worker !== current || id !== rankingRequest) return;
    rankingPreviewError('无法获取当前榜单周期。');
  }
}

function rankingPreviewError(message) {
  const retry = element('button', t('重新计算'), 'text-button');
  retry.type = 'button';
  retry.addEventListener('click', refreshRankingPreview);
  const detail = element('span');
  localizeStatus(detail, message);
  localizeStatus(retry, '重新计算');
  find('ranking-preview').replaceChildren(detail, document.createTextNode(' '), retry);
}

function showRankingPreview(results) {
  ranking = results;
  const stats = Object.entries(scopes).map(([key, name]) =>
    element('span', `${t(name)} · ${duration(results[key].minutes * 60)}`));
  const eligible = Object.values(results).some(({ minutes }) => minutes > 0);
  find('ranking-preview').replaceChildren(...stats);
  if (!eligible) find('ranking-preview').append(element('p', t('当前周期需累计至少 1 分钟才可参榜。')));
  find('ranking-submit').disabled = rankingBusy || !eligible;
}

function getCredential() {
  try {
    return localStorage.getItem(credentialKey);
  } catch {
    return null;
  }
}

function createCredential() {
  const credential = Array.from(crypto.getRandomValues(new Uint8Array(32)), (byte) => byte.toString(16).padStart(2, '0')).join('');
  // 先保存凭据再提交，避免提交成功后丢失榜单删除权限。
  localStorage.setItem(credentialKey, credential);
  return credential;
}

async function joinBoard(event) {
  event.preventDefault();
  if (rankingBusy || !ranking || !find('ranking-consent').checked) return;
  const feedback = find('ranking-feedback');
  rankingBusy = true;
  find('ranking-submit').disabled = true;
  find('ranking-delete').disabled = true;
  localizeStatus(feedback, '正在提交…');
  try {
    let credential;
    try {
      credential = getCredential() || createCredential();
    } catch {
      localizeStatus(feedback, '浏览器无法保存参榜凭据。请允许本地存储后重试。');
      return;
    }
    find('ranking-delete').hidden = false;
    await api('/api/v2/entry', {
      method: 'PUT',
      headers: { Authorization: `Bearer ${credential}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ nickname: find('ranking-nickname').value.trim(), results: ranking }),
    });
    localizeStatus(feedback, '已更新公开榜单。');
    find('ranking-consent').checked = false;
    refreshBoard();
  } catch (error) {
    const messages = {
      invalid_nickname: '昵称须为 1 至 24 个字符，并且不能包含控制字符。',
      invalid_minutes: '当前周期的聆听时长无效。请重新计算后提交。',
      period_changed: '榜单周期已更新，请确认新汇总后提交。',
    };
    localizeStatus(feedback, messages[error.message] || '提交失败，请稍后重试。');
    if (error.message === 'period_changed' || error.message === 'invalid_minutes') {
      find('ranking-consent').checked = false;
      refreshRankingPreview();
    }
  } finally {
    rankingBusy = false;
    find('ranking-submit').disabled = !ranking || !Object.values(ranking).some(({ minutes }) => minutes > 0);
    find('ranking-delete').disabled = false;
  }
}

async function leaveBoard() {
  const credential = getCredential();
  if (!credential || rankingBusy || !confirm(t('退出排行榜并删除此浏览器提交的公开条目？'))) return;
  rankingBusy = true;
  find('ranking-delete').disabled = true;
  find('ranking-submit').disabled = true;
  const feedback = find('ranking-feedback');
  try {
    await api('/api/v2/entry', { method: 'DELETE', headers: { Authorization: `Bearer ${credential}` } });
  } catch {
    localizeStatus(feedback, '暂时无法退出排行榜，请稍后重试。');
    return;
  } finally {
    rankingBusy = false;
    find('ranking-delete').disabled = false;
    find('ranking-submit').disabled = !ranking || !Object.values(ranking).some(({ minutes }) => minutes > 0);
  }
  localizeStatus(feedback, '已删除周、月、年榜公开条目。');
  localStorage.removeItem(credentialKey);
  find('ranking-delete').hidden = true;
  find('ranking-consent').checked = false;
  refreshBoard();
}

function download(blob, name) {
  if (inAndroidApp) {
    saveAndroidReport(blob, name);
    return;
  }
  const url = URL.createObjectURL(blob);
  const link = element('a');
  link.href = url;
  link.download = name;
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 30_000);
}

function exportCsv() {
  if (!report?.totalSeconds) return;
  const rows = Object.entries(report.dailyTotals).sort(([first], [second]) => first.localeCompare(second));
  const csv = [t('日期,聆听秒数'), ...rows.map(([day, seconds]) => `${day},${Math.round(seconds)}`)].join('\r\n');
  download(new Blob(['\uFEFF', csv], { type: 'text/csv;charset=utf-8' }), t('PodHours-每日聆听.csv'));
}

function exportImage() {
  if (!report?.totalSeconds) return;
  openReportPoster(report, dateBounds(report), download);
}

const healthFile = find('health-file');
healthFile.addEventListener('change', () => {
  importFile(healthFile.files[0]);
  healthFile.value = '';
});
const dropZone = find('drop-zone');
dropZone.addEventListener('dragover', (event) => {
  event.preventDefault();
  dropZone.classList.add('is-dragging');
});
dropZone.addEventListener('dragleave', () => dropZone.classList.remove('is-dragging'));
dropZone.addEventListener('drop', (event) => {
  event.preventDefault();
  dropZone.classList.remove('is-dragging');
  importFile(event.dataTransfer.files[0]);
});
find('import-cancel').addEventListener('click', () => {
  clearImport();
  importStatus('已取消导入。');
});
find('clear-import').addEventListener('click', () => {
  clearImport();
  importStatus('已清除本次导入。');
  location.hash = 'import';
});
find('banner-clear-import')?.addEventListener('click', () => {
  clearImport();
  importStatus('已清除本次导入。');
});
deviceFilter.addEventListener('change', filterReport);
find('device-rename').addEventListener('click', () => {
  const device = report?.devices.find(({ id }) => id === deviceFilter.value);
  if (!device) return;
  deviceAliasInput.value = deviceName(device.id, device.name);
  deviceAliasInput.setCustomValidity('');
  const originalName = device.name === '未知耳机' ? t(device.name) : device.name;
  localizeStatus(find('device-original-name'), '原始名称 {value}。修改仅用于本次报告。', { value: originalName });
  find('device-name-reset').disabled = !deviceAliases.has(device.id);
  deviceDialog.showModal();
  deviceAliasInput.select();
  suggestDeviceNames(device);
});
deviceAliasInput.addEventListener('input', () => deviceAliasInput.setCustomValidity(''));
find('device-rename-form').addEventListener('submit', (event) => {
  event.preventDefault();
  const name = deviceAliasInput.value.trim();
  if (name) {
    saveDeviceName(name);
  } else {
    deviceAliasInput.setCustomValidity(t('请输入耳机名称。'));
    deviceAliasInput.reportValidity();
  }
});
find('device-name-reset').addEventListener('click', () => saveDeviceName(''));
for (const control of [dateStart, dateEnd]) {
  control.addEventListener('change', () => {
    setRangePreset(dateStart.value || dateEnd.value ? null : 0);
    filterReport();
  });
}
for (const button of document.querySelectorAll('[data-range-days]')) {
  button.addEventListener('click', () => selectRange(Number(button.dataset.rangeDays)));
}
find('date-reset').addEventListener('click', () => {
  deviceFilter.value = '';
  deviceFilter.dispatchEvent(new Event('input'));
  selectRange(0);
});
find('export-csv').addEventListener('click', exportCsv);
find('export-image').addEventListener('click', exportImage);
find('persona-poster-shortcut')?.addEventListener('click', exportImage);
for (const button of document.querySelectorAll('[data-period]')) {
  button.addEventListener('click', () => loadBoard(button.dataset.period));
}
find('ranking-form').addEventListener('submit', joinBoard);
find('ranking-delete').addEventListener('click', leaveBoard);
find('ranking-delete').hidden = !getCredential();
installLanguage();
installWorkspaceLock();
installCatalog();
installHeadphoneTools();
installListeningBreak();
const importSources = installImportSources(importFile);
if (inAndroidApp) {
  // Android 在用户点击同步时读取当前已显示报告的汇总字段。
  window.podHoursWearSummary = () => watchSummary ?? null;
  const wearButton = find('wear-sync-button');
  if (wearButton && window.PodHoursWear?.postMessage) {
    wearButton.hidden = false;
    wearButton.addEventListener('click', () => {
      window.PodHoursWear.postMessage(JSON.stringify(watchSummary ?? null));
    });
  }
  find('leaderboard-nav').hidden = true;
  find('leaderboard').hidden = true;
  find('ranking-import-link').hidden = true;
  for (const link of document.querySelectorAll('a[href="#leaderboard"], .download-link')) link.hidden = true;
  window.dispatchEvent(new Event('podhours:report-state'));
} else {
  // 离线分析或查设备无需连接排行榜服务。
  const openBoard = () => {
    if (location.hash === '#leaderboard') refreshBoard();
  };
  window.addEventListener('hashchange', openBoard);
  openBoard();
}
window.addEventListener(localeEvent, () => {
  if (report) {
    const day = find('calendar-chart').querySelector('[aria-pressed="true"]')?.dataset.day;
    const all = deviceFilter.options[0];
    all.textContent = t('全部耳机');
    for (const option of deviceFilter.options) {
      const device = report.devices.find(({ id }) => id === option.value);
      if (device) option.textContent = deviceName(device.id, device.name);
    }
    find('loaded-report-summary').textContent = `${duration(report.totalSeconds)} · ${formatNumber(report.devices.length)} ${t('耳机')}`;
    renderReport(report);
    if (day) find('calendar-chart').querySelector(`[data-day="${day}"]`)?.click();
  }
  if (ranking) showRankingPreview(ranking);
  if (!inAndroidApp && location.hash === '#leaderboard') {
    if (insightsCache) renderInsights(insightsCache);
    loadBoard(activeScope);
  }
});
