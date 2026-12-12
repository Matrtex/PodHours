import { formatDuration, formatNumber, languages, locale, localizeStatus, translate } from './locale.js';
import { buildFunSummary } from './report-fun.js';

const themes = {
  dusk: { colors: ['#344777', '#12182b', '#0b111e'], accent: '#c2d2ff', text: '#f6f7fb', muted: '#d8dbe4' },
  moss: { colors: ['#34564c', '#182c27', '#101d1a'], accent: '#cee9be', text: '#f6f7fb', muted: '#d8dbe4' },
  ember: { colors: ['#703c38', '#362321', '#251816'], accent: '#ffd0b7', text: '#f6f7fb', muted: '#d8dbe4' },
  frost: { colors: ['#dce9f7', '#b6d2ee', '#8ab4dc'], accent: '#0b4f8c', text: '#0f2030', muted: '#33526e', kind: 'frost' },
  glass: { colors: ['#0e2b45', '#134c57', '#0b1929'], accent: '#7ce8d3', text: '#f3f7fa', muted: '#b9d4dd', kind: 'glass' },
  vinyl: { colors: ['#1f1c18', '#141210', '#090807'], accent: '#f0c57b', text: '#f8f2e7', muted: '#cbbba3', kind: 'vinyl' },
};

const copy = {
  title: '我的聆听人格',
  night: '夜间听众', day: '白天听众', loud: '高音量常客', allDay: '全天候听众', streak: '长跑听众',
  long: '长听', short: '短听', regular: '规律', flexible: '随心', quiet: '轻声', bright: '响亮',
  activeDays: '活跃天数', sessions: '聆听次数', averageLevel: '平均音量',
  listeningTime: '累计聆听时长', hourly: '每日时段分布',
  name: 'PodHours-聆听人格.png',
};

const posterCopy = (language) => Object.fromEntries(
  Object.entries(copy).map(([key, value]) => [key, translate(value, language)]),
);

function persona(report, text) {
  const nightHours = [22, 23, 0, 1, 2, 3, 4, 5];
  const nightSeconds = nightHours.reduce((total, hour) => total + (report.hourlyTotals[hour] || 0), 0);
  const activeShare = report.dailyAvgSeconds / Math.max(1, report.activeDayAverage);
  const longSessions = report.avgSessionSeconds >= 40 * 60;
  const consistent = report.activeDayCount >= 10 && activeShare >= 0.7;
  const traits = [longSessions ? text.long : text.short, consistent ? text.regular : text.flexible];
  if (Number.isFinite(report.avgDb)) traits.push(report.avgDb < 70 ? text.quiet : text.bright);
  let title = nightSeconds / report.totalSeconds >= 0.3 ? text.night : text.day;
  if (report.activeDayCount >= 7 && report.avgDb >= 85) title = text.loud;
  else if (report.activeDayCount >= 7 && report.dailyAvgSeconds >= 6 * 3600) title = text.allDay;
  else if ((report.longestStreak?.days ?? 0) >= 365) title = text.streak;
  return { title, traits };
}

export function listeningPersona(report) {
  return persona(report, posterCopy(locale));
}

function paintHourlyChart(context, values, { x, y, width, height, accent, rtl }) {
  const hours = Array.from({ length: 24 }, (_, hour) => values[hour] || 0);
  const maximum = Math.max(1, ...hours);
  const step = width / hours.length;
  const barWidth = step * 0.57;
  context.fillStyle = accent;
  hours.forEach((seconds, index) => {
    const barHeight = Math.max(6, height * seconds / maximum);
    context.globalAlpha = seconds ? 0.52 + 0.48 * seconds / maximum : 0.22;
    context.beginPath();
    const column = rtl ? 23 - index : index;
    context.roundRect(x + column * step + (step - barWidth) / 2, y + height - barHeight, barWidth, barHeight, 3);
    context.fill();
  });
  context.globalAlpha = 1;
}

