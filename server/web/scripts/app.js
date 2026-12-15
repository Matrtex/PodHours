// PodHours Web 工作台主入口：协调健康文件导入、报告渲染、设备目录、工具与公开榜单。

import { element, find } from './elements.js';
import { enhanceControls } from './form-controls.js';
import { installLiquidUI } from './liquid-ui.js';
import { navigateTo, setReportAvailable, viewEvent } from './navigation.js';
import { installLeaderboard, setRankingSource } from './leaderboard.js';
import { listeningPersona, openReportPoster } from './report-poster.js';
import { bindCatalogSuggestions, installCatalog } from './headphone-catalog.js';
import { installHeadphoneTools } from './headphone-tools.js';
import { inAndroidApp, inNativeApp } from './audio-devices.js';
import { installImportSources, saveAndroidReport } from './import-sources.js';
import { installVendorGuides } from './vendor-guides.js';
import {
  formatDuration as duration,
  formatNumber,
  installLanguage,
  locale,
  localeEvent,
  localizeStatus,
  t,
} from './locale.js';
import { installWorkspaceLock } from './workspace-lock.js';
import { installListeningBreak } from './listening-break.js';
import { generateSampleListeningData } from './sample-data.js';
import { clearReportFun, installReportFun, receiveDeviceCompare, renderReportFun, setReportTab } from './report-fun.js';
import { installDiagnosticsUI, logDiag, setDiagMetric } from './diagnostics.js';
import { installFeedbackUI } from './feedback.js';
import { installChangelogUI } from './changelog.js';
import { installDownloads, installHomePlatformBar } from './downloads.js';
import { installLocalAI } from './local-ai.js';
import { installPWA } from './pwa-install.js';
import {
  clearDateFormats,
  clockTime,
  columns,
  dateFormat,
  dateLabel,
  dateValue,
  dayKey,
  hideChartTooltip,
  level,
  metricBars,
  plusDays,
  rangeLabel,
  renderCalendar,
  renderTrend,
  setTrendStyle,
} from './report-charts.js';

const dateStart = find('date-start');
const dateEnd = find('date-end');
const deviceFilter = find('device-filter');
const deviceAliases = new Map();
const deviceDialog = find('device-dialog');
const deviceAliasInput = find('device-alias');
const suggestDeviceNames = bindCatalogSuggestions(deviceDialog, deviceAliasInput);
let worker;
let report;
let importSummary;
let watchSummary;
let requestId = 0;
let dayRequest = 0;
let compareRequest = 0;
let pendingReport = false;
let isSampleReport = false;

function dateBounds(value) {
  return {
    start: dateStart.value || (value.first != null ? dayKey(new Date(value.first)) : ''),
    end: dateEnd.value || (value.last != null ? dayKey(new Date(value.last - 1)) : ''),
  };
}

function deviceName(deviceId, originalName) {
  return deviceAliases.get(deviceId) ?? (originalName === '未知耳机' ? t(originalName) : originalName);
}

function sessionText({ start, end, duration: seconds, deviceId, deviceName: originalName }, includeDate = false) {
  const date = includeDate ? `${dateLabel(dayKey(new Date(start)))} ` : '';
  return `${date}${rangeLabel(clockTime(start), clockTime(end))} · ${deviceName(deviceId, originalName)} · ${duration(seconds)}`;
}

function handleCalendarDaySelect(day, seconds) {
  if (seconds) {
    worker.postMessage({
      type: 'day',
      requestId: ++dayRequest,
      deviceId: deviceFilter.value,
      start: dateValue(day).getTime(),
      end: plusDays(dateValue(day), 1).getTime(),
    });
  } else {
    dayRequest += 1;
  }
}

