// 多来源导入入口与本地录音/宿主导入桥接。

import {
  bluetoothBattery,
  browserOutputs,
  canChooseOutput,
  healthBridge,
  hostName,
  inAndroidApp,
  inHarmonyApp,
  inNativeApp,
  platformName,
} from './audio-devices.js';
import { deviceCopy } from './device-source-copy.js';
import { formatDuration, formatNumber, localeEvent, localizeStatus, t } from './locale.js';
import { currentViewId, viewEvent } from './navigation.js';

export async function saveAndroidReport(blob, filename) {
  const bridge = window.PodHoursSave;
  if (!bridge || !blob.size || blob.size > 8 * 1024 * 1024) {
    localizeStatus(document.getElementById('report-export-status'), '无法保存报告。请更新系统 WebView 或缩小文件。');
    return;
  }
  try {
    const bytes = new Uint8Array(await blob.arrayBuffer());
    const send = (message) => bridge.postMessage(JSON.stringify(message));
    send({ stage: 'start', filename, mime: blob.type.split(';', 1)[0], size: bytes.byteLength });
    // 分块通过原生同源通道传输，保存位置由系统文件选择器授权（Android 与 HarmonyOS 共用协议）。
    for (let index = 0; index < bytes.length; index += 12_288) {
      const chunk = bytes.subarray(index, index + 12_288);
      send({ stage: 'chunk', data: btoa(String.fromCharCode(...chunk)) });
    }
    send({ stage: 'finish' });
  } catch {
    localizeStatus(document.getElementById('report-export-status'), '无法保存报告。请更新系统 WebView 或缩小文件。');
  }
}

function action(parent, onClick, primary = false) {
  const button = document.createElement('button');
  button.type = 'button';
  button.className = `button button-${primary ? 'primary' : 'secondary'} button-small`;
  button.addEventListener('click', onClick);
  parent.append(button);
  return button;
}

function installPlayback(bridge, actions, reading, title, onLoadNativeSessions, onDownload) {
  const clock = document.createElement('p');
  clock.setAttribute('role', 'timer');
  clock.dir = 'auto';
  const savedInfo = document.createElement('p');
  savedInfo.className = 'muted';
  savedInfo.hidden = true;
  reading.append(clock, savedInfo);

  const toggle = action(actions, () => bridge.postMessage(running ? 'stop' : 'start'), true);
  const loadSaved = action(actions, () => {
    pendingExportAction = 'load';
    bridge.postMessage('export');
  });
  const exportSaved = action(actions, () => {
    pendingExportAction = 'download';
    bridge.postMessage('export');
  });
  const reset = action(actions, () => bridge.postMessage('reset'));

  let running = false;
  let playing = false;
  let seconds = 0;
  let activeDevice = '';
  let estimatedDb = null;
  let savedCount = 0;
  let savedSeconds = 0;
  let pendingExportAction = null;

  function render() {
    const copy = deviceCopy();
    toggle.textContent = running ? copy.pause : copy.start;
    loadSaved.textContent = t('载入本机记录');
    exportSaved.textContent = t('导出记录 .json');
    reset.textContent = copy.reset;
    const hasSaved = savedCount > 0 || savedSeconds > 0;
    loadSaved.hidden = !hasSaved;
    exportSaved.hidden = !hasSaved;
    reset.hidden = running || (!seconds && !hasSaved);
    clock.hidden = !running && !seconds;

    const time = [Math.floor(seconds / 3600), Math.floor(seconds / 60) % 60, seconds % 60]
      .map((n) => String(n).padStart(2, '0'))
      .join(':');
    const state = !running ? copy.paused : playing ? copy.playing : copy.waiting;
    const parts = [state];
    if (activeDevice) parts.push(activeDevice);
    if (Number.isFinite(estimatedDb)) parts.push(`~${Math.round(estimatedDb)} dB`);
    parts.push(time);
    clock.textContent = parts.join(' · ');

    if (hasSaved) {
      savedInfo.hidden = false;
      savedInfo.textContent = t('本机已累计记录 {count} 段耳机聆听（约 {duration}，按系统媒体音量估算）', {
        count: formatNumber(savedCount),
        duration: formatDuration(savedSeconds),
      });
    } else {
      savedInfo.hidden = true;
    }
  }

  bridge.onmessage = ({ data }) => {
    try {
      const snapshot = JSON.parse(data);
      if (snapshot.type === 'sessions' && Array.isArray(snapshot.sessions)) {
        const mode = pendingExportAction;
        pendingExportAction = null;
        if (mode === 'download' && onDownload) {
          const payload = JSON.stringify(
            {
              schema: 'podhours-sessions-v1',
              vendor: inHarmonyApp ? 'HarmonyOS' : 'Android',
              host: snapshot.host || platformName(),
              exportedAt: new Date().toISOString(),
              sessions: snapshot.sessions,
            },
            null,
            2
          );
          onDownload(new Blob([payload], { type: 'application/json;charset=utf-8' }), 'PodHours-Local-Sessions.json');
        } else if (onLoadNativeSessions) {
          onLoadNativeSessions(snapshot.sessions);
        }
        return;
      }
      title.textContent = snapshot.host || (inHarmonyApp ? 'HarmonyOS' : 'Android');
      running = Boolean(snapshot.running);
      playing = Boolean(snapshot.playing);
      seconds = Number(snapshot.seconds) || 0;
      activeDevice = snapshot.activeDevice || '';
      estimatedDb = Number.isFinite(snapshot.estimatedDb) ? Number(snapshot.estimatedDb) : null;
      savedCount = Number(snapshot.savedCount) || 0;
      savedSeconds = Number(snapshot.savedSeconds) || 0;
      render();
    } catch {
      // 忽略异常桥接帧
    }
  };
  bridge.postMessage('status');
  render();
  window.addEventListener(localeEvent, render);
  return { stop: () => bridge.postMessage('stop') };
}

