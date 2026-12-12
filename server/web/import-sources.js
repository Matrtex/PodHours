import { localeEvent, localizeStatus } from './locale.js';
import { canChooseOutput, hostName, inAndroidApp, platformName } from './audio-devices.js';

export async function saveAndroidReport(blob, filename) {
  const bridge = window.PodHoursSave;
  if (!bridge || !blob.size || blob.size > 8 * 1024 * 1024) {
    localizeStatus(document.getElementById('report-export-status'), '无法保存报告。请更新 Android System WebView 或缩小文件。');
    return;
  }
  try {
    const bytes = new Uint8Array(await blob.arrayBuffer());
    const send = (message) => bridge.postMessage(JSON.stringify(message));
    send({ stage: 'start', filename, mime: blob.type.split(';', 1)[0], size: bytes.byteLength });
    // 分块通过 WebView 的同源通道传输，保存位置由 Android 文件选择器授权。
    for (let index = 0; index < bytes.length; index += 12_288) {
      const chunk = bytes.subarray(index, index + 12_288);
      send({ stage: 'chunk', data: btoa(String.fromCharCode(...chunk)) });
    }
    send({ stage: 'finish' });
  } catch {
    localizeStatus(document.getElementById('report-export-status'), '无法保存报告。请更新 Android System WebView 或缩小文件。');
  }
}

function regionFromLocale() {
  const language = navigator.languages?.[0] || navigator.language || 'en';
  try {
    const region = new Intl.Locale(language).maximize().region;
    return region || language;
  } catch {
    return language;
  }
}

function installGeoContext() {
  const summary = document.getElementById('geo-summary');
  if (!summary) return;

  const render = () => {
    const zone = new Intl.DateTimeFormat().resolvedOptions().timeZone || 'UTC';
    const region = regionFromLocale();
    localizeStatus(summary, '浏览器地区和时区 · {value}', { value: `${region} · ${zone}` });
  };
  render();
  window.addEventListener(localeEvent, render);
}

export function installImportSources(importFile) {
  const sources = document.getElementById('import-sources');
  const platform = document.getElementById('import-platform');
  const status = document.getElementById('import-source-status');
  const direct = document.getElementById('import-direct');
  const outputs = document.getElementById('import-outputs');
  installGeoContext();
  function showHost(value) {
    if (value) localizeStatus(platform, '当前设备 · {value}', { value });
  }
  showHost(platformName());
  sources.addEventListener('toggle', async () => showHost(await hostName()), { once: true });
  if (inAndroidApp) {
    localizeStatus(document.getElementById('import-history-capability'), 'Android 未公开耳机聆听历史接口。可导入 Apple 健康导出文件。');
  }

  if (!inAndroidApp && isSecureContext && typeof window.showOpenFilePicker === 'function') {
    direct.hidden = false;
    direct.addEventListener('click', async () => {
      try {
        const [handle] = await window.showOpenFilePicker({
          multiple: false,
          types: [{ accept: { 'application/zip': ['.zip'], 'application/xml': ['.xml'] } }],
        });
        if (handle) importFile(await handle.getFile());
      } catch (error) {
        if (error.name !== 'AbortError') localizeStatus(status, '无法从文件系统打开。请使用上方的文件选择器。');
      }
    });
  }

  const media = navigator.mediaDevices;
  if (canChooseOutput) {
    outputs.hidden = false;
    outputs.addEventListener('click', async () => {
      try {
        const device = await media.selectAudioOutput();
        if (device.label) localizeStatus(status, '已授权的音频输出 · {value}', { value: device.label });
        else localizeStatus(status, '浏览器未提供音频输出名称。');
      } catch (error) {
        if (error.name !== 'AbortError') localizeStatus(status, '浏览器未能授予音频输出访问权限。');
      }
    });
  }
}
