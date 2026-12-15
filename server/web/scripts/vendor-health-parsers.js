// 多厂商健康数据统一解析器：支持 Apple 之外的华为/鸿蒙、三星、小米/Zepp、OPPO、vivo、荣耀、Google Health Connect 及 PodHours 通用 JSON/CSV。
// 所有解析均在本地浏览器/Worker 内完成，原始文件绝不上传。

const MAX_TEXT_BYTES = 96 * 1024 * 1024;
const MAX_ZIP_ENTRIES = 500;

const AUDIO_FILE_HINT =
  /(?:audio|headphone|earphone|earbud|hearing|noise|sound|decibel|spl|listening|podhours|media_play|wear_audio)/i;
const HEALTH_FILE_HINT = /(?:step|sleep|heart|fitness|sport|activity|health|workout|exercise|motion|vital|daily)/i;
const NON_AUDIO_TYPE_HINT =
  /(?:step|sleep|heart|bpm|pulse|calorie|kcal|distance|workout|exercise|sport|spo2|oxygen|blood|pressure|weight|bmi|stress|stand|respir|glucose|temperature)/i;
const PODHOURS_CSV_HINT = /(?:podhours|podsstats|聆听秒数|listeningseconds)/i;

const VENDOR_PATTERNS = [
  { id: 'podhours', name: 'PodHours', test: /(?:podhours|podsstats)/i },
  {
    id: 'huawei',
    name: '华为运动健康 / 鸿蒙',
    test: /(?:huawei|hispace|harmony|com\.huawei\.|motion\s*path|health\s*detail)/i,
  },
  { id: 'honor', name: '荣耀运动健康', test: /(?:honor|hihonor|com\.hihonor\.)/i },
  { id: 'samsung', name: 'Samsung Health', test: /(?:samsung|com\.samsung\.|shealth)/i },
  { id: 'xiaomi', name: '小米运动健康 / Zepp', test: /(?:xiaomi|mi_?fitness|hlth_center|huami|zepp|amazfit)/i },
  { id: 'oppo', name: 'OPPO 欢太健康 (OHealth)', test: /(?:oppo|ohealth|heytap|oneplus|realme)/i },
  { id: 'vivo', name: 'vivo 健康', test: /(?:vivo|iqoo|com\.vivo\.health)/i },
  {
    id: 'google',
    name: 'Google Health Connect / Takeout',
    test: /(?:health_?connect|google\.fit|takeout|fitbit|android\.health)/i,
  },
];

export function detectVendor(hintText = '') {
  for (const vendor of VENDOR_PATTERNS) {
    if (vendor.test.test(hintText)) return vendor;
  }
  return { id: 'generic', name: '通用健康数据' };
}