function renderReport(value) {
  pendingReport = false;
  find('report-content').inert = false;
  report = value;
  const bounds = dateBounds(value);
  if (inAndroidApp) {
    watchSummary =
      value.totalSeconds > 0 && bounds.start && bounds.end
        ? {
            start: bounds.start,
            end: bounds.end,
            seconds: Math.ceil(value.totalSeconds),
            activeDays: value.activeDayCount,
            sessions: value.sessionCount,
            averageDb: Number.isFinite(value.avgDb) ? Math.round(value.avgDb) : null,
          }
        : undefined;
    find('wear-sync-button').hidden = !watchSummary || !window.PodHoursWear?.postMessage;
  }
  const selectedDevice = (value.allDevices || value.devices).find(({ id }) => id === deviceFilter.value);
  find('report-title').textContent = selectedDevice
    ? `${deviceName(selectedDevice.id, selectedDevice.name)} · ${t('聆听报告')}`
    : t('聆听报告');
  find('device-rename').hidden = !selectedDevice;
  find('report-range').textContent =
    bounds.start && bounds.end ? rangeLabel(dateLabel(bounds.start), dateLabel(bounds.end)) : t('全部记录');
  find('total-duration').textContent = duration(value.totalSeconds);
  find('active-days').textContent = formatNumber(value.activeDayCount, { style: 'unit', unit: 'day' });
  find('daily-average').textContent = duration(value.dailyAvgSeconds);
  find('average-volume').textContent = level(value.avgDb);
  find('high-volume').textContent =
    value.measuredSeconds > 0 && Number.isFinite(value.ge80Percent)
      ? formatNumber(value.ge80Percent / 100, { style: 'percent', minimumFractionDigits: 1, maximumFractionDigits: 1 })
      : '—';
  find('session-count').textContent = formatNumber(value.sessionCount);
  find('longest-session').textContent = duration(value.longestSessionSeconds);
  find('report-empty').hidden = value.totalSeconds > 0;
  find('report-content').hidden = !value.totalSeconds;
  find('export-csv').disabled = !value.totalSeconds;
  find('export-image').disabled = !value.totalSeconds;
  if (!value.totalSeconds) return;
  renderTrend(value, bounds);
  dayRequest += 1;
  renderCalendar(value, bounds, handleCalendarDaySelect);
  metricBars(
    'device-chart',
    value.devices
      .filter(({ id }) => !deviceFilter.value || id === deviceFilter.value)
      .map(({ id, name, totalSeconds }) => [deviceName(id, name), totalSeconds])
  );
  metricBars(
    'volume-chart',
    value.volumeBuckets.map(({ label, seconds }) => [label, seconds]),
    { markLoud: true }
  );
  const hours = Array.from({ length: 24 }, (_, hour) => [hour, value.hourlyTotals[hour] || 0]);
  columns(find('hour-chart'), hours, (hour) => clockTime(new Date(2026, 0, 1, hour)));
  const weekday = dateFormat('weekday', { weekday: 'long', timeZone: 'UTC' });
  metricBars(
    'weekday-chart',
    [1, 2, 3, 4, 5, 6, 0].map((day) => [weekday.format(Date.UTC(2026, 0, 4 + day)), value.weekdayTotals[day] || 0])
  );
  metricBars(
    'source-chart',
    Object.entries(value.sourceTotals).sort((first, second) => second[1] - first[1])
  );
  const details = [
    [t('活跃日平均'), duration(value.activeDayAverage)],
    [
      t('最长连续聆听'),
      value.longestStreak ? formatNumber(value.longestStreak.days, { style: 'unit', unit: 'day' }) : '—',
    ],
    [
      t('最忙的一天'),
      value.longestDay ? `${dateLabel(value.longestDay.day)} · ${duration(value.longestDay.seconds)}` : '—',
    ],
    [
      t('时长最多的月份'),
      value.bestMonth ? `${dateLabel(value.bestMonth.month)} · ${duration(value.bestMonth.seconds)}` : '—',
    ],
  ];
  find('report-details').replaceChildren(
    ...details.map(([label, value]) => {
      const row = element('div');
      row.append(element('dt', label), element('dd', value));
      return row;
    })
  );
  const sessions = element('ul', undefined, 'day-sessions');
  sessions.append(...(value.recentSessions || []).map((session) => element('li', sessionText(session, true))));
  find('sessions-list').replaceChildren(sessions);
  const profile = listeningPersona(value);
  find('profile-label').textContent = profile.title;
  find('profile-detail').replaceChildren(...profile.traits.map((trait) => element('span', trait, 'trait-pill')));
  renderReportFun(value, deviceAliases);
  localAI.setReport(value);
}

