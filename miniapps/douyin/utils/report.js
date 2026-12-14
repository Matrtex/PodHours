// 由聆听片段生成小程序报告：时长、日均、分贝负荷、设备排行、14 天趋势、24 小时分布与成就。
var DAY = 86400000;

function pad(n) {
  return n < 10 ? '0' + n : String(n);
}
function dayKey(ms) {
  var d = new Date(ms);
  return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
}
function formatMinutes(min) {
  var m = Math.round(min);
  if (m < 60) return m + ' 分钟';
  var h = Math.floor(m / 60);
  return h + ' 小时' + (m % 60 ? ' ' + (m % 60) + ' 分' : '');
}

// WHO 安全聆听：80 dB 每周 40 小时，每增加 3 dB 允许时长减半
function whoAllowedHours(db) {
  return 40 * Math.pow(2, (80 - db) / 3);
}

function streaks(days) {
  var sorted = Object.keys(days).sort();
  var best = 0;
  var run = 0;
  var prev = null;
  sorted.forEach(function (key) {
    var t = new Date(key + 'T12:00:00').getTime();
    run = prev !== null && Math.round((t - prev) / DAY) === 1 ? run + 1 : 1;
    best = Math.max(best, run);
    prev = t;
  });
  return { best: best, current: run };
}

function buildReport(rows, exportDate) {
  var end = exportDate || (rows.length ? rows[rows.length - 1].end : Date.now());
  var days = {};
  var devices = {};
  var hours = [];
  var totalMin = 0;
  var energy = 0;
  var peak = 0;
  var nightMin = 0;
  var weekDose = 0;
  for (var h = 0; h < 24; h += 1) hours.push(0);

  rows.forEach(function (r) {
    var min = (r.end - r.start) / 60000;
    totalMin += min;
    energy += min * Math.pow(10, r.db / 10);
    peak = Math.max(peak, r.db);
    var key = dayKey(r.start);
    days[key] = (days[key] || 0) + min;
    devices[r.name] = (devices[r.name] || 0) + min;
    var hour = new Date(r.start).getHours();
    hours[hour] += min;
    if (hour >= 23 || hour < 5) nightMin += min;
    if (r.start >= end - 7 * DAY) weekDose += min / 60 / whoAllowedHours(r.db);
  });

  var activeDays = Object.keys(days).length;
  var avgDb = totalMin ? Math.round(((10 * Math.log(energy / totalMin)) / Math.LN10) * 10) / 10 : 0;
  var deviceList = Object.keys(devices)
    .map(function (name) {
      return {
        name: name,
        minutes: devices[name],
        label: formatMinutes(devices[name]),
        pct: totalMin ? Math.round((devices[name] / totalMin) * 100) : 0,
      };
    })
    .sort(function (a, b) {
      return b.minutes - a.minutes;
    })
    .slice(0, 6);

  var trend = [];
  var trendMax = 1;
  for (var i = 13; i >= 0; i -= 1) {
    var t = end - i * DAY;
    var value = days[dayKey(t)] || 0;
    trendMax = Math.max(trendMax, value);
    trend.push({ label: new Date(t).getMonth() + 1 + '/' + new Date(t).getDate(), minutes: Math.round(value) });
  }
  trend.forEach(function (item) {
    item.pct = Math.round((item.minutes / trendMax) * 100);
  });
  var hourMax = Math.max.apply(null, hours.concat([1]));
  var hourBars = hours.map(function (v, idx) {
    return { hour: idx, pct: Math.round((v / hourMax) * 100) };
  });

  var streak = streaks(days);
  var whoPct = Math.round(weekDose * 100);
  var achievements = [
    { title: '初次聆听', desc: '导入第一段聆听记录', done: rows.length > 0 },
    { title: '百小时俱乐部', desc: '累计聆听 100 小时', done: totalMin >= 6000 },
    { title: '七日连听', desc: '连续 7 天都在听', done: streak.best >= 7 },
    { title: '月度坚持', desc: '连续 30 天都在听', done: streak.best >= 30 },
    { title: '温柔耳朵', desc: '平均声级不超过 70 dB', done: totalMin > 0 && avgDb <= 70 },
    { title: '夜猫子', desc: '深夜累计聆听 10 小时', done: nightMin >= 600 },
    { title: '多设备玩家', desc: '使用过 3 款以上耳机', done: Object.keys(devices).length >= 3 },
    { title: '安全周', desc: '近 7 天 WHO 负荷低于 100%', done: totalMin > 0 && whoPct < 100 },
  ];

  return {
    totalLabel: formatMinutes(totalMin),
    totalHours: Math.round(totalMin / 60),
    activeDays: activeDays,
    dailyLabel: formatMinutes(activeDays ? totalMin / activeDays : 0),
    avgDb: avgDb,
    peakDb: peak,
    whoPct: whoPct,
    whoLevel: whoPct < 60 ? 'safe' : whoPct < 100 ? 'warn' : 'danger',
    streak: streak.current,
    bestStreak: streak.best,
    devices: deviceList,
    trend: trend,
    hours: hourBars,
    achievements: achievements,
    unlocked: achievements.filter(function (a) {
      return a.done;
    }).length,
    sessions: rows.length,
    range: rows.length ? dayKey(rows[0].start) + ' ~ ' + dayKey(rows[rows.length - 1].end) : '',
  };
}

module.exports = { buildReport: buildReport, whoAllowedHours: whoAllowedHours, formatMinutes: formatMinutes };
