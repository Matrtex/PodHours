import { find } from './elements.js';
import { formatNumber, localeEvent, localizeStatus, t } from './locale.js';

// 物理合成冬日音景白噪音混音台与 WHO 安全聆听预算
export function installSoundscapeMixer(sharedStop, { createNoiseBuffer, markLabUsed }) {
  const toggleBtn = find('soundscape-toggle');
  const timerSelect = find('soundscape-timer');
  const countdownNode = find('soundscape-countdown');
  const statusNode = find('soundscape-status');
  const presetBtns = [...document.querySelectorAll('[data-sound-preset]')];
  const tracks = [...document.querySelectorAll('[data-sound-track]')];
  if (!toggleBtn || !tracks.length) return () => {};

  const levels = { wind: 0.35, rain: 0.45, fire: 0.25, train: 0, pink: 0.15 };
  let ctx = null;
  let playing = false;
  let trackNodes = {};
  let timerId = null;
  let remainSeconds = 0;

  function formatTimer(sec) {
    const m = Math.floor(sec / 60);
    const s = sec % 60;
    return `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
  }

  function updateSlidersUI() {
    for (const slider of tracks) {
      const key = slider.dataset.soundTrack;
      const pct = Math.round((levels[key] || 0) * 100);
      slider.value = String(pct);
      slider.setAttribute('aria-valuetext', `${pct}%`);
    }
  }

  function applyTrackGains() {
    if (!ctx) return;
    const now = ctx.currentTime;
    for (const [key, node] of Object.entries(trackNodes)) {
      const target =
        Math.max(0, Math.min(1, levels[key] || 0)) * (key === 'train' ? 0.22 : key === 'wind' ? 0.18 : 0.15);
      node.gain.setTargetAtTime(target, now, 0.08);
    }
  }

  function stopMixer(reason = '') {
    playing = false;
    clearInterval(timerId);
    timerId = null;
    remainSeconds = 0;
    countdownNode.hidden = true;
    toggleBtn.setAttribute('aria-pressed', 'false');
    toggleBtn.textContent = t('播放冬日音景');
    if (ctx) {
      const closing = ctx;
      ctx = null;
      trackNodes = {};
      setTimeout(() => {
        if (closing.state !== 'closed') void closing.close();
      }, 80);
    }
    if (reason) localizeStatus(statusNode, reason);
  }

  async function startMixer() {
    sharedStop('soundscape');
    markLabUsed();
    ctx = new AudioContext();
    const noiseBuf = createNoiseBuffer(ctx, 4);

    const buildChannel = (filterType, freq, q = 0.8) => {
      const src = ctx.createBufferSource();
      src.buffer = noiseBuf;
      src.loop = true;
      const filter = ctx.createBiquadFilter();
      filter.type = filterType;
      filter.frequency.value = freq;
      filter.Q.value = q;
      const gain = ctx.createGain();
      gain.gain.value = 0;
      src.connect(filter);
      filter.connect(gain);
      gain.connect(ctx.destination);
      src.start();
      return { src, filter, gain };
    };

    const wind = buildChannel('bandpass', 360, 1.4);
    const lfo = ctx.createOscillator();
    const lfoGain = ctx.createGain();
    lfo.frequency.value = 0.16;
    lfoGain.gain.value = 180;
    lfo.connect(lfoGain);
    lfoGain.connect(wind.filter.frequency);
    lfo.start();

    const rain = buildChannel('highpass', 1750, 0.5);
    const fire = buildChannel('lowpass', 580, 0.9);
    const train = buildChannel('lowpass', 140, 1.8);
    const pink = buildChannel('lowpass', 2200, 0.4);

    trackNodes = { wind, rain, fire, train, pink };
    await ctx.resume();
    playing = true;
    applyTrackGains();
    toggleBtn.setAttribute('aria-pressed', 'true');
    toggleBtn.textContent = t('停止音景播放');

    const minutes = Number(timerSelect?.value || 0);
    clearInterval(timerId);
    if (minutes > 0) {
      remainSeconds = minutes * 60;
      countdownNode.hidden = false;
      countdownNode.textContent = formatTimer(remainSeconds);
      timerId = setInterval(() => {
        remainSeconds -= 1;
        if (remainSeconds <= 0) {
          stopMixer('专注倒计时结束，音景已柔和淡出。');
          return;
        }
        countdownNode.textContent = formatTimer(remainSeconds);
        if (remainSeconds <= 6 && ctx) {
          const factor = remainSeconds / 6;
          for (const [key, node] of Object.entries(trackNodes)) {
            node.gain.setTargetAtTime((levels[key] || 0) * 0.14 * factor, ctx.currentTime, 0.2);
          }
        }
      }, 1000);
    } else {
      countdownNode.hidden = true;
    }
    localizeStatus(statusNode, '纯本地 Web Audio 实时合成中，不消耗网络流量。');
  }

  toggleBtn.addEventListener('click', () => {
    if (playing) {
      stopMixer('音景已暂停。');
    } else {
      void startMixer().catch(() => stopMixer('无法播放，请检查系统输出和浏览器音频权限。'));
    }
  });

  for (const slider of tracks) {
    slider.addEventListener('input', () => {
      levels[slider.dataset.soundTrack] = Number(slider.value) / 100;
      slider.setAttribute('aria-valuetext', `${slider.value}%`);
      applyTrackGains();
    });
  }

  const presets = {
    winter: { wind: 0.4, rain: 0.1, fire: 0.55, train: 0, pink: 0.12 },
    rainy: { wind: 0.18, rain: 0.68, fire: 0, train: 0, pink: 0.2 },
    train: { wind: 0.1, rain: 0.15, fire: 0, train: 0.65, pink: 0.18 },
  };
  for (const btn of presetBtns) {
    btn.addEventListener('click', () => {
      const p = presets[btn.dataset.soundPreset];
      if (!p) return;
      Object.assign(levels, p);
      updateSlidersUI();
      applyTrackGains();
      if (!playing) {
        void startMixer().catch(() => stopMixer('无法播放，请检查系统输出和浏览器音频权限。'));
      }
    });
  }

  updateSlidersUI();
  window.addEventListener(localeEvent, () => {
    toggleBtn.textContent = t(playing ? '停止音景播放' : '播放冬日音景');
  });

  return () => stopMixer();
}

export function installWhoBudget() {
  const slider = find('who-db-slider');
  const dbLabel = find('who-db-value');
  const dailyAllowance = find('who-daily-allowance');
  const weeklyAllowance = find('who-weekly-allowance');
  const tipNode = find('who-db-tip');
  const barFill = find('who-safety-fill');
  if (!slider || !dbLabel) return;

  function render() {
    const db = Number(slider.value);
    const dbText = `${formatNumber(db)} dB`;
    dbLabel.textContent = dbText;
    slider.setAttribute('aria-valuetext', dbText);
    const weeklyHours = 40 * 2 ** ((80 - db) / 3);
    const dailyHours = Math.min(24, weeklyHours / 7);

    const fmtHours = (h) => {
      if (h >= 24) return t('全天（24 小时内无风险）');
      if (h >= 1) return t('{value} 小时', { value: formatNumber(h, { maximumFractionDigits: 1 }) });
      return t('{value} 分钟', { value: formatNumber(Math.max(1, Math.round(h * 60))) });
    };

    dailyAllowance.textContent = fmtHours(dailyHours);
    weeklyAllowance.textContent =
      weeklyHours >= 168
        ? t('基本无上限')
        : t('{value} 小时/周', { value: formatNumber(weeklyHours, { maximumFractionDigits: 1 }) });

    let tip = '温柔舒缓的护耳响度，长期听也很轻松。';
    let riskPct = 22;
    let levelClass = 'is-safe';
    if (db >= 90) {
      tip = '高强度声压预警！建议立即调小音量并缩短佩戴时长。';
      riskPct = 95;
      levelClass = 'is-danger';
    } else if (db >= 80) {
      tip = '接近或达到 WHO 警戒线（类似喧闹地铁），记得控制累计时长。';
      riskPct = Math.min(86, 54 + (db - 80) * 3.5);
      levelClass = 'is-warn';
    } else if (db >= 74) {
      tip = '日常适中音量，配合降噪耳机可在嘈杂环境把音量进一步降回 70 dB 以下。';
      riskPct = 40;
      levelClass = 'is-safe';
    }
    tipNode.textContent = t(tip);
    barFill.style.width = `${riskPct}%`;
    barFill.className = `who-safety-fill ${levelClass}`;
  }

  slider.addEventListener('input', render);
  window.addEventListener(localeEvent, render);
  render();
}
