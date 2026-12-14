// 快应用端聆听报告汇总与 WHO 安全聆听预算算法
const DAY = 86400000;

export function whoAllowedHours(db) {
  return 40 * Math.pow(2, (80 - db) / 3);
}

export function formatMinutes(min) {
  const m = Math.round(min);
  if (m < 60) return `${m} 分钟`;
  const h = Math.floor(m / 60);
  return `${h} 小时${m % 60 ? ` ${m % 60} 分` : ''}`;
}

export function summarizeListening(rows, exportDate) {
  const end = exportDate || (rows.length ? rows[rows.length - 1].end : Date.now());
  const days = {};
  const devices = {};
  let totalMin = 0;
  let energy = 0;
  let peakDb = 0;
  let weekDose = 0;

  for (const r of rows) {
    const min = (r.end - r.start) / 60000;
    totalMin += min;
    energy += min * Math.pow(10, r.db / 10);
    if (r.db > peakDb) peakDb = r.db;
    const d = new Date(r.start);
    const key = `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;
    days[key] = (days[key] || 0) + min;
    devices[r.name] = (devices[r.name] || 0) + min;
    if (r.start >= end - 7 * DAY) weekDose += min / 60 / whoAllowedHours(r.db);
  }

  const activeDays = Object.keys(days).length;
  const avgDb = totalMin ? Math.round(10 * Math.log10(energy / totalMin) * 10) / 10 : 0;
  const topDevices = Object.entries(devices)
    .map(([name, minutes]) => ({
      name,
      label: formatMinutes(minutes),
      pct: totalMin ? Math.round((minutes / totalMin) * 100) : 0,
    }))
    .sort((a, b) => b.pct - a.pct)
    .slice(0, 5);

  return {
    totalLabel: formatMinutes(totalMin),
    dailyLabel: formatMinutes(activeDays ? totalMin / activeDays : 0),
    activeDays,
    avgDb,
    peakDb,
    whoPct: Math.round(weekDose * 100),
    devices: topDevices,
    sessions: rows.length,
  };
}