function installNativeHealth(bridge, actions, reading) {
  const summaryLine = document.createElement('p');
  summaryLine.className = 'health-summary-chip';
  summaryLine.hidden = true;
  reading.append(summaryLine);

  const readBtn = action(actions, () => bridge.postMessage('read'));
  const vendorBtn = action(actions, () => bridge.postMessage('open_vendor_health'));

  let state = {
    provider: inHarmonyApp ? 'Health Service Kit' : 'Health Connect',
    vendorName: '',
    available: true,
    note: '',
    stepsAvg: 0,
    sleepHours: 0,
    restingHr: 0,
    days: 0,
  };

  function render() {
    readBtn.textContent = t(inHarmonyApp ? '读取鸿蒙健康摘要' : '读取 Health Connect');
    vendorBtn.textContent = state.vendorName ? t('打开 {vendor}', { vendor: state.vendorName }) : t('打开厂商健康 App');

    const metrics = [];
    if (state.stepsAvg > 0) metrics.push(t('日均 {steps} 步', { steps: formatNumber(Math.round(state.stepsAvg)) }));
    if (state.sleepHours > 0) metrics.push(t('睡眠 {hours}h', { hours: state.sleepHours.toFixed(1) }));
    if (state.restingHr > 0) metrics.push(t('静息心率 {hr} bpm', { hr: Math.round(state.restingHr) }));

    if (metrics.length) {
      summaryLine.hidden = false;
      summaryLine.textContent = `${state.provider}${state.days ? ` (${state.days}d)` : ''} · ${metrics.join(' · ')}`;
    } else if (state.note) {
      summaryLine.hidden = false;
      summaryLine.textContent = state.note;
    } else {
      summaryLine.hidden = true;
    }
  }

  bridge.onmessage = ({ data }) => {
    try {
      const payload = JSON.parse(data);
      state = { ...state, ...payload };
      render();
    } catch {
      // 忽略异常消息
    }
  };
  bridge.postMessage('status');
  render();
  window.addEventListener(localeEvent, render);
}

