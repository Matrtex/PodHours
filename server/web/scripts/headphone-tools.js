// 耳机实用工具面板：降噪主观对比、耳塞贴合度测试与除尘护理提醒。

import { audioBridge, browserOutputs, canChooseOutput, hostName } from './audio-devices.js';
import { HeadphonePlayer } from './headphone-player.js';
import { installListeningLab } from './listening-lab.js';
import { formatNumber, locale, localeEvent, localizeStatus, t } from './locale.js';
import { currentViewId, viewEvent } from './navigation.js';

const find = (id) => document.getElementById(id);
const inTools = () => currentViewId() === 'tools';

function installNoiseCheck() {
  const off = find('anc-off');
  const on = find('anc-on');
  const reset = find('noise-reset');
  const result = find('noise-result');
  const selected = (group) => group.querySelector('input:checked');

  function compare() {
    reset.disabled = !selected(off);
    on.disabled = !selected(off);
    if (!selected(on)) {
      result.textContent = '';
      return;
    }
    const difference = Number(selected(off).value) - Number(selected(on).value);
    if (difference === 0) {
      result.textContent = t('两次评分相同。请确认降噪模式后重试。');
      return;
    }
    const message =
      difference > 0 ? '主观响度降低了 {value} 分。' : '主观响度升高了 {value} 分。请检查模式和耳塞密封。';
    result.textContent = t(message, { value: formatNumber(Math.abs(difference)) });
  }

  for (const group of [off, on]) {
    const scale = document.createElement('div');
    scale.className = 'noise-options';
    for (let value = 0; value <= 10; value++) {
      const label = document.createElement('label');
      const radio = document.createElement('input');
      radio.type = 'radio';
      radio.name = group.id;
      radio.value = String(value);
      label.append(radio, String(value));
      scale.append(label);
    }
    group.append(scale);
    group.addEventListener('change', () => {
      if (group === off && selected(on)) selected(on).checked = false;
      compare();
    });
  }
  reset.addEventListener('click', () => {
    for (const input of find('noise-check').querySelectorAll('input')) input.checked = false;
    compare();
  });
  window.addEventListener(localeEvent, compare);
}

function installListeningChecks() {
  const player = new HeadphonePlayer();
  const confirmed = find('confirm-audio');
  const removed = find('confirm-sweep');
  const stopButton = find('stop-sample');
  const status = find('sample-status');
  const result = find('fit-result');
  const ears = [...document.querySelectorAll('[data-ear]')];
  let sinkId = '';

  function showResult() {
    const verdicts = ears.map((ear) => ear.querySelector('input:checked')?.value);
    result.textContent = '';
    if (verdicts.includes('adjust')) result.textContent = t('调整耳塞角度或换个尺寸，再试听标记的一侧。');
    else if (verdicts.every((value) => value === 'good')) result.textContent = t('左右两侧均已确认贴合。');
  }

  function stop(message = '') {
    player.stop();
    find('start-sweep').disabled = !removed.checked;
    find('stop-sweep').disabled = true;
    localizeStatus(find('sweep-status'), message);
    stopButton.disabled = true;
    for (const ear of ears) {
      ear.querySelector('button').disabled = !confirmed.checked;
      ear.classList.remove('playing');
    }
    localizeStatus(status, message);
  }

  function clearVerdict(ear) {
    for (const input of ear.querySelectorAll('input')) {
      input.checked = false;
      input.disabled = true;
    }
    showResult();
  }

  function reset() {
    confirmed.checked = false;
    removed.checked = false;
    stop();
    ears.forEach(clearVerdict);
  }

  function listen(ear) {
    if (!confirmed.checked || !inTools() || document.hidden) return;
    clearVerdict(ear);
    const side = ear.dataset.ear;
    stopButton.disabled = false;
    for (const item of ears) item.querySelector('button').disabled = true;
    ear.classList.add('playing');
    localizeStatus(status, side === 'left' ? '正在试听左耳…' : '正在试听右耳…');
    player.play(
      side,
      sinkId,
      () => {
        stop();
        for (const input of ear.querySelectorAll('input')) input.disabled = false;
      },
      failed
    );
  }

  function failed() {
    stop('无法播放，请检查系统输出和浏览器音频权限。');
  }
  removed.addEventListener('change', () => stop());
  find('start-sweep').addEventListener('click', () => {
    if (!removed.checked || !inTools() || document.hidden) return;
    find('start-sweep').disabled = true;
    find('stop-sweep').disabled = false;
    localizeStatus(find('sweep-status'), '正在扫频…');
    player.play('sweep', sinkId, () => stop('播放已停止。'), failed);
  });
  find('stop-sweep').addEventListener('click', () => stop('播放已停止。'));
  for (const ear of ears) {
    ear.querySelector('button').addEventListener('click', () => listen(ear));
    for (const [value, text] of [
      ['good', '贴合良好'],
      ['adjust', '需要调整'],
    ]) {
      const label = document.createElement('label');
      const radio = document.createElement('input');
      radio.type = 'radio';
      radio.name = `fit-${ear.dataset.ear}`;
      radio.value = value;
      const caption = document.createElement('span');
      localizeStatus(caption, text);
      label.append(radio, caption);
      ear.append(label);
    }
    ear.addEventListener('change', showResult);
  }
  reset();
  confirmed.addEventListener('change', () => (confirmed.checked ? stop() : reset()));
  stopButton.addEventListener('click', () => stop('播放已停止。'));
  find('fit-reset').addEventListener('click', reset);
  window.addEventListener(localeEvent, showResult);
  return {
    reset,
    changeOutput(id) {
      sinkId = id;
      reset();
    },
  };
}

