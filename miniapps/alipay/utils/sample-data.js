// 由 tools/sync_light_clients.py 自动生成，请勿手动修改。
// 生成一套逼真的 180 天模拟耳机音频暴露原始记录，供未导出 Apple 健康包的访客体验完整功能。
function generateSampleListeningData() {
  const now = new Date();
  now.setMinutes(0, 0, 0);
  const exportDate = now.getTime();
  const rows = [];

  const devices = [
    {
      name: 'AirPods Pro 3',
      manufacturer: 'Apple Inc.',
      model: 'A3264',
      identifier: 'sample-airpods-pro-3',
      source: 'iPhone',
      baseDb: 68,
    },
    {
      name: 'Sony WH-1000XM6',
      manufacturer: 'Sony',
      model: 'WH-1000XM6',
      identifier: 'sample-sony-xm6',
      source: 'iPhone',
      baseDb: 74,
    },
    {
      name: 'AirPods Max (USB-C)',
      manufacturer: 'Apple Inc.',
      model: 'A3184',
      identifier: 'sample-airpods-max-usbc',
      source: 'MacBook Pro',
      baseDb: 71,
    },
    {
      name: 'Bose QuietComfort Ultra Headphones (2nd Gen)',
      manufacturer: 'Bose',
      model: 'Bose QuietComfort Ultra Headphones (2nd Gen)',
      identifier: 'sample-bose-qc-ultra-2',
      source: 'iPhone',
      baseDb: 66,
    },
  ];

  // 确定性伪随机生成器，确保每次体验数据稳定且带有自然的日常波动。
  let seed = 20261213;
  const nextRand = () => {
    seed = (seed * 1664525 + 1013904223) >>> 0;
    return seed / 4294967296;
  };

  const addSegment = (startMs, minutes, device, dbOffset) => {
    const stepMs = 15 * 60 * 1000;
    let cursor = startMs;
    const endLimit = startMs + minutes * 60 * 1000;
    while (cursor < endLimit) {
      const segEnd = Math.min(endLimit, cursor + stepMs);
      const jitter = (nextRand() - 0.45) * 7.5;
      const db = Math.max(46, Math.min(91, Math.round((device.baseDb + dbOffset + jitter) * 10) / 10));
      rows.push({
        start: cursor,
        end: segEnd,
        db,
        name: device.name,
        manufacturer: device.manufacturer,
        model: device.model,
        identifier: device.identifier,
        source: device.source,
      });
      cursor = segEnd + (nextRand() > 0.7 ? 20000 : 0);
    }
  };

  for (let offset = 179; offset >= 0; offset -= 1) {
    const day = new Date(exportDate - offset * 86400000);
    const weekday = day.getDay();
    const isWeekend = weekday === 0 || weekday === 6;
    // 在前段留几天自然间断，后 24 天保持连续活跃以便直观体验连续天数与勋章解锁。
    if (offset > 28 && offset < 165 && nextRand() < 0.14) continue;

    const baseDate = new Date(day.getFullYear(), day.getMonth(), day.getDate()).getTime();
    if (!isWeekend) {
      // 早间通勤（AirPods Pro 3）
      const morningStart = baseDate + (8 * 60 + Math.floor(nextRand() * 25)) * 60000;
      addSegment(morningStart, 36 + Math.floor(nextRand() * 24), devices[0], 3.5);

      // 下午专注工作（Sony WH-1000XM6 或 AirPods Max (USB-C)）
      const focusDevice = offset % 3 === 0 ? devices[2] : devices[1];
      const focusStart = baseDate + (14 * 60 + Math.floor(nextRand() * 45)) * 60000;
      addSegment(focusStart, 55 + Math.floor(nextRand() * 55), focusDevice, nextRand() > 0.85 ? 8.2 : 1.0);

      // 晚间或深夜轻听
      if (nextRand() > 0.32) {
        const nightHour = nextRand() > 0.45 ? 22 : 23;
        const nightStart = baseDate + (nightHour * 60 + Math.floor(nextRand() * 40)) * 60000;
        addSegment(nightStart, 28 + Math.floor(nextRand() * 34), devices[0], -5.5);
      }
    } else {
      // 周末长时沉浸与午后音乐会时段
      const morningStart = baseDate + (10 * 60 + Math.floor(nextRand() * 40)) * 60000;
      addSegment(morningStart, 75 + Math.floor(nextRand() * 65), devices[2], 2.0);

      const eveningStart = baseDate + (19 * 60 + Math.floor(nextRand() * 50)) * 60000;
      const eveningDevice = nextRand() > 0.5 ? devices[1] : devices[3];
      addSegment(eveningStart, 80 + Math.floor(nextRand() * 110), eveningDevice, nextRand() > 0.82 ? 7.5 : -1.5);
    }
  }

  return { rows, exportDate };
}

module.exports = { generateSampleListeningData };