function paintPosterDecoration(context, style, width, height, square) {
  context.save();
  if (style.kind === 'frost') {
    // 顶部柔和雪丘曲线与角落冰晶雪花
    context.fillStyle = 'rgba(255, 255, 255, 0.52)';
    context.beginPath();
    context.moveTo(0, 0);
    context.lineTo(width, 0);
    context.lineTo(width, square ? 52 : 76);
    context.bezierCurveTo(width * 0.72, square ? 34 : 46, width * 0.35, square ? 74 : 108, 0, square ? 48 : 66);
    context.closePath();
    context.fill();

    // 六角结晶雪花点缀
    const flakes = [
      [width - 110, 140, 26, 0.38],
      [width - 175, 215, 16, 0.25],
      [115, height - 125, 22, 0.28],
    ];
    context.strokeStyle = '#ffffff';
    context.lineWidth = 2.2;
    for (const [cx, cy, r, alpha] of flakes) {
      context.globalAlpha = alpha;
      for (let i = 0; i < 6; i += 1) {
        const angle = (Math.PI / 3) * i;
        const x2 = cx + Math.cos(angle) * r;
        const y2 = cy + Math.sin(angle) * r;
        context.beginPath();
        context.moveTo(cx, cy);
        context.lineTo(x2, y2);
        context.stroke();
      }
    }
  } else if (style.kind === 'glass') {
    // 液态玻璃折射光斑与圆角描边玻璃卡片
    const glow = context.createRadialGradient(width * 0.85, height * 0.14, 20, width * 0.85, height * 0.14, 480);
    glow.addColorStop(0, 'rgba(124, 232, 211, 0.32)');
    glow.addColorStop(1, 'rgba(124, 232, 211, 0)');
    context.fillStyle = glow;
    context.fillRect(0, 0, width, height);

    context.fillStyle = 'rgba(255, 255, 255, 0.075)';
    context.strokeStyle = 'rgba(255, 255, 255, 0.26)';
    context.lineWidth = 2;
    context.beginPath();
    context.roundRect(44, 48, width - 88, height - 96, 40);
    context.fill();
    context.stroke();
  } else if (style.kind === 'vinyl') {
    // 右上角复古黑胶唱片纹路
    const cx = width - 90;
    const cy = square ? 180 : 250;
    context.strokeStyle = 'rgba(240, 197, 123, 0.16)';
    context.lineWidth = 1.6;
    for (let radius = 64; radius <= 240; radius += 14) {
      context.beginPath();
      context.arc(cx, cy, radius, 0, Math.PI * 2);
      context.stroke();
    }
    context.fillStyle = 'rgba(240, 197, 123, 0.24)';
    context.beginPath();
    context.arc(cx, cy, 42, 0, Math.PI * 2);
    context.fill();
  }
  context.restore();
}

function paintPoster(canvas, report, bounds, theme, ratio, language, includeFun = true) {
  const text = posterCopy(language);
  const style = themes[theme] || themes.dusk;
  const square = ratio === '1:1';
  canvas.width = 1080;
  canvas.height = square ? 1080 : 1920;
  const context = canvas.getContext('2d');
  if (!context) return false;
  const rtl = language === 'ar';
  context.direction = rtl ? 'rtl' : 'ltr';

  const y = square
    ? { brand: 94, heading: 196, persona: 289, tags: 346, durationLabel: 443, duration: 536, range: 587, chartLabel: 651, chart: 677, chartHeight: 73, values: 874, labels: 916, fun: 974, footer: 1024 }
    : { brand: 132, heading: 419, persona: 571, tags: 663, durationLabel: 855, duration: 983, range: 1063, chartLabel: 1199, chart: 1240, chartHeight: 175, values: 1612, labels: 1676, fun: 1756, footer: 1836 };
  const left = 76;
  const right = canvas.width - left;
  const width = right - left;
  const background = context.createLinearGradient(0, 0, canvas.width * 0.6, canvas.height);
  style.colors.forEach((color, index) => background.addColorStop(index / (style.colors.length - 1), color));
  context.fillStyle = background;
  context.fillRect(0, 0, canvas.width, canvas.height);
  paintPosterDecoration(context, style, canvas.width, canvas.height, square);

  const light = style.text;
  const muted = style.muted;
  const leading = rtl ? right : left;
  function label(value, x, baseline, size, color, weight = 500, maxWidth = width) {
    context.fillStyle = color;
    context.font = `${weight} ${size}px system-ui, "PingFang SC", "Microsoft YaHei", sans-serif`;
    context.fillText(value, x, baseline, maxWidth);
  }
  function rule(baseline) {
    context.fillStyle = style.kind === 'frost' ? 'rgba(15, 32, 48, 0.16)' : '#ffffff36';
    context.fillRect(left, baseline, width, 1);
  }
  const profile = persona(report, text);
  const time = formatDuration(report.totalSeconds, language);
  const dates = new Intl.DateTimeFormat(language, { dateStyle: 'medium', calendar: 'gregory' });
  const dateRange = bounds.start && bounds.end ? dates.formatRange(
    new Date(`${bounds.start}T00:00:00`), new Date(`${bounds.end}T00:00:00`),
  ) : translate('全部记录', language);
  label('PodHours', leading, y.brand, square ? 32 : 40, light, 700);
  rule(y.brand + 27);
  label(text.title, leading, y.heading, square ? 38 : 54, light, 700);
  label(profile.title, leading, y.persona, square ? 75 : 96, style.accent, 750);
  label(profile.traits.join(' · '), leading, y.tags, square ? 32 : 42, muted);

  label(text.listeningTime, leading, y.durationLabel, square ? 29 : 38, muted);
  label(time, leading, y.duration, square ? 87 : 116, light, 750);
  label(dateRange, leading, y.range, square ? 28 : 34, muted);
  label(text.hourly, leading, y.chartLabel, square ? 25 : 31, muted);
  paintHourlyChart(context, report.hourlyTotals, { x: left, y: y.chart, width, height: y.chartHeight, accent: style.accent, rtl });
  const timeLabelsY = y.chart + y.chartHeight + (square ? 31 : 41);
  context.textAlign = 'center';
  for (const hour of [0, 6, 12, 18]) {
    const offset = (hour + 0.65) * width / 24;
    const digits = (value) => formatNumber(value, { minimumIntegerDigits: 2 }, language);
    label(`${digits(hour)}:${digits(0)}`, rtl ? right - offset : left + offset, timeLabelsY, square ? 20 : 26, muted);
  }
  context.textAlign = 'start';
  rule(y.values - (square ? 72 : 108));

  const metrics = [
    [text.activeDays, report.activeDayCount.toLocaleString(language)],
    [text.sessions, report.sessionCount.toLocaleString(language)],
    [text.averageLevel, Number.isFinite(report.avgDb)
      ? `${formatNumber(report.avgDb, { minimumFractionDigits: 1, maximumFractionDigits: 1 }, language)} dB` : '—'],
  ];
  metrics.forEach(([caption, value], index) => {
    const offset = index * width / metrics.length;
    const x = rtl ? right - offset : left + offset;
    label(value, x, y.values, square ? 47 : 64, light, 700, width / metrics.length - 16);
    label(caption, x, y.labels, square ? 25 : 34, muted, 500, width / metrics.length - 16);
  });

  if (includeFun) {
    const funSummary = buildFunSummary(report);
    if (funSummary?.quote) {
      label(`✦ ${funSummary.quote}`, leading, y.fun, square ? 24 : 30, style.accent, 600);
    }
  }
  label(location.hostname, leading, y.footer, square ? 24 : 30, muted);
  canvas.setAttribute('lang', language);
  canvas.setAttribute('aria-label', [text.title, profile.title, time].join(' · '));
  return true;
}

