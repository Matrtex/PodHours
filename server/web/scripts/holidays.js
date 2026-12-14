/* 全球 15 大特殊节日自动检测、差异化 Canvas 动态场景、矢量圣诞树与节庆交互系统 */
import { drawFestivalCanvas, syncFestivalChrome as syncFestivalDecor } from './holiday-effects.js';

export { drawFestivalCanvas };

export const FESTIVAL_IDS = new Set([
  'christmas',
  'newyear',
  'orthodox',
  'spring',
  'valentine',
  'lantern',
  'stpatrick',
  'sakurafest',
  'easter',
  'musicday',
  'duanwu',
  'midautumn',
  'halloween',
  'thanksgiving',
  'eid',
]);

const WINTRY_FESTIVALS = new Set(['christmas', 'newyear', 'orthodox']);

export function isFestivalTheme(themeId) {
  return FESTIVAL_IDS.has(themeId);
}

export function isWintryFestival(themeId) {
  return WINTRY_FESTIVALS.has(themeId);
}

let chineseFmt = null;
let islamicFmt = null;

function calendarMonthDay(date, calendarName) {
  try {
    let fmt = calendarName === 'chinese' ? chineseFmt : islamicFmt;
    if (!fmt) {
      fmt = new Intl.DateTimeFormat(`en-u-ca-${calendarName}`, { month: 'numeric', day: 'numeric' });
      if (calendarName === 'chinese') chineseFmt = fmt;
      else islamicFmt = fmt;
    }
    const parts = fmt.formatToParts(date);
    const rawMonth = parts.find((p) => p.type === 'month')?.value || '';
    const isLeap = /bis/i.test(rawMonth);
    const month = Number.parseInt(rawMonth, 10);
    const day = Number.parseInt(parts.find((p) => p.type === 'day')?.value || '0', 10);
    return Number.isFinite(month) && Number.isFinite(day) ? { month, day, isLeap } : null;
  } catch {
    return null;
  }
}

function easterSundayMonthDay(year) {
  const a = year % 19;
  const b = Math.floor(year / 100);
  const c = year % 100;
  const d = Math.floor(b / 4);
  const e = b % 4;
  const f = Math.floor((b + 8) / 25);
  const g = Math.floor((b - f + 1) / 3);
  const h = (19 * a + b - d - g + 15) % 30;
  const i = Math.floor(c / 4);
  const k = c % 4;
  const l = (32 + 2 * e + 2 * i - h - k) % 7;
  const m = Math.floor((a + 11 * h + 22 * l) / 451);
  const month = Math.floor((h + l - 7 * m + 114) / 31);
  const day = ((h + l - 7 * m + 114) % 31) + 1;
  return [month, day];
}

/** 按本地公历 + 农历 + 伊斯兰历离线检测当天对应的全球节日主题 ID */
export function detectHolidayTheme(date = new Date()) {
  const year = date.getFullYear();
  const month = date.getMonth() + 1;
  const day = date.getDate();
  const weekday = date.getDay();

  if (month === 12 && day >= 24 && day <= 26) return 'christmas';
  if ((month === 12 && day === 31) || (month === 1 && day <= 2)) return 'newyear';
  if (month === 1 && (day === 6 || day === 7)) return 'orthodox';
  if ((month === 10 && day === 31) || (month === 11 && day === 1)) return 'halloween';
  if (month === 6 && day === 21) return 'musicday';
  if (month === 3 && day === 17) return 'stpatrick';
  if (month === 2 && day === 14) return 'valentine';

  const [em, ed] = easterSundayMonthDay(year);
  if ((month === em && (day === ed || day === ed + 1)) || (month === 4 && day === 22)) {
    return 'easter';
  }
  if (month === 11 && weekday === 4 && day >= 22 && day <= 28) {
    return 'thanksgiving';
  }

  const lunar = calendarMonthDay(date, 'chinese');
  if (lunar && !lunar.isLeap) {
    if (lunar.month === 1 && lunar.day === 15) return 'lantern';
    if (lunar.month === 1 && lunar.day >= 1 && lunar.day <= 7) return 'spring';
    const tomorrow = new Date(date.getFullYear(), date.getMonth(), date.getDate() + 1, 12, 0, 0);
    const tomorrowLunar = calendarMonthDay(tomorrow, 'chinese');
    if (tomorrowLunar && !tomorrowLunar.isLeap && tomorrowLunar.month === 1 && tomorrowLunar.day === 1) {
      return 'spring';
    }
    if (lunar.month === 5 && lunar.day === 5) return 'duanwu';
    if (lunar.month === 7 && lunar.day === 7) return 'valentine';
    if (lunar.month === 8 && lunar.day === 15) return 'midautumn';
  }

  if ((month === 3 && day >= 28) || (month === 4 && day <= 5)) {
    return 'sakurafest';
  }

  const hijri = calendarMonthDay(date, 'islamic-umalqura');
  if (hijri && ((hijri.month === 10 && hijri.day <= 3) || (hijri.month === 12 && hijri.day >= 10 && hijri.day <= 12))) {
    return 'eid';
  }

  return null;
}

export const FESTIVAL_LABELS = {
  christmas: '圣诞夜',
  newyear: '元旦跨年',
  orthodox: '冬日星夜',
  spring: '农历春节',
  valentine: '情人节 / 七夕',
  lantern: '元宵灯会',
  stpatrick: '圣帕特里克节',
  sakurafest: '樱花花见季',
  easter: '复活节 / 地球日',
  musicday: '国际音乐日',
  duanwu: '端午节',
  midautumn: '中秋节',
  halloween: '万圣夜',
  thanksgiving: '感恩节',
  eid: '开斋 · 星月夜',
};

const FESTIVAL_BOKEH_MAP = {
  christmas: {
    topMist: '247, 201, 110',
    accentCore: '247, 201, 110',
    accentRim: '255, 224, 152',
    bokeh: [
      [0.1, 0.14, 72, '216, 32, 48', 0.19],
      [0.24, 0.08, 54, '247, 201, 110', 0.19],
      [0.45, 0.13, 60, '24, 168, 92', 0.15],
      [0.7, 0.11, 66, '247, 201, 110', 0.17],
      [0.88, 0.16, 78, '216, 32, 48', 0.19],
      [0.15, 0.84, 80, '24, 168, 92', 0.14],
      [0.84, 0.8, 74, '247, 201, 110', 0.16],
    ],
  },
  orthodox: {
    topMist: '158, 208, 255',
    accentCore: '216, 240, 255',
    accentRim: '126, 186, 255',
    bokeh: [
      [0.18, 0.12, 84, '126, 186, 255', 0.18],
      [0.78, 0.16, 72, '242, 206, 126', 0.15],
    ],
  },
  newyear: {
    topMist: '251, 211, 106',
    accentCore: '255, 232, 166',
    accentRim: '126, 146, 255',
    bokeh: [
      [0.2, 0.15, 72, '251, 211, 106', 0.16],
      [0.8, 0.18, 76, '102, 132, 255', 0.15],
    ],
  },
};

export function getFestivalParticleStyle(themeId) {
  return FESTIVAL_BOKEH_MAP[themeId] || null;
}

export function syncFestivalChrome(effectiveTheme, onFabCycle) {
  syncFestivalDecor(effectiveTheme, isFestivalTheme, FESTIVAL_LABELS, onFabCycle);
}
