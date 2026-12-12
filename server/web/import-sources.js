import { localizeStatus } from './locale.js';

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

export function installImportSources() {
  // 文件导入统一由工作台主拖拽区和原生文件选择器处理，保留扩展接口以兼容桌面与移动容器。
}