function saveDeviceName(alias) {
  const device = (report?.allDevices || report?.devices || []).find(({ id }) => id === deviceFilter.value);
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
    // 非法日期范围提前返回，不把当前报告锁死在 inert / pendingReport 状态
    dateEnd.setCustomValidity(t('结束日期必须晚于或等于开始日期。'));
    find('report-range').textContent = dateEnd.validationMessage;
    dateEnd.reportValidity();
    return;
  }
  // 筛选变化时立即停用上一份报告的导出和手表同步，避免旧结果带上新日期。
  requestId += 1;
  dayRequest += 1;
  pendingReport = true;
  watchSummary = undefined;
  find('wear-sync-button').hidden = true;
  find('device-rename').hidden = true;
  find('export-csv').disabled = true;
  find('export-image').disabled = true;
  find('report-content').inert = true;
  find('report-range').textContent = '…';
  worker?.postMessage({
    type: 'report',
    deviceId: deviceFilter.value,
    start: dateStart.value ? dateValue(dateStart.value).getTime() : undefined,
    end: dateEnd.value ? plusDays(dateValue(dateEnd.value), 1).getTime() : undefined,
    requestId,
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
    // 历史导出文件的快捷范围以该份数据的导出日为准。
    const anchor = new Date(report.exportDate);
    dateEnd.value = dayKey(anchor);
    dateStart.value = dayKey(plusDays(anchor, 1 - days));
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

function closeReportDialogs() {
  if (deviceDialog.open) deviceDialog.close();
  const poster = find('poster-dialog');
  if (poster.open) poster.close();
  hideChartTooltip();
}

window.addEventListener('podhours:workspace-locked', closeReportDialogs);
window.addEventListener(viewEvent, closeReportDialogs);

function clearImport() {
  importSources.clear();
  worker?.terminate();
  worker = undefined;
  report = undefined;
  importSummary = undefined;
  watchSummary = undefined;
  isSampleReport = false;
  deviceAliases.clear();
  closeReportDialogs();
  deviceAliasInput.value = '';
  deviceFilter.replaceChildren(new Option(t('全部耳机'), ''));
  clearReportFun();
  localAI.setReport(null);
  for (const node of document.querySelectorAll(
    '#report-content :is(.day-sessions, .metric-bars, .trend-chart, .calendar-chart), #report-details, #profile-detail'
  )) {
    node.replaceChildren();
  }
  const sampleBanner = find('sample-report-note');
  if (sampleBanner) sampleBanner.hidden = true;
  setRankingSource(undefined);
  resetFilters();
  setRangePreset(0);
  find('loaded-report-banner').hidden = true;
  find('loaded-report-summary').textContent = '';
  setReportAvailable(false);
}

function renderImportSummary() {
  const base = `${duration(importSummary.seconds)} · ${formatNumber(importSummary.devices)} ${t('耳机')}`;
  find('loaded-report-summary').textContent = isSampleReport ? `${base} · ${t('示例数据')}` : base;
}

function attachWorkerHandlers(current, { sampleMode = false, startedAt = performance.now() } = {}) {
  current.onmessage = ({ data }) => {
    if (worker !== current) return;
    const progress = find('import-progress');
    if (data.type === 'progress') {
      progress.value = Number(data.progress) * progress.max;
    } else if (data.type === 'error') {
      logDiag('ERROR', sampleMode ? 'SampleWorker' : 'ImportWorker', data.message);
      if (data.operation === 'import' || data.operation === 'sample') {
        clearImport();
        importStatus(data.message);
      } else if (data.operation === 'report' && data.requestId === requestId) {
        pendingReport = false;
        find('report-content').inert = false;
        find('export-csv').disabled = !report?.totalSeconds;
        find('export-image').disabled = !report?.totalSeconds;
        find('report-range').textContent = t(data.message);
      } else if (data.operation === 'day' && data.requestId === dayRequest) {
        find('day-sessions').replaceChildren(element('li', t(data.message)));
      }
    } else if (data.type === 'result') {
      const firstReport = data.requestId === undefined;
      if (firstReport) {
        const elapsed = Math.max(1, Math.round(performance.now() - startedAt));
        setDiagMetric({ lastImportMs: elapsed, lastSampleCount: data.report.sessionCount || 0, isSample: sampleMode });
        logDiag(
          'PERF',
          sampleMode ? 'SampleReport' : 'HealthImport',
          `报告生成完成：${data.report.devices.length} 副耳机，${data.report.sessionCount} 次会话，耗时 ${elapsed} ms`
        );
        importStatus(sampleMode ? '当前正在浏览内置示例报告（模拟 180 天记录，不参与公开榜单）。' : '已完成本地分析。');
        deviceFilter.replaceChildren(
          new Option(t('全部耳机'), ''),
          ...data.report.devices.map(({ id, name }) => new Option(deviceName(id, name), id))
        );
        setReportAvailable(true);
        find('loaded-report-banner').hidden = false;
        const sampleBanner = find('sample-report-note');
        if (sampleBanner) sampleBanner.hidden = !sampleMode;
        importSummary = { seconds: data.report.totalSeconds, devices: data.report.devices.length };
        renderImportSummary();
        setRankingSource(sampleMode ? undefined : current);
      } else if (data.requestId !== requestId) {
        return;
      }
      renderReport(data.report);
      if (firstReport) setReportTab('overview');
      if (firstReport && !find('import').hidden) navigateTo('report');
    } else if (data.type === 'day' && data.requestId === dayRequest) {
      find('day-sessions').replaceChildren(...data.sessions.map((session) => element('li', sessionText(session))));
    } else if (data.type === 'compareResult' && data.requestId === compareRequest) {
      receiveDeviceCompare(data.first, data.second);
    }
  };
  current.onerror = () => {
    if (worker !== current) return;
    clearImport();
    importStatus('健康文件分析器加载失败，请刷新页面后重试。');
  };
}

function importFile(file) {
  if (!file || document.documentElement.classList.contains('workspace-restricted') || !find('import-progress').hidden)
    return;
  clearImport();
  isSampleReport = false;
  const progress = find('import-progress');
  progress.value = 0;
  importStatus('正在本地读取健康文件…', true);
  const startedAt = performance.now();
  const current = new Worker(new URL('./import.js', import.meta.url), { type: 'module' });
  worker = current;
  attachWorkerHandlers(current, { sampleMode: false, startedAt });
  current.postMessage({ type: 'import', file });
}

function loadSampleReport() {
  if (document.documentElement.classList.contains('workspace-restricted') || !find('import-progress').hidden) return;
  clearImport();
  isSampleReport = true;
  importStatus('正在载入示例报告…', true);
  const startedAt = performance.now();
  const current = new Worker(new URL('./import.js', import.meta.url), { type: 'module' });
  worker = current;
  attachWorkerHandlers(current, { sampleMode: true, startedAt });
  const sample = generateSampleListeningData();
  current.postMessage({ type: 'sample', rows: sample.rows, exportDate: sample.exportDate });
}

function loadNativeSessions(rows) {
  if (
    !Array.isArray(rows) ||
    !rows.length ||
    document.documentElement.classList.contains('workspace-restricted') ||
    !find('import-progress').hidden
  )
    return;
  clearImport();
  isSampleReport = false;
  importStatus('正在本地读取健康文件…', true);
  const startedAt = performance.now();
  const current = new Worker(new URL('./import.js', import.meta.url), { type: 'module' });
  worker = current;
  attachWorkerHandlers(current, { sampleMode: false, startedAt });
  current.postMessage({ type: 'nativeSessions', rows, exportDate: Date.now() });
}

function download(blob, name) {
  if (inNativeApp && window.PodHoursSave) {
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
  if (!report?.totalSeconds || pendingReport) return;
  const rows = Object.entries(report.dailyTotals).sort(([first], [second]) => first.localeCompare(second));
  const csv = [t('日期,聆听秒数'), ...rows.map(([day, seconds]) => `${day},${Math.round(seconds)}`)].join('\r\n');
  download(new Blob(['\uFEFF', csv], { type: 'text/csv;charset=utf-8' }), t('PodHours-每日聆听.csv'));
}

function exportImage() {
  if (!report?.totalSeconds || pendingReport) return;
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
  navigateTo('import');
});
find('banner-clear-import')?.addEventListener('click', () => {
  clearImport();
  importStatus('已清除本次导入。');
});
deviceFilter.addEventListener('change', filterReport);
find('device-rename').addEventListener('click', () => {
  const device = (report?.allDevices || report?.devices || []).find(({ id }) => id === deviceFilter.value);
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
find('load-sample-report')?.addEventListener('click', loadSampleReport);
for (const btn of document.querySelectorAll('[data-trend-style]')) {
  btn.addEventListener('click', () => {
    setTrendStyle(btn.dataset.trendStyle);
    for (const item of document.querySelectorAll('[data-trend-style]')) {
      item.setAttribute('aria-pressed', String(item === btn));
    }
    if (report) renderTrend(report, dateBounds(report));
  });
}
installLanguage();
enhanceControls(document);
installLiquidUI();
installWorkspaceLock();
installDiagnosticsUI();
installFeedbackUI();
installChangelogUI();
installHomePlatformBar();
installDownloads();
installLeaderboard();
installCatalog();
installHeadphoneTools();
installListeningBreak();
installReportFun((firstId, secondId) => {
  if (!worker) return;
  compareRequest += 1;
  worker.postMessage({
    type: 'compareDevices',
    firstId,
    secondId,
    start: dateStart.value ? dateValue(dateStart.value).getTime() : undefined,
    end: dateEnd.value ? plusDays(dateValue(dateEnd.value), 1).getTime() : undefined,
    requestId: compareRequest,
  });
});
const localAI = installLocalAI();
installPWA();
installVendorGuides();
const importSources = installImportSources(importFile, loadNativeSessions, download);
if (inAndroidApp) {
  // Android 在用户点击同步时读取当前已显示报告的汇总字段。
  window.podHoursWearSummary = () => watchSummary ?? null;
  find('wear-sync-button').addEventListener('click', () => {
    if (watchSummary) window.PodHoursWear.postMessage(JSON.stringify(watchSummary));
  });
}
window.addEventListener(localeEvent, () => {
  clearDateFormats();
  if (report) {
    const day = find('calendar-chart').querySelector('[aria-pressed="true"]')?.dataset.day;
    const all = deviceFilter.options[0];
    all.textContent = t('全部耳机');
    const devices = new Map((report.allDevices || report.devices).map((device) => [device.id, device]));
    for (const option of deviceFilter.options) {
      const device = devices.get(option.value);
      if (device) option.textContent = deviceName(device.id, device.name);
    }
    renderImportSummary();
    if (pendingReport) return;
    renderReport(report);
    if (day) find('calendar-chart').querySelector(`[data-day="${day}"]`)?.click();
  }
});