function installCareCheck() {
  const key = 'podhours.web.lastHeadphoneCare';
  const steps = [...find('care-check').querySelectorAll('input:not(#confirm-sweep)')];
  const save = find('save-care');
  let timestamp;
  function render() {
    const saved = timestamp > 0 && Number.isFinite(new Date(timestamp).getTime());
    find('care-history').hidden = !saved;
    if (saved) {
      const value = new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeStyle: 'short' }).format(timestamp);
      find('care-date').textContent = t('最近护理 · {value}', { value });
    }
    save.disabled = !steps.every((input) => input.checked);
  }
  function update(value) {
    try {
      if (value) localStorage.setItem(key, String(value));
      else localStorage.removeItem(key);
      localizeStatus(find('care-status'), '');
    } catch {
      if (!value) {
        localizeStatus(find('care-status'), '无法清除护理记录，请检查本机存储权限。');
        return;
      }
      localizeStatus(find('care-status'), '仅在本次会话中保留护理时间。');
    }
    timestamp = value;
    render();
  }
  try {
    timestamp = Number(localStorage.getItem(key));
  } catch {
    localizeStatus(find('care-status'), '仅在本次会话中保留护理时间。');
  }
  render();
  for (const input of steps) input.addEventListener('change', render);
  save.addEventListener('click', () => {
    for (const input of steps) input.checked = false;
    update(Date.now());
  });
  find('forget-care').addEventListener('click', () => update(null));
  window.addEventListener(localeEvent, render);
}

function installDevices(listening) {
  const scan = find('scan-outputs');
  const choose = find('choose-output');
  const status = find('output-status');
  let sequence = 0;
  let selection;
  let scanning = false;

  function display({ host, media = [], available }) {
    find('tool-host').textContent = host;
    const output = selection?.label || media.join(' · ');
    localizeStatus(find('tool-output'), output ? '媒体输出 · {value}' : '系统默认输出', { value: output });
    localizeStatus(find('tool-available'), available.length ? '可用输出 · {value}' : '', {
      value: available.join(' · '),
    });
    if (scanning) localizeStatus(status, '重新检测完成。');
    scanning = false;
  }

  async function refresh() {
    if (!inTools() || document.hidden) return;
    if (audioBridge) {
      audioBridge.postMessage('snapshot');
      return;
    }
    const request = ++sequence;
    try {
      const [host, available] = await Promise.all([hostName(), browserOutputs()]);
      if (request === sequence) display({ host, available });
    } catch {
      if (request !== sequence) return;
      display({ host: await hostName(), available: [] });
      localizeStatus(status, '无法读取输出，请在系统中确认。');
    }
  }

  function invalidate() {
    sequence++;
    selection = undefined;
    scanning = false;
    listening.changeOutput('');
    localizeStatus(status, '设备已变化，请重新确认输出。');
  }
  if (audioBridge) {
    audioBridge.onmessage = ({ data }) => {
      const snapshot = JSON.parse(data);
      if (snapshot.changed) invalidate();
      display(snapshot);
    };
    for (const action of ['bluetooth', 'find']) {
      const button = find(`tool-${action}`);
      button.hidden = false;
      button.addEventListener('click', () => {
        listening.reset();
        audioBridge.postMessage(action);
      });
    }
  } else {
    navigator.mediaDevices?.addEventListener('devicechange', () => {
      if (!inTools() && !selection) return;
      invalidate();
      refresh();
    });
  }
  if (canChooseOutput && typeof window.AudioContext?.prototype.setSinkId === 'function') {
    choose.hidden = false;
    choose.addEventListener('click', async () => {
      listening.reset();
      try {
        const device = await navigator.mediaDevices.selectAudioOutput();
        if (!inTools()) return;
        selection = device;
        listening.changeOutput(device.deviceId);
        localizeStatus(status, device.label ? '' : '浏览器未提供音频输出名称。');
        refresh();
      } catch (error) {
        if (error.name !== 'AbortError') localizeStatus(status, '浏览器未能授予音频输出访问权限。');
      }
    });
  }
  scan.addEventListener('click', () => {
    listening.reset();
    scanning = true;
    localizeStatus(status, '');
    refresh();
  });
  function handleVisibility() {
    if (inTools() && !document.hidden) refresh();
    else listening.reset();
  }
  window.addEventListener(viewEvent, handleVisibility);
  window.addEventListener('pagehide', listening.reset);
  document.addEventListener('visibilitychange', handleVisibility);
  refresh();
}

export function installHeadphoneTools() {
  installNoiseCheck();
  const listening = installListeningChecks();
  const lab = installListeningLab(() => listening.reset());
  installDevices(listening);
  installCareCheck();
  window.addEventListener('pagehide', lab.stopAll);
  window.addEventListener(viewEvent, lab.stopNonAmbient);
  const modes = [...find('tool-modes').querySelectorAll('button')];
  function select(panel) {
    listening.reset();
    lab.stopNonAmbient();
    for (const mode of modes) {
      const id = mode.getAttribute('aria-controls');
      mode.setAttribute('aria-pressed', String(id === panel));
      find(id).hidden = id !== panel;
    }
  }
  for (const mode of modes) {
    mode.addEventListener('click', () => {
      if (mode.getAttribute('aria-pressed') !== 'true') select(mode.getAttribute('aria-controls'));
    });
  }
  find('recheck-fit').addEventListener('click', () => {
    select('fit-check');
    find('fit-check').scrollIntoView({ behavior: 'smooth', block: 'nearest' });
    find('confirm-audio').focus();
  });
}