export function openReportPoster(report, bounds, download) {
  const byId = (id) => document.getElementById(id);
  const dialog = byId('poster-dialog');
  if (dialog.open) return;
  const canvas = byId('poster-preview');
  const theme = byId('poster-theme');
  const ratio = byId('poster-ratio');
  const language = byId('poster-language');
  const includeFun = byId('poster-include-fun');
  if (!language.options.length) {
    language.append(...Object.entries(languages).map(([key, name]) => new Option(name, key)));
  }
  language.value = locale;
  language.dispatchEvent(new Event('input'));
  const downloadButton = byId('poster-download');
  const shareButton = byId('poster-share');
  const status = byId('poster-status');
  const controller = new AbortController();
  const { signal } = controller;
  let png;
  let revision = 0;

  function render() {
    const current = ++revision;
    png = undefined;
    localizeStatus(status, '');
    downloadButton.disabled = true;
    shareButton.disabled = true;
    shareButton.hidden = true;
    if (!paintPoster(canvas, report, bounds, theme.value, ratio.value, language.value, includeFun ? includeFun.checked : true)) {
      localizeStatus(status, '当前浏览器无法绘制海报。');
      return;
    }
    // 预先生成图片，原生分享可直接接收这次点击的用户授权。
    canvas.toBlob((data) => {
      if (signal.aborted || current !== revision) return;
      if (!data) {
        localizeStatus(status, '无法生成图片，请重新选择海报样式。');
        return;
      }
      png = new File([data], translate(copy.name, language.value), { type: 'image/png' });
      downloadButton.disabled = false;
      const canShare = navigator.share && navigator.canShare?.({ files: [png] });
      shareButton.hidden = !canShare;
      shareButton.disabled = !canShare;
    }, 'image/png');
  }

  for (const control of [theme, ratio, language, includeFun].filter(Boolean)) {
    control.addEventListener('change', render, { signal });
  }
  downloadButton.addEventListener('click', () => {
    if (png) download(png, png.name);
  }, { signal });
  shareButton.addEventListener('click', async () => {
    if (!png) return;
    const current = revision;
    try {
      await navigator.share({ files: [png] });
    } catch (error) {
      if (error.name !== 'AbortError' && !signal.aborted && current === revision) {
        localizeStatus(status, '系统分享暂不可用，可以下载图片。');
      }
    }
  }, { signal });
  dialog.addEventListener('close', () => controller.abort(), { once: true });
  dialog.showModal();
  render();
}
