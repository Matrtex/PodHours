// 纯离线耳机聆听统计核心算法：会话切分、等效声级加权与周期聚合。

const HOUR = 3_600_000;
const DAY = HOUR * 24;
const GAP_OPTIONS = [0, 30, 60, 120, 180];
const BUCKET_LIMITS = [60, 70, 80, 85, 90];
const BUCKET_LABELS = ['<60 dB', '60–70', '70–80', '80–85', '85–90', '≥90 dB'];

function compareText(left, right) {
  return left < right ? -1 : Number(left > right);
}

function identity(row) {
  return {
    id: JSON.stringify([row.name, row.manufacturer, row.model]),
    name: row.name || row.model || '未知耳机',
    subtitle: [row.manufacturer, row.model].filter(Boolean).join(' · '),
  };
}

function union(rows) {
  const timeline = [];
  let previousEnd = -Infinity;
  for (const row of rows) {
    if (row.end <= previousEnd) continue;
    const start = Math.max(row.start, previousEnd);
    timeline.push(start === row.start ? row : { ...row, start });
    previousEnd = row.end;
  }
  return timeline;
}

function measuredDbValue(row) {
  return Number.isFinite(row.db) && row.measured !== false ? row.db : null;
}

export function buildLibrary(rows, exportDate) {
  rows.sort(
    (a, b) =>
      a.start - b.start ||
      a.end - b.end ||
      compareText(a.identifier ?? '', b.identifier ?? '') ||
      (measuredDbValue(b) ?? -1) - (measuredDbValue(a) ?? -1)
  );
  const latestByIdentifier = new Map();
  for (const row of rows) {
    if (row.identifier) latestByIdentifier.set(row.identifier, row);
  }
  // 同一设备的历史记录共用最新身份，避免逐条序列化设备键。
  for (const [identifier, row] of latestByIdentifier) latestByIdentifier.set(identifier, identity(row));
  const devices = new Map();
  const portions = rows.map((row) => {
    const info = latestByIdentifier.get(row.identifier) ?? identity(row);
    if (!devices.has(info.id)) devices.set(info.id, { ...info, timeline: [] });
    const portion = {
      start: row.start,
      end: row.end,
      db: measuredDbValue(row),
      name: info.name,
      deviceId: info.id,
      source: row.source,
    };
    devices.get(info.id).timeline.push(portion);
    return portion;
  });
  const combined = union(portions);
  const summaries = Array.from(devices.values(), (device) => {
    device.timeline = union(device.timeline);
    const { id, name, subtitle, timeline } = device;
    return { id, name, subtitle, totalSeconds: totalWithGaps(timeline, 60_000) };
  });
  summaries.sort((a, b) => b.totalSeconds - a.totalSeconds || compareText(a.id, b.id));
  return { combined, devices, summaries, exportDate: Math.max(exportDate ?? -Infinity, combined.at(-1).end) };
}

function* clip(timeline, start, end) {
  let low = 0;
  let high = timeline.length;
  while (low < high) {
    const mid = Math.floor((low + high) / 2);
    if (timeline[mid].end <= start) low = mid + 1;
    else high = mid;
  }
  for (let index = low; index < timeline.length && timeline[index].start < end; index++) {
    const row = timeline[index];
    const first = Math.max(row.start, start);
    const last = Math.min(row.end, end);
    yield first === row.start && last === row.end ? row : { ...row, start: first, end: last };
  }
}

function* withGaps(timeline, maximumGap) {
  let previous;
  for (const row of timeline) {
    // 估算空档按唯一设备身份 deviceId 匹配，只增加收听时长，不参与来源和音量。
    if (previous?.deviceId === row.deviceId && row.start > previous.end && row.start - previous.end <= maximumGap) {
      yield { start: previous.end, end: row.start, db: null, name: row.name, deviceId: row.deviceId, source: '' };
    }
    yield row;
    previous = row;
  }
}

