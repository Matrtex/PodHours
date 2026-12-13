import { find } from './elements.js';
import { formatNumber, localeEvent, localizeStatus, t } from './locale.js';

function markLabUsed() {
  try {
    localStorage.setItem('podhours.web.labUsed', 'true');
  } catch {
    // 隐私模式忽略本地标记写入
  }
}

function createNoiseBuffer(context, seconds = 4) {
  const length = context.sampleRate * seconds;
  const buffer = context.createBuffer(2, length, context.sampleRate);
  for (let ch = 0; ch < 2; ch += 1) {
    const data = buffer.getChannelData(ch);
    let b0 = 0; let b1 = 0; let b2 = 0; let b3 = 0; let b4 = 0; let b5 = 0; let b6 = 0;
    for (let i = 0; i < length; i += 1) {
      const white = Math.random() * 2 - 1;
      b0 = 0.99886 * b0 + white * 0.0555179;
      b1 = 0.99332 * b1 + white * 0.0750759;
      b2 = 0.96900 * b2 + white * 0.1538520;
      b3 = 0.86650 * b3 + white * 0.3104856;
      b4 = 0.55000 * b4 + white * 0.5329522;
      b5 = -0.7616 * b5 - white * 0.0168980;
      const pink = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362) * 0.09;
      b6 = white * 0.115926;
      data[i] = Math.max(-1, Math.min(1, pink));
    }
  }
  return buffer;
}

// 1. 听力高频极限与听觉年龄测验
function installHearingCheck(sharedStop) {
  const confirmBox = find('confirm-hearing');
  const startSweepBtn = find('hearing-sweep-start');
  const lockBtn = find('hearing-lock');
  const stopBtn = find('hearing-stop');
  const slider = find('hearing-freq');
  const freqReadout = find('hearing-freq-label');
  const resultNode = find('hearing-result');
  const statusNode = find('hearing-status');
  if (!confirmBox || !slider) return () => {};

  let ctx = null;
  let osc = null;
  let gain = null;
  let animId = null;
  let sweeping = false;
  let sweepStartTime = 0;
  const minFreq = 6000;
  const maxFreq = 20000;
  const sweepDuration = 18000;

  function renderFreq(freq) {
    freqReadout.textContent = `${formatNumber(Math.round(freq))} Hz`;
  }

  function evaluateAge(freq) {
    let tier = '';
    if (freq >= 17500) tier = '约 18–24 岁敏捷听觉（高频保留极佳）';
    else if (freq >= 15500) tier = '约 25–34 岁均衡听觉（日常频段充沛）';
    else if (freq >= 13000) tier = '约 35–49 岁沉稳听觉（高频温和衰减）';
    else tier = '约 50+ 岁或受耳机频响上限影响（可换用有线/高解析耳机复测）';
    resultNode.hidden = false;
    resultNode.textContent = t('本次定格极限：{freq} Hz · {tier}', {
      freq: formatNumber(Math.round(freq)),
      tier: t(tier),
    });
  }

  function stopAudio() {
    sweeping = false;
    if (animId) cancelAnimationFrame(animId);
    animId = null;
    if (ctx && gain) {
      try {
        const now = ctx.currentTime;
        gain.gain.cancelScheduledValues(now);
        gain.gain.setTargetAtTime(0.0001, now, 0.025);
      } catch {
        // 忽略关闭期间参数设置
      }
    }
    const oldCtx = ctx;
    ctx = null;
    osc = null;
    gain = null;
    if (oldCtx && oldCtx.state !== 'closed') {
      setTimeout(() => void oldCtx.close(), 70);
    }
    startSweepBtn.disabled = !confirmBox.checked;
    lockBtn.disabled = true;
    stopBtn.disabled = true;
    localizeStatus(statusNode, '');
  }

  async function ensureTone(initialFreq) {
    if (!confirmBox.checked) return false;
    sharedStop('hearing');
    markLabUsed();
    if (!ctx) {
      ctx = new AudioContext();
      osc = ctx.createOscillator();
      gain = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.value = initialFreq;
      gain.gain.value = 0.0001;
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start();
    }
    await ctx.resume();
    const now = ctx.currentTime;
    gain.gain.cancelScheduledValues(now);
    gain.gain.setTargetAtTime(0.024, now, 0.04);
    lockBtn.disabled = false;
    stopBtn.disabled = false;
    return true;
  }

  confirmBox.addEventListener('change', () => {
    if (!confirmBox.checked) stopAudio();
    startSweepBtn.disabled = !confirmBox.checked;
  });

  slider.addEventListener('input', async () => {
    const f = Number(slider.value);
    renderFreq(f);
    if (!confirmBox.checked) return;
    if (sweeping) {
      sweeping = false;
      if (animId) cancelAnimationFrame(animId);
    }
    try {
      const ok = await ensureTone(f);
      if (ok && osc && ctx) {
        osc.frequency.setTargetAtTime(f, ctx.currentTime, 0.015);
        localizeStatus(statusNode, '正在播放参考纯音…');
      }
    } catch {
      stopAudio();
    }
  });

  startSweepBtn.addEventListener('click', async () => {
    if (!confirmBox.checked) return;
    resultNode.hidden = true;
    slider.value = String(minFreq);
    renderFreq(minFreq);
    try {
      const ok = await ensureTone(minFreq);
      if (!ok) return;
      sweeping = true;
      startSweepBtn.disabled = true;
      sweepStartTime = performance.now();
      localizeStatus(statusNode, '高频缓步爬升中，刚听不见时点「定格频率」…');

      const tick = (now) => {
        if (!sweeping || !osc || !ctx) return;
        const progress = Math.min(1, (now - sweepStartTime) / sweepDuration);
        const currentFreq = minFreq * (maxFreq / minFreq) ** progress;
        slider.value = String(Math.round(currentFreq));
        renderFreq(currentFreq);
        osc.frequency.setValueAtTime(currentFreq, ctx.currentTime);
        if (progress >= 1) {
          stopAudio();
          evaluateAge(maxFreq);
          return;
        }
        animId = requestAnimationFrame(tick);
      };
      animId = requestAnimationFrame(tick);
    } catch {
      stopAudio();
      localizeStatus(statusNode, '无法播放，请检查系统输出和浏览器音频权限。');
    }
  });

  lockBtn.addEventListener('click', () => {
    const locked = Number(slider.value);
    navigator.vibrate?.(16);
    stopAudio();
    evaluateAge(locked);
  });

  stopBtn.addEventListener('click', () => {
    stopAudio();
    localizeStatus(statusNode, '播放已停止。');
  });

  renderFreq(Number(slider.value));
  window.addEventListener(localeEvent, () => {
    renderFreq(Number(slider.value));
    if (!resultNode.hidden) evaluateAge(Number(slider.value));
  });

  return stopAudio;
}

