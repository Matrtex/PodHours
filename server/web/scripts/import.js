// Web Worker 健康导出包（Apple ZIP/XML 与多厂商压缩包）流式离线解析器。

import { SaxesParser } from './vendor/saxes.js';
import { BlobReader, ZipReader } from './vendor/zip.js';
import { buildLibrary, createReport, daySessions, rankingResults } from './statistics.js';
import { describeVendorEmptyResult, parseVendorText, parseVendorZip } from './vendor-health-parsers.js';

const EXPOSURE = 'HKQuantityTypeIdentifierHeadphoneAudioExposure';
const DEVICE_FIELDS =
  /(?:^|,\s*|<)(name|manufacturer|model|hardware|software|localIdentifier|FDA UDI|UDI Device Identifier|creation date):\s*/g;
const APPLE_DATE = /^(\d{4}-\d\d-\d\d) (\d\d:\d\d:\d\d) ([+-]\d\d)(\d\d)$/;
const ISO_DATE = /^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?(?:Z|[+-]\d\d:\d\d)$/;
let library;
let importing = false;

class ImportError extends Error {}

function timestamp(value) {
  const match = APPLE_DATE.exec(value ?? '');
  if (match) return Date.parse(`${match[1]}T${match[2]}${match[3]}:${match[4]}`);
  return ISO_DATE.test(value ?? '') ? Date.parse(value) : NaN;
}

function deviceDetails(value) {
  const details = Object.create(null);
  const matches = Array.from(value.matchAll(DEVICE_FIELDS));
  for (const [index, match] of matches.entries()) {
    const start = match.index + match[0].length;
    const end = matches[index + 1]?.index ?? value.length;
    details[match[1]] = value.slice(start, end).replace(/^[<>\s]+|[<>\s]+$/g, '');
  }
  return details;
}

function exposureCollector() {
  const rows = [];
  const parser = new SaxesParser();
  const devices = new Map();
  let root;
  let exportDate = null;
  parser.on('opentag', ({ name, attributes }) => {
    if (root === undefined) root = name;
    if (name === 'ExportDate') {
      const value = timestamp(attributes.value);
      if (Number.isFinite(value)) exportDate = value;
    }
    if (root !== 'HealthData' || name !== 'Record' || attributes.type !== EXPOSURE) return;

    const start = timestamp(attributes.startDate);
    const end = timestamp(attributes.endDate);
    const db = attributes.value?.trim() ? Number(attributes.value.replace(',', '.')) : NaN;
    if (
      !Number.isFinite(start) ||
      !Number.isFinite(end) ||
      end <= start ||
      !Number.isFinite(db) ||
      db < 0 ||
      db > 180
    ) {
      return;
    }
    const device = attributes.device ?? '';
    if (!devices.has(device)) devices.set(device, deviceDetails(device));
    const details = devices.get(device);
    rows.push({
      start,
      end,
      db: Math.round(db * 10) / 10,
      name: details.name ?? '',
      manufacturer: details.manufacturer ?? '',
      model: details.model ?? '',
      identifier: details.localIdentifier ?? '',
      source: attributes.sourceName ?? '',
    });
  });
  return {
    write: (text) => parser.write(text),
    complete() {
      parser.close();
      if (root !== 'HealthData') throw new ImportError('请选择 Apple 健康导出的 ZIP 或 XML。');
      if (!rows.length) throw new ImportError('文件中没有可统计的耳机音频暴露记录。');
      return buildLibrary(rows, exportDate);
    },
  };
}

function xmlWriter(collector, total, onProgress) {
  const decoder = new TextDecoder('utf-8', { fatal: true });
  let read = 0;
  return new WritableStream({
    write(chunk) {
      collector.write(decoder.decode(chunk, { stream: true }));
      read += chunk.byteLength;
      if (total > 0) onProgress(Math.min(read / total, 1) * 0.94);
    },
    close() {
      collector.write(decoder.decode());
    },
  });
}

