const find = (id) => document.getElementById(id);
const scopes = { week: '周榜', month: '月榜', year: '年榜' };
const credentialKey = 'podhours.rank.credential';
const dayMs = 86_400_000;
const dateStart = find('date-start');
const dateEnd = find('date-end');
const deviceFilter = find('device-filter');
let worker;
let report;
let requestId = 0;
let dayRequest = 0;
let activeScope = 'month';
let boardRequest;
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

function duration(seconds) {
  const minutes = Math.floor((seconds || 0) / 60);
  if (!minutes && seconds > 0) return '不到 1 分钟';
  if (minutes < 60) return `${minutes} 分钟`;
  return `${Math.floor(minutes / 60)} 小时${minutes % 60 ? ` ${minutes % 60} 分钟` : ''}`;
}

function level(value) {
  return Number.isFinite(value) ? `${value.toFixed(1)} dB` : '—';
}

function metricBars(id, entries) {
  const container = find(id);
  const maximum = Math.max(...entries.map(([, value]) => value), 1);
  container.replaceChildren(...entries.map(([name, value]) => {
    const row = element('div', undefined, 'metric-bar');
    const track = element('div', undefined, 'metric-bar-track');
    const fill = element('div', undefined, 'metric-bar-fill');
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
  if (!entries.length) container.append(element('p', '所选范围暂无数据。'));
}

function dateBounds(value) {
  return {
    start: dateStart.value || (value.first != null ? dayKey(new Date(value.first)) : ''),
    end: dateEnd.value || (value.last != null ? dayKey(new Date(value.last - 1)) : ''),
  };
}

function columns(container, points, formatLabel = (key) => key) {
  const peak = Math.max(...points.map(([, value]) => value), 1);
  container.replaceChildren(...points.map(([key, seconds], index) => {
    const column = element('div', undefined, 'trend-column');
    const bar = element('div', undefined, 'trend-bar');
    bar.style.height = `${Math.max(2, 100 * seconds / peak)}%`;
    const interval = Math.ceil(points.length / 4);
    const label = index % interval === 0 || index === points.length - 1 ? formatLabel(key) : '';
    column.title = `${key} · ${duration(seconds)}`;
    column.setAttribute('aria-label', column.title);
    column.append(bar, element('span', label, 'trend-label'));
    return column;
  }));
}

function renderTrend(value, bounds) {
  const container = find('trend-chart');
  if (!bounds.start || !bounds.end) {
    container.replaceChildren(element('p', '所选范围暂无数据。'));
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
  columns(container, points, (key) => key.length === 10 ? key.slice(5) : key);
}

const clockTime = new Intl.DateTimeFormat('zh-CN', { hour: '2-digit', minute: '2-digit', hour12: false });

function sessionText({ start, end, duration: seconds, deviceName }, includeDate = false) {
  const date = includeDate ? `${dayKey(new Date(start))} ` : '';
  return `${date}${clockTime.format(start)} 至 ${clockTime.format(end)} · ${deviceName} · ${duration(seconds)}`;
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
    button.dataset.level = seconds ? String(Math.ceil(seconds / peak * 4)) : '0';
    button.title = `${day} · ${duration(seconds)}`;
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
  detail.textContent = `${dayKey(first)} 至 ${bounds.end}。选择日期查看时长。`;
}

function renderReport(value) {
  report = value;
  const bounds = dateBounds(value);
  const selectedDevice = value.devices.find(({ id }) => id === deviceFilter.value);
  find('report-title').textContent = selectedDevice ? `${selectedDevice.name}聆听报告` : '聆听报告';
  find('report-range').textContent = bounds.start && bounds.end ? `${bounds.start} 至 ${bounds.end}` : '全部记录';
  find('total-duration').textContent = duration(value.totalSeconds);
  find('active-days').textContent = `${value.activeDayCount} 天`;
  find('daily-average').textContent = duration(value.dailyAvgSeconds);
  find('average-volume').textContent = level(value.avgDb);
  find('high-volume').textContent = Number.isFinite(value.ge80Percent) ? `${value.ge80Percent.toFixed(1)}%` : '—';
  find('session-count').textContent = `${value.sessionCount} 次`;
  find('longest-session').textContent = duration(value.longestSessionSeconds);
  find('report-empty').hidden = value.totalSeconds > 0;
  find('report-content').hidden = !value.totalSeconds;
  find('export-csv').disabled = !value.totalSeconds;
  find('export-image').disabled = !value.totalSeconds;
  renderTrend(value, bounds);
  renderCalendar(value, bounds);
  metricBars('device-chart', value.devices
    .filter(({ id }) => !deviceFilter.value || id === deviceFilter.value)
    .map(({ name, totalSeconds }) => [name, totalSeconds]));
  metricBars('volume-chart', value.volumeBuckets.map(({ label, seconds }) => [label, seconds]));
  const hours = Array.from({ length: 24 }, (_, hour) => [`${String(hour).padStart(2, '0')}:00`, value.hourlyTotals[hour] || 0]);
  columns(find('hour-chart'), hours);
  metricBars('weekday-chart', [1, 2, 3, 4, 5, 6, 0].map((day) => [`星期${'日一二三四五六'[day]}`, value.weekdayTotals[day] || 0]));
  metricBars('source-chart', Object.entries(value.sourceTotals).sort((first, second) => second[1] - first[1]));
  const details = [
    ['活跃日平均', duration(value.activeDayAverage)],
    ['最长连续聆听', value.longestStreak ? `${value.longestStreak.days} 天` : '—'],
    ['最忙的一天', value.longestDay ? `${value.longestDay.day} · ${duration(value.longestDay.seconds)}` : '—'],
    ['时长最多的月份', value.bestMonth ? `${value.bestMonth.month} · ${duration(value.bestMonth.seconds)}` : '—'],
  ];
  find('report-details').replaceChildren(...details.map(([label, value]) => {
    const row = element('div');
    row.append(element('dt', label), element('dd', value));
    return row;
  }));
  const sessions = element('ul', undefined, 'day-sessions');
  sessions.append(...(value.recentSessions || []).map((session) => element('li', sessionText(session, true))));
  find('sessions-list').replaceChildren(sessions);
  const peakHour = hours.reduce((peak, hour) => hour[1] > peak[1] ? hour : peak);
  find('profile-label').textContent = `最常聆听的时段 · ${peakHour[0]}`;
  find('profile-detail').textContent = `所选日期的这个时段累计 ${duration(peakHour[1])}。`;
}

function filterReport() {
  dateEnd.setCustomValidity('');
  if (dateStart.value && dateEnd.value && dateEnd.value < dateStart.value) {
    dateEnd.setCustomValidity('结束日期必须晚于或等于开始日期。');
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
  find('import-status').textContent = message;
  find('import-progress').hidden = !importing;
  find('import-cancel').hidden = !importing;
}

function clearImport() {
  worker?.terminate();
  worker = undefined;
  report = undefined;
  ranking = undefined;
  rankingRequest += 1;
  resetFilters();
  setRangePreset(0);
  find('report').hidden = true;
  find('report-nav').hidden = true;
  find('ranking-form').hidden = true;
  find('ranking-import-link').hidden = false;
  find('ranking-consent').checked = false;
  find('ranking-preview').replaceChildren();
}

function importFile(file) {
  if (!file) return;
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
        find('report-range').textContent = data.message;
      } else if (data.operation === 'day' && data.requestId === dayRequest) {
        find('day-sessions').replaceChildren(element('li', data.message));
      } else if (data.operation === 'ranking' && data.requestId === rankingRequest) {
        rankingPreviewError(data.message);
      }
    } else if (data.type === 'result') {
      if (data.requestId === undefined) {
        importStatus('已完成本地分析。');
        deviceFilter.replaceChildren(new Option('全部耳机', ''), ...data.report.devices
          .map(({ id, name }) => new Option(name, id)));
        find('report').hidden = false;
        find('report-nav').hidden = false;
        find('ranking-form').hidden = false;
        find('ranking-import-link').hidden = true;
        refreshRankingPreview();
      } else if (data.requestId !== requestId) {
        return;
      }
      renderReport(data.report);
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
  find('leaderboard-period').textContent = `UTC ${scopes[scope]}`;
  status.textContent = '正在加载榜单…';
  empty.hidden = false;
  try {
    const { period, entries } = await api(`/api/v2/board/${scope}`, { signal: controller.signal });
    if (boardRequest !== controller) return;
    find('leaderboard-period').textContent = `${period} · UTC ${scopes[scope]}`;
    status.textContent = entries.length ? '' : '本期暂无参榜记录。';
    empty.hidden = entries.length > 0;
    rows.replaceChildren(...entries.map((entry) => {
      const row = element('tr');
      row.append(element('td', entry.rank), element('td', entry.nickname), element('td', duration(entry.minutes * 60)));
      return row;
    }));
  } catch {
    if (boardRequest !== controller) return;
    const retry = element('button', '重试', 'text-button');
    retry.type = 'button';
    retry.addEventListener('click', () => loadBoard(scope));
    status.replaceChildren(document.createTextNode('暂时无法加载榜单。 '), retry);
  }
}

async function refreshRankingPreview() {
  const current = worker;
  if (!current) return;
  const id = ++rankingRequest;
  ranking = undefined;
  find('ranking-submit').disabled = true;
  find('ranking-preview').textContent = '正在计算当前 UTC 周期…';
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
  const retry = element('button', '重新计算', 'text-button');
  retry.type = 'button';
  retry.addEventListener('click', refreshRankingPreview);
  find('ranking-preview').replaceChildren(document.createTextNode(`${message} `), retry);
}

function showRankingPreview(results) {
  ranking = results;
  const stats = Object.entries(scopes).map(([key, name]) =>
    element('span', `${name} ${duration(results[key].minutes * 60)}`));
  const eligible = Object.values(results).some(({ minutes }) => minutes > 0);
  find('ranking-preview').replaceChildren(...stats);
  if (!eligible) find('ranking-preview').append(element('p', '当前周期需累计至少 1 分钟才可参榜。'));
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
  feedback.textContent = '正在提交…';
  try {
    let credential;
    try {
      credential = getCredential() || createCredential();
    } catch {
      feedback.textContent = '浏览器无法保存参榜凭据。请允许本地存储后重试。';
      return;
    }
    find('ranking-delete').hidden = false;
    await api('/api/v2/entry', {
      method: 'PUT',
      headers: { Authorization: `Bearer ${credential}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ nickname: find('ranking-nickname').value.trim(), results: ranking }),
    });
    feedback.textContent = '已更新公开榜单。';
    find('ranking-consent').checked = false;
    loadBoard(activeScope);
  } catch (error) {
    const messages = {
      invalid_nickname: '昵称须为 1 至 24 个字符，并且不能包含控制字符。',
      invalid_minutes: '当前周期的聆听时长无效。请重新计算后提交。',
      period_changed: '榜单周期已更新，请确认新汇总后提交。',
    };
    feedback.textContent = messages[error.message] || '提交失败，请稍后重试。';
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
  if (!credential || rankingBusy || !confirm('退出排行榜并删除此浏览器提交的公开条目？')) return;
  rankingBusy = true;
  find('ranking-delete').disabled = true;
  find('ranking-submit').disabled = true;
  const feedback = find('ranking-feedback');
  try {
    await api('/api/v2/entry', { method: 'DELETE', headers: { Authorization: `Bearer ${credential}` } });
  } catch {
    feedback.textContent = '暂时无法退出排行榜，请稍后重试。';
    return;
  } finally {
    rankingBusy = false;
    find('ranking-delete').disabled = false;
    find('ranking-submit').disabled = !ranking || !Object.values(ranking).some(({ minutes }) => minutes > 0);
  }
  feedback.textContent = '已删除周、月、年榜公开条目。';
  localStorage.removeItem(credentialKey);
  find('ranking-delete').hidden = true;
  find('ranking-consent').checked = false;
  loadBoard(activeScope);
}

function download(blob, name) {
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
  const csv = ['日期,聆听秒数', ...rows.map(([day, seconds]) => `${day},${Math.round(seconds)}`)].join('\r\n');
  download(new Blob(['\uFEFF', csv], { type: 'text/csv;charset=utf-8' }), 'PodHours-每日聆听.csv');
}

function exportImage() {
  if (!report?.totalSeconds) return;
  const canvas = element('canvas');
  canvas.width = 1080;
  canvas.height = 1200;
  const context = canvas.getContext('2d');
  if (!context) return;
  context.fillStyle = '#11191b';
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.fillStyle = '#7de3c6';
  context.font = '600 42px system-ui, sans-serif';
  context.fillText('PodHours', 90, 140);
  context.fillStyle = '#f3f7f5';
  context.font = '700 70px system-ui, sans-serif';
  context.fillText('我的聆听报告', 90, 284);
  context.font = '35px system-ui, sans-serif';
  context.fillText(find('report-range').textContent, 90, 360, 900);
  context.fillStyle = '#7de3c6';
  context.font = '700 88px system-ui, sans-serif';
  context.fillText(duration(report.totalSeconds), 90, 585, 900);
  context.fillStyle = '#f3f7f5';
  context.font = '42px system-ui, sans-serif';
  context.fillText(`活跃 ${report.activeDayCount} 天 · 聆听 ${report.sessionCount} 次`, 90, 765, 900);
  context.fillText(`平均音量 ${level(report.avgDb)}`, 90, 856);
  context.font = '31px system-ui, sans-serif';
  context.fillText(location.host, 90, 1090);
  canvas.toBlob((blob) => {
    if (blob) download(blob, 'PodHours-聆听报告.png');
  }, 'image/png');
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
  find('import').scrollIntoView();
});
deviceFilter.addEventListener('change', filterReport);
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
  selectRange(0);
});
find('export-csv').addEventListener('click', exportCsv);
find('export-image').addEventListener('click', exportImage);
for (const button of document.querySelectorAll('[data-period]')) {
  button.addEventListener('click', () => loadBoard(button.dataset.period));
}
find('ranking-form').addEventListener('submit', joinBoard);
find('ranking-delete').addEventListener('click', leaveBoard);
find('ranking-delete').hidden = !getCredential();
loadBoard(activeScope);