// 2. 360° 空间声场盲测雷达小游戏
function installSpatialBlindTest(sharedStop) {
  const startBtn = find('spatial-start');
  const replayBtn = find('spatial-replay');
  const radar = find('spatial-radar');
  const statusNode = find('spatial-status');
  const scoreNode = find('spatial-score');
  if (!startBtn || !radar) return () => {};

  const directions = [
    { id: 'n', label: '正前', angle: 0 },
    { id: 'ne', label: '右前', angle: 45 },
    { id: 'e', label: '正右', angle: 90 },
    { id: 'se', label: '右后', angle: 135 },
    { id: 's', label: '正后', angle: 180 },
    { id: 'sw', label: '左后', angle: 225 },
    { id: 'w', label: '正左', angle: 270 },
    { id: 'nw', label: '左前', angle: 315 },
  ];

  let ctx = null;
  let round = 0;
  let hits = 0;
  let targetDir = null;
  let awaitingAnswer = false;
  const totalRounds = 5;

  const nodeButtons = directions.map((dir) => {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = `spatial-node dir-${dir.id}`;
    btn.dataset.dir = dir.id;
    btn.textContent = t(dir.label);
    btn.disabled = true;
    btn.addEventListener('click', () => handleGuess(dir, btn));
    radar.append(btn);
    return { dir, btn };
  });

  function stopAudio() {
    if (ctx && ctx.state !== 'closed') {
      void ctx.close();
    }
    ctx = null;
  }

  async function playCue(angleDeg) {
    sharedStop('spatial');
    stopAudio();
    markLabUsed();
    ctx = new AudioContext();
    await ctx.resume();
    const rad = (angleDeg * Math.PI) / 180;
    const x = Math.sin(rad) * 2.2;
    const z = -Math.cos(rad) * 2.2;
    const panner = new PannerNode(ctx, {
      panningModel: 'HRTF',
      distanceModel: 'inverse',
      positionX: x,
      positionY: 0,
      positionZ: z,
    });
    const master = ctx.createGain();
    master.gain.value = 0.08;
    panner.connect(master);
    master.connect(ctx.destination);

    // 发送两声柔和铃音提示定位，正后方微调略暗滤波器以拉近真实头外感知差异
    const filter = ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.value = Math.cos(rad) < -0.2 ? 1950 : 6200;
    filter.connect(panner);

    const now = ctx.currentTime;
    for (const [offset, freq] of [[0.03, 587.33], [0.24, 880]]) {
      const osc = ctx.createOscillator();
      const env = ctx.createGain();
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(freq, now + offset);
      env.gain.setValueAtTime(0.0001, now + offset);
      env.gain.linearRampToValueAtTime(0.85, now + offset + 0.015);
      env.gain.exponentialRampToValueAtTime(0.0001, now + offset + 0.34);
      osc.connect(env);
      env.connect(filter);
      osc.start(now + offset);
      osc.stop(now + offset + 0.36);
    }
  }

  function clearFeedbackClasses() {
    for (const { btn } of nodeButtons) {
      btn.classList.remove('is-correct', 'is-wrong', 'is-answer');
    }
  }

  function nextRound() {
    clearFeedbackClasses();
    round += 1;
    if (round > totalRounds) {
      awaitingAnswer = false;
      for (const { btn } of nodeButtons) btn.disabled = true;
      replayBtn.disabled = true;
      const pct = Math.round((hits / totalRounds) * 100);
      scoreNode.hidden = false;
      scoreNode.textContent = t('5 轮定位完成：命中 {hits}/{total}（准确率 {pct}%）', {
        hits,
        total: totalRounds,
        pct,
      });
      localizeStatus(statusNode, hits >= 4 ? '空间声场定位表现优异！' : '提示：若总是左右不分，请检查是否开启了单声道音频或戴反耳塞。');
      startBtn.textContent = t('再来一局');
      return;
    }

    targetDir = directions[Math.floor(Math.random() * directions.length)];
    awaitingAnswer = true;
    for (const { btn } of nodeButtons) btn.disabled = false;
    replayBtn.disabled = false;
    localizeStatus(statusNode, '第 {round}/{total} 轮：请聆听铃声并点击圆盘方位', {
      round,
      total: totalRounds,
    });
    void playCue(targetDir.angle).catch(() => {
      localizeStatus(statusNode, '无法播放，请检查系统输出和浏览器音频权限。');
    });
  }

  function handleGuess(dir, btn) {
    if (!awaitingAnswer || !targetDir) return;
    awaitingAnswer = false;
    for (const item of nodeButtons) item.btn.disabled = true;
    const isHit = dir.id === targetDir.id;
    if (isHit) {
      hits += 1;
      btn.classList.add('is-correct');
      navigator.vibrate?.(14);
      localizeStatus(statusNode, '精准命中：{dir}！', { dir: t(targetDir.label) });
    } else {
      btn.classList.add('is-wrong');
      const answerBtn = nodeButtons.find((item) => item.dir.id === targetDir.id)?.btn;
      answerBtn?.classList.add('is-answer');
      navigator.vibrate?.([12, 40, 12]);
      localizeStatus(statusNode, '实际方向是：{dir}', { dir: t(targetDir.label) });
    }
    setTimeout(() => {
      if (find('spatial-check') && !find('spatial-check').hidden) nextRound();
    }, 950);
  }

  startBtn.addEventListener('click', () => {
    round = 0;
    hits = 0;
    scoreNode.hidden = true;
    startBtn.textContent = t('重新开始');
    nextRound();
  });

  replayBtn.addEventListener('click', () => {
    if (!awaitingAnswer || !targetDir) return;
    void playCue(targetDir.angle).catch(() => {
      localizeStatus(statusNode, '无法播放，请检查系统输出和浏览器音频权限。');
    });
  });

  window.addEventListener(localeEvent, () => {
    for (const { dir, btn } of nodeButtons) btn.textContent = t(dir.label);
    if (round === 0) startBtn.textContent = t('开始盲测');
  });

  return () => {
    awaitingAnswer = false;
    stopAudio();
  };
}