function totalWithGaps(timeline, maximumGap) {
  let total = 0;
  for (const row of withGaps(timeline, maximumGap)) total += (row.end - row.start) / 1000;
  return total;
}

function dayKey(date) {
  const year = String(date.getFullYear()).padStart(4, '0');
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

function dayNumber(day) {
  return Date.parse(`${day}T00:00:00Z`) / DAY;
}

function nextHour(date, end) {
  const now = date.getTime();
  const elapsed = (date.getMinutes() * 60 + date.getSeconds()) * 1000 + date.getMilliseconds();
  const stop = Math.min(end, now + HOUR - elapsed);
  const offset = date.getTimezoneOffset();
  if (new Date(stop - 1).getTimezoneOffset() === offset) return stop;

  // 半小时夏令时等变化可能落在小时内部，先按偏移量变化点截断。
  let low = now + 1;
  let high = stop - 1;
  while (low < high) {
    const mid = Math.floor((low + high) / 2);
    if (new Date(mid).getTimezoneOffset() === offset) low = mid + 1;
    else high = mid;
  }
  return low;
}

function add(buckets, key, value) {
  buckets[key] = (buckets[key] ?? 0) + value;
}

function largest(totals, key) {
  let result = null;
  for (const [label, seconds] of Object.entries(totals)) {
    if (!result || seconds > result.seconds) result = { [key]: label, seconds };
  }
  return result;
}

function streak(days) {
  let longest = null;
  let previous = -Infinity;
  let count = 0;
  let from = null;
  for (const day of days) {
    const current = dayNumber(day);
    if (current - previous !== 1) {
      from = day;
      count = 0;
    }
    count++;
    if (count > (longest?.days ?? 0)) longest = { days: count, from, to: day };
    previous = current;
  }
  return longest;
}

function localDayNumber(timestamp) {
  return dayNumber(dayKey(new Date(timestamp)));
}

function reportRows(library, options) {
  const { deviceId = '', start = -Infinity, end = Infinity, gapSeconds = 60 } = options;
  const timeline = deviceId ? library.devices.get(deviceId)?.timeline : library.combined;
  if (!timeline || !(start < end) || !GAP_OPTIONS.includes(gapSeconds)) throw new Error('请选择有效的设备和日期范围。');
  return withGaps(clip(timeline, start, end), gapSeconds * 1000);
}

function appendSession(sessions, row, duration) {
  let currentSession = sessions.at(-1);
  if (!currentSession || currentSession.deviceId !== row.deviceId || row.start - currentSession.end > 180_000) {
    currentSession = { start: row.start, end: row.start, duration: 0, deviceName: row.name, deviceId: row.deviceId };
    sessions.push(currentSession);
  }
  currentSession.end = row.end;
  currentSession.duration += duration;
}

function countedSessions(sessions) {
  const counted = sessions.filter((session) => session.duration >= 60);
  return counted.length ? counted : sessions;
}

// 日历明细只遍历二分裁剪后的当天记录，不重复汇总音量、趋势和其他设备。
export function daySessions(library, options) {
  const sessions = [];
  for (const row of reportRows(library, options)) {
    appendSession(sessions, row, (row.end - row.start) / 1000);
  }
  return countedSessions(sessions);
}

export function createReport(library, options = {}) {
  const { deviceId = '', start = -Infinity, end = Infinity, gapSeconds = 60, includeSessions = false } = options;
  const dailyTotals = Object.create(null);
  const monthly = Object.create(null);
  const hourlyTotals = Object.create(null);
  const weekdayTotals = Object.create(null);
  const sourceTotals = Object.create(null);
  const volumeBuckets = BUCKET_LABELS.map((label) => ({ label, seconds: 0 }));
  const sessions = [];
  let totalSeconds = 0;
  let measuredSeconds = 0;
  let loudSeconds = 0;
  let energy = 0;
  let first = null;
  let last = null;

  for (const row of reportRows(library, options)) {
    const duration = (row.end - row.start) / 1000;
    first ??= row.start;
    last = row.end;
    totalSeconds += duration;
    if (row.source) add(sourceTotals, row.source, duration);
    if (Number.isFinite(row.db)) {
      measuredSeconds += duration;
      energy += duration * 10 ** (row.db / 10);
      if (row.db >= 80) loudSeconds += duration;
      const bucket = BUCKET_LIMITS.findIndex((limit) => row.db < limit);
      volumeBuckets[bucket < 0 ? 5 : bucket].seconds += duration;
    }
    appendSession(sessions, row, duration);
    for (let cursor = row.start; cursor < row.end; ) {
      const date = new Date(cursor);
      const limit = nextHour(date, row.end);
      const seconds = (limit - cursor) / 1000;
      const day = dayKey(date);
      add(dailyTotals, day, seconds);
      add(monthly, day.slice(0, 7), seconds);
      add(hourlyTotals, date.getHours(), seconds);
      add(weekdayTotals, date.getDay(), seconds);
      cursor = limit;
    }
  }

  const days = Object.keys(dailyTotals).sort();
  const effectiveSessions = countedSessions(sessions);
  const sessionTotal = effectiveSessions.reduce((total, session) => total + session.duration, 0);
  const longestSessionSeconds = effectiveSessions.reduce((longest, session) => Math.max(longest, session.duration), 0);
  const reportStart = Number.isFinite(start) ? start : first;
  const reportEnd = Number.isFinite(end) ? end - 1 : last === null ? null : last - 1;
  const span =
    reportStart === null || reportEnd === null ? 0 : localDayNumber(reportEnd) - localDayNumber(reportStart) + 1;
  const scopedDevices = (
    start === -Infinity && end === Infinity && gapSeconds === 60
      ? library.summaries
      : library.summaries.map((device) => ({
          ...device,
          totalSeconds: totalWithGaps(clip(library.devices.get(device.id).timeline, start, end), gapSeconds * 1000),
        }))
  )
    .filter((device) => (!deviceId || device.id === deviceId) && device.totalSeconds > 0)
    .sort((a, b) => b.totalSeconds - a.totalSeconds || compareText(a.id, b.id));
  return {
    first,
    last,
    totalSeconds,
    measuredSeconds,
    selectedDeviceId: deviceId,
    exportDate: library.exportDate,
    avgDb: measuredSeconds ? 10 * Math.log10(energy / measuredSeconds) : null,
    ge80Percent: measuredSeconds ? (loudSeconds / measuredSeconds) * 100 : 0,
    activeDayCount: days.length,
    dailyAvgSeconds: span > 0 ? totalSeconds / span : 0,
    activeDayAverage: days.length ? totalSeconds / days.length : 0,
    sessionCount: effectiveSessions.length,
    avgSessionSeconds: effectiveSessions.length ? sessionTotal / effectiveSessions.length : 0,
    longestSessionSeconds,
    dailyTotals,
    monthly,
    hourlyTotals,
    weekdayTotals,
    sourceTotals,
    volumeBuckets,
    devices: scopedDevices,
    allDevices: library.summaries,
    longestDay: largest(dailyTotals, 'day'),
    longestStreak: streak(days),
    bestMonth: largest(monthly, 'month'),
    recentSessions: effectiveSessions.slice(-6).reverse(),
    ...(includeSessions && { sessions: effectiveSessions }),
  };
}

export function rankingResults(library, { now, periods }) {
  const scopes = ['week', 'month', 'year'];
  const results = {};
  for (const scope of scopes) {
    const { period, start } = periods?.[scope] ?? {};
    if (!period || !Number.isFinite(now) || !Number.isFinite(start) || start > now) {
      throw new Error('无法确定当前榜单周期。');
    }
    let milliseconds = 0;
    for (const row of clip(library.combined, start, now)) milliseconds += row.end - row.start;
    results[scope] = { period, minutes: Math.floor(milliseconds / 60_000) };
  }
  return results;
}