function parseTimestamp(raw) {
  if (raw == null || raw === '') return NaN;
  if (typeof raw === 'number') {
    if (!Number.isFinite(raw) || raw <= 0) return NaN;
    // 兼容秒级时间戳（10 位）与毫秒级时间戳（13 位）
    if (raw > 1e14) return Math.floor(raw / 1000);
    return raw < 1e11 ? raw * 1000 : raw;
  }
  const text = String(raw).trim();
  if (!text) return NaN;
  if (/^\d{10,16}$/.test(text)) return parseTimestamp(Number(text));
  // 兼容 YYYY-MM-DD HH:mm:ss (+0800) / YYYY/MM/DD HH:mm:ss
  const normalized = text
    .replace(/\//g, '-')
    .replace(/^(\d{4}-\d\d-\d\d)\s+(\d\d:\d\d(?::\d\d(?:\.\d+)?)?)\s*([+-]\d\d)(\d\d)$/, '$1T$2$3:$4')
    .replace(/^(\d{4}-\d\d-\d\d)\s+(\d\d:\d\d(?::\d\d(?:\.\d+)?)?)$/, '$1T$2');
  const parsed = Date.parse(normalized);
  return Number.isFinite(parsed) ? parsed : NaN;
}

function parseNumber(raw) {
  if (typeof raw === 'number') return Number.isFinite(raw) ? raw : NaN;
  if (raw == null) return NaN;
  const cleaned = String(raw)
    .trim()
    .replace(',', '.')
    .replace(/[^\d.+-]/g, '');
  if (!cleaned) return NaN;
  const value = Number(cleaned);
  return Number.isFinite(value) ? value : NaN;
}

function parseMeasuredDb(rawVal) {
  if (rawVal == null || rawVal === '') return NaN;
  if (typeof rawVal === 'string' && rawVal.includes('%')) return NaN;
  const value = parseNumber(rawVal);
  if (!Number.isFinite(value) || value < 0 || value > 180) return NaN;
  return Math.round(value * 10) / 10;
}

const EXPLICIT_DB_KEYS = 'db decibel decibels avgDb avg_db soundLevel noiseLevel audioLevel exposureDb volumeDb'.split(
  ' '
);
const NON_AUDIO_FIELD_KEYS =
  'steps step totalSteps heartRate heart_rate bpm sleepStage sleep_stage calories distance'.split(' ');

function isNonAudioRecord(raw) {
  const typeHint = String(raw.type ?? raw.dataType ?? raw.sampleType ?? raw.key ?? raw.metric ?? '').trim();
  const unitHint = String(raw.unit ?? '').trim();
  if (typeHint && NON_AUDIO_TYPE_HINT.test(typeHint) && !AUDIO_FILE_HINT.test(typeHint)) return true;
  if (unitHint && NON_AUDIO_TYPE_HINT.test(unitHint) && !/(?:db|decibel|分贝)/i.test(unitHint)) return true;
  if (!EXPLICIT_DB_KEYS.some((k) => raw[k] != null) && NON_AUDIO_FIELD_KEYS.some((k) => raw[k] != null)) return true;
  return false;
}

function normalizeRow(raw, fallbackVendor, { allowUnmeasured = false, allowValueAsDb = false } = {}) {
  if (!raw || typeof raw !== 'object') return null;
  if (isNonAudioRecord(raw)) return null;
  const start = parseTimestamp(
    raw.start ??
      raw.startDate ??
      raw.startTime ??
      raw.start_time ??
      raw.beginTime ??
      raw.begin_time ??
      raw.timestamp ??
      raw.time ??
      raw.date
  );
  let end = parseTimestamp(raw.end ?? raw.endDate ?? raw.endTime ?? raw.end_time ?? raw.finishTime ?? raw.stopTime);
  if (!Number.isFinite(end) || end <= start) {
    const durMs = parseNumber(raw.durationMs ?? raw.duration_ms);
    const durSec = parseNumber(raw.durationSeconds ?? raw.duration_seconds ?? raw.seconds);
    const durMin = parseNumber(raw.durationMinutes ?? raw.duration_minutes ?? raw.minutes);
    const durHour = parseNumber(raw.durationHours ?? raw.duration_hours ?? raw.hours);
    const durGeneric = parseNumber(raw.duration);
    if (Number.isFinite(durMs) && durMs > 0) end = start + durMs;
    else if (Number.isFinite(durSec) && durSec > 0) end = start + durSec * 1000;
    else if (Number.isFinite(durMin) && durMin > 0) end = start + durMin * 60_000;
    else if (Number.isFinite(durHour) && durHour > 0) end = start + durHour * 3_600_000;
    else if (Number.isFinite(durGeneric) && durGeneric > 0)
      end = start + (durGeneric > 10_000 ? durGeneric : durGeneric * 1000);
  }
  if (!Number.isFinite(start) || !Number.isFinite(end) || end <= start) return null;
  // 限制单条异常跨度不超过 24 小时
  if (end - start > 86_400_000) end = start + 86_400_000;

  // 严禁把音量百分比或保守常量 68 dB 冒充实测声压；仅采信明确实测分贝值
  const markedEstimated = raw.measured === false || raw.dbEstimated === true || raw.estimated === true;
  const explicitDbKey = EXPLICIT_DB_KEYS.find((k) => raw[k] != null);
  const rawDbField = explicitDbKey ? raw[explicitDbKey] : allowValueAsDb ? (raw.level ?? raw.value) : undefined;

  let db = null;
  let measured = false;
  if (!markedEstimated && rawDbField != null && String(rawDbField).trim() !== '') {
    const parsedDb = parseMeasuredDb(rawDbField);
    if (Number.isFinite(parsedDb)) {
      db = parsedDb;
      measured = true;
    } else if (!String(rawDbField).includes('%')) {
      // 存在显式分贝列但数值非法（如超界）时直接拒绝
      const rawNum = parseNumber(rawDbField);
      if (Number.isFinite(rawNum) && (rawNum < 0 || rawNum > 180)) return null;
    }
  }
  if (!measured && !allowUnmeasured) return null;

  const name = String(
    raw.name ?? raw.deviceName ?? raw.device_name ?? raw.device ?? raw.headphone ?? raw.productName ?? raw.product ?? ''
  ).trim();
  const manufacturer = String(raw.manufacturer ?? raw.brand ?? raw.vendor ?? fallbackVendor.name ?? '').trim();
  const model = String(raw.model ?? raw.deviceModel ?? raw.deviceCode ?? '').trim();
  const identifier = String(raw.identifier ?? raw.deviceId ?? raw.device_id ?? '').trim();
  const source = String(raw.source ?? raw.sourceName ?? raw.app ?? fallbackVendor.name ?? 'PodHours').trim();

  return {
    start,
    end,
    db,
    measured,
    name: name || model || `${fallbackVendor.name} 音频设备`,
    manufacturer,
    model,
    identifier,
    source,
  };
}

function detectDelimiter(text, filename = '') {
  if (String(filename).toLowerCase().endsWith('.tsv')) return '\t';
  const clean = text.charCodeAt(0) === 0xfeff ? text.slice(1) : text;
  const firstLine = clean.split(/\r?\n/).find((line) => line.trim()) || '';
  let inQuotes = false;
  let tabs = 0;
  let commas = 0;
  for (let i = 0; i < firstLine.length; i += 1) {
    const ch = firstLine[i];
    if (ch === '"') inQuotes = !inQuotes;
    else if (!inQuotes && ch === '\t') tabs += 1;
    else if (!inQuotes && ch === ',') commas += 1;
  }
  return tabs > 0 && tabs >= commas ? '\t' : ',';
}

function parseCsvLines(text, delimiter = ',') {
  const rows = [];
  let row = [];
  let field = '';
  let inQuotes = false;
  const clean = text.charCodeAt(0) === 0xfeff ? text.slice(1) : text;
  for (let i = 0; i < clean.length; i += 1) {
    const ch = clean[i];
    if (inQuotes) {
      if (ch === '"' && clean[i + 1] === '"') {
        field += '"';
        i += 1;
      } else if (ch === '"') {
        inQuotes = false;
      } else {
        field += ch;
      }
    } else if (ch === '"') {
      inQuotes = true;
    } else if (ch === delimiter) {
      row.push(field.trim());
      field = '';
    } else if (ch === '\n') {
      row.push(field.trim());
      if (row.some(Boolean)) rows.push(row);
      row = [];
      field = '';
    } else if (ch !== '\r') {
      field += ch;
    }
  }
  if (field.length || row.length) {
    row.push(field.trim());
    if (row.some(Boolean)) rows.push(row);
  }
  return rows;
}

function mapCsvHeader(headers) {
  const lower = headers.map((h) => h.toLowerCase().replace(/[\s_-]+/g, ''));
  const findCol = (patterns) => lower.findIndex((h) => patterns.some((p) => p.test(h)));
  return {
    start: findCol([/^start/, /^begin/, /^createtime/, /^timestamp$/, /^time$/, /^日期$/, /^开始/]),
    end: findCol([/^end/, /^stop/, /^finish/, /^结束/]),
    durationMs: findCol([/duration.*(?:ms|milli)/, /^(?:ms|milliseconds?)$/, /毫秒/]),
    durationSec: findCol([
      /duration.*sec/,
      /^seconds?$/,
      /^sec$/,
      /listeningseconds?/,
      /聆听秒数/,
      /秒数/,
      /\(?秒\)?$/,
    ]),
    durationMin: findCol([/duration.*min/, /^minutes?$/, /^min$/, /分钟/]),
    durationHour: findCol([/duration.*hour/, /^hours?$/, /小时/]),
    durationGeneric: findCol([/^duration$/, /^时长$/]),
    // 严格仅匹配明确分贝/声压列，绝不将 volume/音量 百分比列误当作 dB
    db: findCol([/db$/, /decibel/, /soundlevel/, /noiselevel/, /audioexposure/, /exposuredb/, /volumedb/, /分贝/]),
    headphone: findCol([/headphone/, /earphone/, /earbud/, /耳机/]),
    device: findCol([/headphone/, /earphone/, /earbud/, /device/, /product/, /蓝牙/, /耳机/, /设备/]),
    manufacturer: findCol([/manufacturer/, /brand/, /vendor/, /品牌/, /厂商/]),
    model: findCol([/model/, /型号/]),
    source: findCol([/source/, /package/, /app/, /来源/]),
    keyCol: findCol([/^key$/, /^type$/, /^datatype$/, /^metric$/]),
    valCol: findCol([/^value$/, /^data$/, /^payload$/]),
    unitCol: findCol([/^unit$/, /单位/]),
    stepsCol: findCol([/^step/, /^count$/, /步数/]),
    sleepCol: findCol([/sleep/, /睡眠/]),
    hrCol: findCol([/heart/, /bpm/, /心率/]),
  };
}

function parseCsvText(text, filename, vendor, summary) {
  const delimiter = detectDelimiter(text, filename);
  const matrix = parseCsvLines(text, delimiter);
  if (matrix.length < 2) return [];
  // 三星健康 CSV 首行常为包名元信息（如 com.samsung.health.xxx,1,...），表头在第 2 行
  let headerIdx = 0;
  if (/^com\.samsung\./i.test(matrix[0][0] ?? '') && matrix.length >= 3) {
    headerIdx = 1;
    summary.vendor = detectVendor(matrix[0][0]);
  }
  const headers = matrix[headerIdx];
  const cols = mapCsvHeader(headers);
  const hasDurationCol =
    cols.durationMs >= 0 ||
    cols.durationSec >= 0 ||
    cols.durationMin >= 0 ||
    cols.durationHour >= 0 ||
    cols.durationGeneric >= 0;
  const hasNonAudioHealthCols = cols.stepsCol >= 0 || cols.sleepCol >= 0 || cols.hrCol >= 0;
  const isPodHoursCsv = PODHOURS_CSV_HINT.test(filename) || headers.some((h) => PODHOURS_CSV_HINT.test(h));
  const isAudioFile =
    cols.db >= 0 || cols.headphone >= 0 || isPodHoursCsv || (AUDIO_FILE_HINT.test(filename) && !hasNonAudioHealthCols);
  const allowUnmeasured =
    isPodHoursCsv || cols.headphone >= 0 || (AUDIO_FILE_HINT.test(filename) && !hasNonAudioHealthCols);
  const rows = [];

  for (let i = headerIdx + 1; i < matrix.length; i += 1) {
    const line = matrix[i];
    if (!line.length) continue;

    // 兼容小米运动健康 CSV（Uid,Sid,Key,Time,Value 其中 Value 为 JSON 字符串）
    if (cols.keyCol >= 0 && cols.valCol >= 0 && line[cols.valCol]?.startsWith('{')) {
      const keyName = String(line[cols.keyCol] ?? '');
      try {
        const inner = JSON.parse(line[cols.valCol]);
        const keyIsAudio = AUDIO_FILE_HINT.test(keyName);
        if (
          keyIsAudio ||
          inner.decibel != null ||
          inner.audio_exposure != null ||
          inner.db != null ||
          inner.avgDb != null
        ) {
          const item = normalizeRow(
            { ...inner, type: inner.type ?? keyName, timestamp: inner.time ?? line[cols.start] },
            vendor,
            { allowUnmeasured: keyIsAudio, allowValueAsDb: keyIsAudio }
          );
          if (item) rows.push(item);
        } else {
          collectHealthMetric(keyName, inner, summary);
        }
      } catch {
        // 忽略损坏的嵌套 JSON 行
      }
      continue;
    }

    const rowType = cols.keyCol >= 0 ? String(line[cols.keyCol] ?? '') : '';
    const rowUnit = cols.unitCol >= 0 ? String(line[cols.unitCol] ?? '') : '';
    const rowBlockedAsNonAudio =
      Boolean(rowType) && NON_AUDIO_TYPE_HINT.test(rowType) && !AUDIO_FILE_HINT.test(rowType);

    if (isAudioFile && !rowBlockedAsNonAudio && cols.start >= 0 && (cols.end >= 0 || hasDurationCol)) {
      const startVal = line[cols.start];
      const endVal = cols.end >= 0 ? line[cols.end] : undefined;
      // 兼容 PodHours 导出的「日期,聆听秒数」CSV
      const isDateOnly = /^\d{4}-\d\d-\d\d$/.test(String(startVal ?? ''));
      const rawObj = {
        start: isDateOnly ? `${startVal}T12:00:00` : startVal,
        end: endVal,
        type: rowType || undefined,
        unit: rowUnit || undefined,
        durationMs: cols.durationMs >= 0 ? line[cols.durationMs] : undefined,
        durationSeconds: cols.durationSec >= 0 ? line[cols.durationSec] : undefined,
        durationMinutes: cols.durationMin >= 0 ? line[cols.durationMin] : undefined,
        durationHours: cols.durationHour >= 0 ? line[cols.durationHour] : undefined,
        duration: cols.durationGeneric >= 0 ? line[cols.durationGeneric] : undefined,
        db: cols.db >= 0 ? line[cols.db] : undefined,
        name: cols.device >= 0 ? line[cols.device] : '',
        manufacturer: cols.manufacturer >= 0 ? line[cols.manufacturer] : vendor.name,
        model: cols.model >= 0 ? line[cols.model] : '',
        source: cols.source >= 0 ? line[cols.source] : vendor.name,
      };
      const normalized = normalizeRow(rawObj, vendor, { allowUnmeasured });
      if (normalized) rows.push(normalized);
      continue;
    }

    // 统计通用健康指标，方便向用户反馈已识别到该厂商健康数据
    if (cols.stepsCol >= 0) {
      const steps = parseNumber(line[cols.stepsCol]);
      if (Number.isFinite(steps) && steps > 0) {
        summary.metrics.stepsDays += 1;
        summary.metrics.stepsTotal += steps;
      }
    }
    if (cols.sleepCol >= 0) {
      const slp = parseNumber(line[cols.sleepCol]);
      if (Number.isFinite(slp) && slp > 0) summary.metrics.sleepRecords += 1;
    }
    if (cols.hrCol >= 0) {
      const hr = parseNumber(line[cols.hrCol]);
      if (Number.isFinite(hr) && hr > 25 && hr < 230) summary.metrics.heartRateSamples += 1;
    }
  }
  return rows;
}

function collectHealthMetric(typeHint, obj, summary) {
  const hint = `${typeHint} ${Object.keys(obj || {}).join(' ')}`.toLowerCase();
  if (/step/.test(hint)) {
    const val = parseNumber(obj.steps ?? obj.step ?? obj.count ?? obj.totalSteps ?? obj.value);
    if (Number.isFinite(val) && val > 0) {
      summary.metrics.stepsDays += 1;
      summary.metrics.stepsTotal += val;
    }
  } else if (/sleep/.test(hint)) {
    summary.metrics.sleepRecords += 1;
  } else if (/heart|bpm|pulse/.test(hint)) {
    summary.metrics.heartRateSamples += 1;
  }
}

function extractRowsFromJson(data, filename, vendor, summary, rows, depth = 0) {
  if (data == null || depth > 6) return;
  if (Array.isArray(data)) {
    for (const item of data) extractRowsFromJson(item, filename, vendor, summary, rows, depth + 1);
    return;
  }
  if (typeof data !== 'object') return;

  // PodHours 原生导出或明确的音频 sessions 才允许进入耳机统计，防止普通运动/睡眠 sessions 混入
  const typeTag = String(data.type ?? data.dataType ?? data.sampleType ?? data.key ?? '');
  const isPodHoursSchema =
    String(data.format || '')
      .toLowerCase()
      .includes('podhours') || data.schema === 'podhours-sessions-v1';
  if (
    Array.isArray(data.sessions) &&
    (isPodHoursSchema ||
      ((AUDIO_FILE_HINT.test(typeTag) || AUDIO_FILE_HINT.test(filename)) && !NON_AUDIO_TYPE_HINT.test(typeTag)))
  ) {
    if (data.vendor) summary.vendor = detectVendor(String(data.vendor));
    for (const session of data.sessions) {
      const normalized = normalizeRow(session, vendor, {
        allowUnmeasured: isPodHoursSchema || AUDIO_FILE_HINT.test(typeTag),
      });
      if (normalized) rows.push(normalized);
    }
    return;
  }

  // 华为运动健康 / 荣耀 JSON 典型结构：含 samplePoints / healthDetailData / type 字段
  if (Array.isArray(data.samplePoints)) {
    const isAudio =
      AUDIO_FILE_HINT.test(typeTag) || (AUDIO_FILE_HINT.test(filename) && !NON_AUDIO_TYPE_HINT.test(typeTag));
    for (const point of data.samplePoints) {
      if (isAudio) {
        const val =
          typeof point.value === 'string' && point.value.startsWith('{') ? safeJsonParse(point.value) : point.value;
        const normalized = normalizeRow(
          {
            start: point.startTime ?? data.startTime,
            end: point.endTime ?? data.endTime,
            type: typeTag || undefined,
            db: typeof val === 'object' && val ? (val.avgDb ?? val.db ?? val.noise ?? val.level ?? val.value) : val,
            name: point.deviceName ?? data.deviceCode ?? data.productName,
            manufacturer: vendor.name,
            source: vendor.name,
          },
          vendor,
          { allowUnmeasured: false, allowValueAsDb: true }
        );
        if (normalized) rows.push(normalized);
      } else {
        collectHealthMetric(typeTag, point, summary);
      }
    }
    return;
  }

  // 检查当前对象本身是否是单条音频暴露/聆听记录（必须具备显式音频/分贝信号，不能仅靠泛路径名）
  const hasExplicitDb = EXPLICIT_DB_KEYS.some((k) => data[k] != null);
  const looksLikeAudio =
    !NON_AUDIO_TYPE_HINT.test(typeTag) && (hasExplicitDb || AUDIO_FILE_HINT.test(typeTag) || data.headphone != null);

  if (
    looksLikeAudio &&
    (data.start != null || data.startDate != null || data.startTime != null || data.start_time != null)
  ) {
    const normalized = normalizeRow(data, vendor, {
      allowUnmeasured: data.headphone != null || AUDIO_FILE_HINT.test(typeTag),
    });
    if (normalized) {
      rows.push(normalized);
      return;
    }
  }

  if (typeTag || HEALTH_FILE_HINT.test(filename)) {
    collectHealthMetric(typeTag || filename, data, summary);
  }

  // 继续向下遍历常见容器键
  for (const key of Object.keys(data)) {
    const val = data[key];
    if (val && typeof val === 'object') {
      extractRowsFromJson(val, `${filename}/${key}`, vendor, summary, rows, depth + 1);
    }
  }
}

function safeJsonParse(text) {
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

export function parseVendorText(text, filename, summaryHint = null) {
  const vendor = detectVendor(`${filename} ${text.slice(0, 600)}`);
  const summary = summaryHint ?? {
    vendor,
    filesScanned: 0,
    metrics: { stepsDays: 0, stepsTotal: 0, sleepRecords: 0, heartRateSamples: 0 },
  };
  if (summary.vendor.id === 'generic' && vendor.id !== 'generic') summary.vendor = vendor;
  summary.filesScanned += 1;

  const trimmed = text.trim();
  if (!trimmed) return { rows: [], summary };
  const lowerName = filename.toLowerCase();
  if (lowerName.endsWith('.json') || trimmed.startsWith('{') || trimmed.startsWith('[')) {
    const parsed = safeJsonParse(trimmed);
    const rows = [];
    if (parsed != null) extractRowsFromJson(parsed, filename, summary.vendor, summary, rows);
    return { rows, summary };
  }
  if (lowerName.endsWith('.csv') || lowerName.endsWith('.tsv') || trimmed.includes(',') || trimmed.includes('\t')) {
    const rows = parseCsvText(trimmed, filename, summary.vendor, summary);
    return { rows, summary };
  }
  return { rows: [], summary };
}

export async function parseVendorZip(zipReader, archiveName, onProgress) {
  const vendor = detectVendor(archiveName);
  const summary = {
    vendor,
    filesScanned: 0,
    metrics: { stepsDays: 0, stepsTotal: 0, sleepRecords: 0, heartRateSamples: 0 },
  };
  const allRows = [];
  const candidates = [];
  const skippedOversized = [];

  for await (const entry of zipReader.getEntriesGenerator()) {
    if (entry.directory) continue;
    const parts = entry.filename.split('/');
    if (parts.includes('__MACOSX')) continue;
    const lower = entry.filename.toLowerCase();
    if (!/\.(?:json|csv|tsv|txt)$/i.test(lower)) continue;
    if (entry.uncompressedSize > MAX_TEXT_BYTES) {
      skippedOversized.push(entry.filename);
      continue;
    }
    const priority = AUDIO_FILE_HINT.test(lower) ? 0 : HEALTH_FILE_HINT.test(lower) ? 1 : 2;
    candidates.push({ entry, priority });
  }

  if (skippedOversized.length > 0) {
    const sampleName = skippedOversized[0].split('/').pop();
    const err = new Error(
      `压缩包内有 ${skippedOversized.length} 个数据文件超过 96 MB 上限（如 ${sampleName}），为防止静默漏算已中止导入；请解压后单独选择耳机音频文件导入。`
    );
    err.isUserVisible = true;
    throw err;
  }

  if (candidates.length > MAX_ZIP_ENTRIES) {
    const err = new Error(
      `压缩包内包含 ${candidates.length} 个候选数据文件（超出单次 ${MAX_ZIP_ENTRIES} 个文件安全上限），为避免遗漏记录已中止导入；请先解压并单独导入耳机音频相关文件。`
    );
    err.isUserVisible = true;
    throw err;
  }

  // 优先解析可能含音频/耳机记录的文件，再补充扫描健康指标文件
  candidates.sort((a, b) => a.priority - b.priority || a.entry.uncompressedSize - b.entry.uncompressedSize);
  const slice = candidates;

  for (let i = 0; i < slice.length; i += 1) {
    const { entry } = slice[i];
    const chunks = [];
    await entry.getData(
      new WritableStream({
        write(chunk) {
          chunks.push(chunk);
        },
      }),
      { checkSignature: false }
    );
    const blob = new Blob(chunks);
    const text = await blob.text();
    const { rows } = parseVendorText(text, entry.filename, summary);
    for (const r of rows) allRows.push(r);
    if (onProgress) onProgress(Math.min(0.92, ((i + 1) / Math.max(1, slice.length)) * 0.92));
  }

  return { rows: allRows, summary };
}

export function describeVendorEmptyResult(summary) {
  const { vendor, metrics } = summary;
  const details = [];
  if (metrics.stepsDays > 0) details.push(`${metrics.stepsDays} 条步数`);
  if (metrics.sleepRecords > 0) details.push(`${metrics.sleepRecords} 条睡眠`);
  if (metrics.heartRateSamples > 0) details.push(`${metrics.heartRateSamples} 条心率`);
  if (details.length) {
    return `已识别 ${vendor.name} 导出数据（${details.join('、')}），但该厂商导出包未包含耳机音频暴露记录。请在 Android / 鸿蒙 App 内开启「本机耳机记录」并一键导入。`;
  }
  return '文件中未发现可统计的耳机音频暴露或 PodHours 聆听记录。';
}