// 3. 物理合成冬日音景白噪音混音台 + 专注定时
function installSoundscapeMixer(sharedStop) {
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
      const target = Math.max(0, Math.min(1, levels[key] || 0)) * (key === 'train' ? 0.22 : key === 'wind' ? 0.18 : 0.15);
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
        // 最后 6 秒自动渐弱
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

// 4. WHO 每日安全聆听预算计算器
function installWhoBudget() {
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
    // WHO/ITU 基准：80 dB 每周安全上限约 40 小时（即每天约 5.71 小时），每升高 3 dB 时长减半
    const weeklyHours = 40 * (2 ** ((80 - db) / 3));
    const dailyHours = Math.min(24, weeklyHours / 7);

    const fmtHours = (h) => {
      if (h >= 24) return t('全天（24 小时内无风险）');
      if (h >= 1) return t('{value} 小时', { value: formatNumber(h, { maximumFractionDigits: 1 }) });
      return t('{value} 分钟', { value: formatNumber(Math.max(1, Math.round(h * 60))) });
    };

    dailyAllowance.textContent = fmtHours(dailyHours);
    weeklyAllowance.textContent = weeklyHours >= 168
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

export function installListeningLab(stopLegacyChecks) {
  const stoppers = {};
  const stopExcept = (activeKey) => {
    stopLegacyChecks?.();
    for (const [key, fn] of Object.entries(stoppers)) {
      if (key !== activeKey) fn();
    }
  };

  stoppers.hearing = installHearingCheck(stopExcept);
  stoppers.spatial = installSpatialBlindTest(stopExcept);
  stoppers.soundscape = installSoundscapeMixer(stopExcept);
  installWhoBudget();

  return {
    stopAll() {
      for (const fn of Object.values(stoppers)) fn();
    },
    stopNonAmbient() {
      stoppers.hearing?.();
      stoppers.spatial?.();
    },
  };
}
