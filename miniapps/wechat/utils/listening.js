// 轻量聆听记录解析：支持 Apple 健康 export.xml（小体积）、PodHours / 各厂商通用 JSON 与 CSV。
// 大于 12 MB 的完整健康 ZIP 请使用网页工作台解析，避免小程序内存超限。
var EXPOSURE = 'HKQuantityTypeIdentifierHeadphoneAudioExposure';
var MAX_SPAN = 86400000;

function toTime(raw) {
  if (raw === undefined || raw === null || raw === '') return NaN;
  if (typeof raw === 'number') return raw < 1e11 ? raw * 1000 : raw;
  var text = String(raw).trim();
  if (/^\d+(\.\d+)?$/.test(text)) return toTime(Number(text));
  // 兼容 Apple「2026-12-01 08:00:00 +0800」与常见 ISO 写法
  var m = text.match(/^(\d{4})[-/](\d\d)[-/](\d\d)[ T](\d\d):(\d\d)(?::(\d\d))?\s*([+-]\d\d:?\d\d|Z)?$/);
  if (m) {
    var iso = m[1] + '-' + m[2] + '-' + m[3] + 'T' + m[4] + ':' + m[5] + ':' + (m[6] || '00');
    if (m[7]) iso += m[7] === 'Z' ? 'Z' : m[7].replace(/^([+-]\d\d)(\d\d)$/, '$1:$2');
    return new Date(iso).getTime();
  }
  return new Date(text).getTime();
}

function pick(obj, keys) {
  for (var i = 0; i < keys.length; i += 1) {
    if (obj[keys[i]] !== undefined && obj[keys[i]] !== null && obj[keys[i]] !== '') return obj[keys[i]];
  }
  return undefined;
}

function normalize(raw) {
  var start = toTime(pick(raw, ['start', 'startDate', 'startTime', 'start_time', 'beginTime', 'timestamp', 'time']));
  var end = toTime(pick(raw, ['end', 'endDate', 'endTime', 'end_time', 'stopTime']));
  var minutes = Number(pick(raw, ['durationMinutes', 'minutes']));
  var seconds = Number(pick(raw, ['durationSeconds', 'duration', 'seconds']));
  if (!(end > start)) {
    if (minutes > 0) end = start + minutes * 60000;
    else if (seconds > 0) end = start + seconds * 1000;
  }
  if (!isFinite(start) || !(end > start)) return null;
  if (end - start > MAX_SPAN) end = start + MAX_SPAN;
  var db = Number(pick(raw, ['db', 'decibel', 'decibels', 'avgDb', 'soundLevel', 'level', 'value']));
  if (!isFinite(db) || db <= 0) db = 68;
  if (db > 180) return null;
  var name = String(pick(raw, ['name', 'device', 'deviceName', 'headphone', 'model']) || '未知耳机');
  return { start: start, end: end, db: Math.round(db * 10) / 10, name: name };
}

function parseXml(text) {
  var rows = [];
  var re = /<Record\b([^>]*)>/g;
  var match;
  while ((match = re.exec(text))) {
    var attrs = match[1];
    if (attrs.indexOf(EXPOSURE) < 0) continue;
    var get = function (key) {
      var m = attrs.match(new RegExp(key + '="([^"]*)"'));
      return m ? m[1] : '';
    };
    var devRaw = get('device')
      .replace(/&lt;/g, '<')
      .replace(/&gt;/g, '>')
      .replace(/&amp;/g, '&')
      .replace(/&quot;/g, '"');
    var device = devRaw.match(/name:([^,>]+)/);
    var row = normalize({
      start: get('startDate'),
      end: get('endDate'),
      db: get('value'),
      name: device ? device[1].trim() : get('sourceName'),
    });
    if (row) rows.push(row);
  }
  return rows;
}

function splitCsvLine(line) {
  var out = [];
  var cur = '';
  var quoted = false;
  for (var i = 0; i < line.length; i += 1) {
    var ch = line[i];
    if (ch === '"') {
      if (quoted && line[i + 1] === '"') {
        cur += '"';
        i += 1;
      } else quoted = !quoted;
    } else if (ch === ',' && !quoted) {
      out.push(cur.trim());
      cur = '';
    } else cur += ch;
  }
  out.push(cur.trim());
  return out;
}

var CSV_KEYS = {
  start: /^(start|begin|开始|timestamp$|time$)/,
  end: /^(end|stop|结束)/,
  db: /(db$|decibel|soundlevel|分贝|^value$)/,
  name: /(device|headphone|name|model|设备|耳机)/,
  duration: /(duration|时长|seconds)/,
};

function parseCsv(text) {
  var lines = text.split(/\r?\n/).filter(function (l) {
    return l.trim();
  });
  if (lines.length < 2) return [];
  var headers = splitCsvLine(lines[0].replace(/^\uFEFF/, '')).map(function (h) {
    return h.toLowerCase().replace(/[\s_-]+/g, '');
  });
  var cols = {};
  Object.keys(CSV_KEYS).forEach(function (key) {
    cols[key] = headers.findIndex(function (h) {
      return CSV_KEYS[key].test(h);
    });
  });
  if (cols.start < 0) return [];
  var rows = [];
  for (var i = 1; i < lines.length; i += 1) {
    var cells = splitCsvLine(lines[i]);
    var row = normalize({
      start: cells[cols.start],
      end: cols.end >= 0 ? cells[cols.end] : undefined,
      db: cols.db >= 0 ? cells[cols.db] : undefined,
      name: cols.name >= 0 ? cells[cols.name] : undefined,
      duration: cols.duration >= 0 ? cells[cols.duration] : undefined,
    });
    if (row) rows.push(row);
  }
  return rows;
}

function collectJson(data, rows, depth) {
  if (!data || depth > 4) return;
  if (Array.isArray(data)) {
    data.forEach(function (item) {
      var row = item && typeof item === 'object' ? normalize(item) : null;
      if (row) rows.push(row);
      else collectJson(item, rows, depth + 1);
    });
    return;
  }
  if (typeof data === 'object') {
    Object.keys(data).forEach(function (key) {
      if (data[key] && typeof data[key] === 'object') collectJson(data[key], rows, depth + 1);
    });
  }
}

function parseListening(fileName, text) {
  var lower = String(fileName || '').toLowerCase();
  var head = String(text || '')
    .slice(0, 200)
    .trim();
  var rows;
  if (lower.slice(-4) === '.xml' || head.indexOf('<?xml') === 0 || head.indexOf('<HealthData') >= 0)
    rows = parseXml(text);
  else if (lower.slice(-5) === '.json' || head[0] === '{' || head[0] === '[') {
    rows = [];
    collectJson(JSON.parse(text), rows, 0);
  } else rows = parseCsv(text);
  return rows.sort(function (a, b) {
    return a.start - b.start;
  });
}

module.exports = { parseListening: parseListening, toTime: toTime, normalize: normalize };