export function installImportSources(importFile, onLoadNativeSessions, onDownload) {
  const panel = document.getElementById('device-source');
  const input = document.getElementById('health-file');
  const ios = platformName() === 'iOS / iPadOS';
  const browser = !inNativeApp && location.protocol !== 'podhours:';
  const playback = inNativeApp && window.PodHoursPlayback?.postMessage ? window.PodHoursPlayback : null;
  const reading = document.createElement('div');
  reading.className = 'source-reading';
  const title = document.createElement('strong');
  title.dir = 'auto';
  title.textContent = platformName() || t('本机与音频输出');
  if (!playback) {
    void hostName().then((name) => {
      if (name) title.textContent = name;
    });
  }
  const explanation = document.createElement('p');
  explanation.className = 'muted';
  reading.append(title, explanation);
  const actions = document.createElement('div');
  actions.className = 'source-actions';
  const status = document.createElement('p');
  status.className = 'status-message';
  status.setAttribute('role', 'status');
  panel.append(reading, actions, status);
  panel.hidden = false;

  const meter = playback ? installPlayback(playback, actions, reading, title, onLoadNativeSessions, onDownload) : null;
  if (healthBridge) installNativeHealth(healthBridge, actions, reading);

  const open = document.createElement('a');
  open.className = 'button button-secondary button-small';
  open.href = ios ? 'podsstats://today' : '/tools';
  if (ios || inNativeApp || !navigator.mediaDevices?.enumerateDevices) actions.append(open);
  const scan = action(actions, () => run(readOutputs, '无法读取输出，请在系统中确认。'));
  scan.hidden = inNativeApp || (!canChooseOutput && !navigator.mediaDevices?.enumerateDevices);
  const battery = action(actions, () => run(readBattery, 'batteryError'));
  battery.hidden = !browser || !isSecureContext || !navigator.bluetooth?.requestDevice;
  const reread = action(actions, () => run((signal) => readFile(handle, signal), 'fileError'));
  let usePicker = browser && isSecureContext && typeof window.showOpenFilePicker === 'function';
  let handle;
  let importing = false;
  let pending;
  let message = '';
  let value;

  function render() {
    const copy = deviceCopy();
    explanation.textContent = copy.message(meter ? 'timer' : ios ? 'ios' : 'history');
    open.textContent = ios ? copy.open : t('耳机工具');
    scan.textContent = t(canChooseOutput ? '选择输出' : '检测设备');
    battery.textContent = copy.battery;
    reread.textContent = copy.reread;
    reread.hidden = !handle;
    input.disabled = Boolean(pending || importing);
    for (const button of actions.querySelectorAll('button')) button.disabled = input.disabled;
    status.hidden = !message;
    if (message === 'battery') {
      status.textContent = `${value.name} · ${formatNumber(value.percent / 100, { style: 'percent' })}`;
    } else if (message === 'batteryError' || message === 'fileError') {
      status.textContent = copy.message(message);
    } else {
      status.textContent = t(message, { value });
    }
  }

  function show(text, detail) {
    message = text;
    value = detail;
    render();
  }

  function locked() {
    return document.documentElement.classList.contains('workspace-restricted');
  }

  // 选择器可能在应用锁生效、切换页面或拖入另一个文件之后才返回。
  async function run(operation, failure) {
    if (pending || importing || locked()) return;
    pending = new AbortController();
    const { signal } = pending;
    show('');
    try {
      await operation(signal);
    } catch (error) {
      if (signal.aborted || error.name === 'AbortError') return;
      if (failure === 'fileError') {
        handle = undefined;
        usePicker = false;
      }
      show(failure);
    } finally {
      if (!signal.aborted) {
        pending = undefined;
        render();
      }
    }
  }

  async function readOutputs(signal) {
    const devices = canChooseOutput ? await navigator.mediaDevices.selectAudioOutput() : await browserOutputs();
    if (signal.aborted) return;
    const labels = canChooseOutput ? devices.label : devices.join(' · ');
    show(labels ? '可用输出 · {value}' : '浏览器未提供音频输出名称。', labels);
  }

  async function readBattery(signal) {
    const result = await bluetoothBattery(signal);
    if (!signal.aborted && result) show('battery', result);
  }

  async function readFile(selected, signal) {
    const file = await selected.getFile();
    if (signal.aborted || locked()) return;
    importFile(file);
    // importFile 同步清除上一份报告，随后仅将新句柄保存在当前页内存。
    handle = selected;
    render();
  }

  input.addEventListener('click', (event) => {
    if (locked() || pending || importing) {
      event.preventDefault();
      return;
    }
    if (!usePicker) return;
    event.preventDefault();
    void run(async (signal) => {
      const [selected] = await window.showOpenFilePicker({
        types: [
          {
            description: 'Health Data Archive',
            accept: {
              'application/zip': ['.zip'],
              'application/xml': ['.xml'],
              'application/json': ['.json'],
              'text/csv': ['.csv'],
            },
          },
        ],
        multiple: false,
      });
      if (!signal.aborted) await readFile(selected, signal);
    }, 'fileError');
  });

  function cancelPending() {
    pending?.abort();
    pending = undefined;
    show('');
  }

  function clear() {
    handle = undefined;
    cancelPending();
    // 文件更换和清除只暂停独立的媒体计时，用户仍可查看、继续或清零。
    meter?.stop();
  }

  window.addEventListener(viewEvent, () => {
    if (currentViewId() !== 'import') {
      cancelPending();
      meter?.stop();
    }
  });
  window.addEventListener('pagehide', clear);
  window.addEventListener('podhours:workspace-locked', clear);
  window.addEventListener(localeEvent, render);
  render();
  return {
    clear,
    setBusy(value) {
      importing = value;
      render();
    },
  };
}