async function importHealth(file, onProgress) {
  if (!(file instanceof Blob) || !file.size) throw new ImportError('请选择有效的健康数据导出文件。');
  const name = (file.name || '').toLowerCase();

  // JSON / CSV 单文件直接走多厂商统一解析器（华为/鸿蒙、三星、小米、OPPO、vivo、荣耀、Google、PodHours）
  if (/\.(?:json|csv|tsv)$/i.test(name)) {
    const text = await file.text();
    onProgress(0.5);
    const { rows, summary } = parseVendorText(text, file.name || 'export.json');
    if (!rows.length) throw new ImportError(describeVendorEmptyResult(summary));
    onProgress(0.94);
    return buildLibrary(rows, file.lastModified || Date.now());
  }

  // ZIP 归档优先探测 Apple Health export.xml（流式解析），若无则自动交由全厂商 ZIP 解析器扫描
  if (/\.zip$/i.test(name)) {
    const zip = new ZipReader(new BlobReader(file), { useWebWorkers: false });
    try {
      let appleEntry = null;
      for await (const entry of zip.getEntriesGenerator()) {
        const path = entry.filename.split('/');
        if (!entry.directory && !path.includes('__MACOSX') && path.at(-1).toLowerCase() === 'export.xml') {
          appleEntry = entry;
          break;
        }
      }
      if (appleEntry) {
        const collector = exposureCollector();
        await appleEntry.getData(xmlWriter(collector, appleEntry.uncompressedSize, onProgress), {
          checkSignature: true,
        });
        return collector.complete();
      }
      const { rows, summary } = await parseVendorZip(zip, file.name || 'health.zip', onProgress);
      if (!rows.length) throw new ImportError(describeVendorEmptyResult(summary));
      return buildLibrary(rows, file.lastModified || Date.now());
    } finally {
      await zip.close();
    }
  }

  // XML 文件走原有流式 Apple Health 解析器
  const collector = exposureCollector();
  await file.stream().pipeTo(xmlWriter(collector, file.size, onProgress));
  return collector.complete();
}

self.addEventListener('message', async ({ data }) => {
  const { type, requestId } = data;
  try {
    if (type === 'import') {
      if (importing) throw new ImportError('文件导入仍在进行中。');
      importing = true;
      try {
        let sent = -1;
        const progress = (value) => {
          if (value !== 1 && value - sent < 0.01) return;
          sent = value;
          self.postMessage({ type: 'progress', requestId, progress: value });
        };
        progress(0);
        const imported = await importHealth(data.file, progress);
        const report = createReport(imported, data);
        library = imported;
        progress(1);
        self.postMessage({ type: 'result', requestId, report });
      } finally {
        importing = false;
      }
      return;
    }
    if (type === 'sample' || type === 'nativeSessions') {
      if (importing) throw new ImportError('文件导入仍在进行中。');
      const rawRows = Array.isArray(data.rows) ? data.rows : [];
      if (!rawRows.length)
        throw new ImportError(type === 'sample' ? '示例数据为空。' : '暂无已记录的本机耳机聆听片段。');
      const imported = buildLibrary(rawRows, data.exportDate);
      const report = createReport(imported, data);
      library = imported;
      self.postMessage({ type: 'result', requestId, report });
      return;
    }
    if (!library) throw new ImportError('请先导入 Apple 健康数据。');
    if (type === 'report') {
      self.postMessage({ type: 'result', requestId, report: createReport(library, data) });
    } else if (type === 'compareDevices') {
      const first = createReport(library, { deviceId: data.firstId, start: data.start, end: data.end });
      const second = createReport(library, { deviceId: data.secondId, start: data.start, end: data.end });
      self.postMessage({ type: 'compareResult', requestId, first, second });
    } else if (type === 'day') {
      const sessions = daySessions(library, data);
      self.postMessage({ type: 'day', requestId, sessions });
    } else if (type === 'ranking') {
      self.postMessage({ type: 'ranking', requestId, results: rankingResults(library, data) });
    }
  } catch (error) {
    const malformed = type === 'import' && !(error instanceof ImportError) && !error?.isUserVisible;
    const message = malformed ? '无法读取该健康导出文件。' : error.message;
    self.postMessage({ type: 'error', operation: type, requestId, message });
  }
});
