// 浏览器端与桌面端本机 AI 聆听洞察编排器（NPU/GPU/CPU 自动择优）。

import { formatDuration, formatNumber, locale, localeEvent, t } from './locale.js';
import { logDiag } from './diagnostics.js';
import { computeNeuralScores, extractFeatureVector, probeAllLocalAI, runBuiltInLLM } from './local-ai-engines.js';
import { isCloudAIReady, requestCloudAI } from './cloud-ai.js';
import { installAIChatPanel } from './ai-chat-ui.js';
import { showGlassToast } from './liquid-ui.js';

export { probeAllLocalAI };

const PREF_KEY = 'podhours.web.ai.preference';

function summarizeHardwareBadge(caps) {
  const hw = caps.host?.hardware;
  if (hw?.hasNpu && hw.npu?.length) return `NPU · ${hw.npu[0]}`;
  if (caps.webnnNpu) return 'WebNN NPU';
  if (caps.builtInLLM) return caps.builtInLLM.label;
  if (hw?.hasGpu && hw.gpu?.length) return `GPU · ${hw.gpu[0]}`;
  if (caps.webgpu) return caps.webgpuName ? `WebGPU · ${caps.webgpuName}` : 'WebGPU GPU';
  if (caps.webnnGpu) return 'WebNN GPU';
  if (hw?.cpu?.model) return `CPU · ${hw.cpu.model}`;
  return `CPU · ${caps.cpuCores} Threads`;
}

function buildPrompts(report, meta, scores) {
  const isZh = locale.startsWith('zh');
  const systemPrompt = isZh
    ? '你是 PodHours 本机隐私护耳顾问。请严格根据提供的汇总指标，用简洁自然的中文输出 3 条个性化聆听洞察（节律习惯、听力安全、护耳建议），不要编造未提供的数据，总字数控制在 160 字以内，非医疗诊断。'
    : 'You are PodHours on-device listening analyst. Based strictly on the summary stats, provide 3 concise personalized insights (habits, hearing safety, practical tips) under 120 words. Never invent data; non-medical advice.';
  const hasDb = Number.isFinite(meta.avgDb);
  const userPrompt = [
    `Total: ${formatDuration(meta.totalSeconds)}, ActiveDays: ${meta.activeDays}, DailyAvg: ${meta.dailyHours.toFixed(1)}h`,
    `Sessions: ${meta.sessionCount}, LongestSession: ${meta.longestHours.toFixed(1)}h, LongestStreak: ${meta.streakDays}d`,
    hasDb
      ? `AvgVolume: ${meta.avgDb.toFixed(1)} dB, >=80dB Share: ${meta.ge80Percent.toFixed(1)}%, LateNightShare: ${(meta.nightShare * 100).toFixed(0)}%`
      : `AvgVolume: Unmeasured, LateNightShare: ${(meta.nightShare * 100).toFixed(0)}%`,
    `PrimaryHeadphone: ${meta.topDevice || 'Unknown'}, DeviceCount: ${meta.deviceCount}`,
    `LocalNeuralScores (0-100): HearingHealth=${scores[0]}, RhythmStability=${scores[1]}, Immersion=${scores[2]}`,
  ].join('\n');
  return { systemPrompt, userPrompt };
}

function composeStructuredInsight(meta, scores) {
  const [healthScore, rhythmScore, immersionScore] = scores;
  const lines = [];
  const totalTxt = formatDuration(meta.totalSeconds);
  const dailyTxt = formatDuration(meta.dailyHours * 3600);
  const hasDb = Number.isFinite(meta.avgDb);
  const avgDbTxt = hasDb ? `${meta.avgDb.toFixed(1)} dB` : '—';
  const ge80Txt = hasDb ? `${meta.ge80Percent.toFixed(1)}%` : '—';
  const nightPct = `${Math.round(meta.nightShare * 100)}%`;

  if (locale.startsWith('zh')) {
    lines.push(
      `1. 聆听节奏与沉浸度（${immersionScore}/100）：统计期内累计聆听 ${totalTxt}（日均 ${dailyTxt}，活跃 ${meta.activeDays} 天），主力设备为「${meta.topDevice || '未命名耳机'}」${meta.streakDays >= 7 ? `，最长连续打卡 ${meta.streakDays} 天，听歌习惯非常稳定。` : '。'}`
    );
    if (!hasDb) {
      lines.push(
        `2. 声级评估：当前记录未包含实测分贝值，因此不参与高音量与 WHO 暴露估算；日常佩戴建议将媒体音量控制在 60% 以下。`
      );
    } else if (healthScore >= 75) {
      lines.push(
        `2. 护耳健康评估（${healthScore}/100 · 优秀）：能量加权均量 ${avgDbTxt}，≥80 dB 占比仅 ${ge80Txt}，整体声压负荷温和，继续保持当前舒适音量即可。`
      );
    } else if (healthScore >= 52) {
      lines.push(
        `2. 护耳健康评估（${healthScore}/100 · 适中）：平均声压 ${avgDbTxt}（≥80 dB 占 ${ge80Txt}），通勤或嘈杂环境下建议开启主动降噪，把音量再往下压 2～3 格。`
      );
    } else {
      lines.push(
        `2. 护耳健康预警（${healthScore}/100 · 偏高）：平均声压达到 ${avgDbTxt}（≥80 dB 占 ${ge80Txt}），建议开启系统的“降低高音量”限幅，并每连听 60 分钟摘机休息 5 分钟。`
      );
    }
    if (meta.nightShare >= 0.22) {
      lines.push(
        `3. 作息与护耳建议（节律分 ${rhythmScore}/100）：深夜（22:00–05:00）占比达 ${nightPct}，夜间环境安静容易不知不觉调高时长，可结合「冬日音景」定时淡出助眠。`
      );
    } else if (meta.longestHours >= 2.5) {
      lines.push(
        `3. 佩戴习惯建议（节律分 ${rhythmScore}/100）：单次最长连续佩戴达 ${meta.longestHours.toFixed(1)} 小时，建议开启「耳机工具 → 休息一分钟」给耳道透气减压。`
      );
    } else {
      lines.push(
        `3. 佩戴习惯建议（节律分 ${rhythmScore}/100）：你的日间作息与单次佩戴时长非常均衡，搭配 ${meta.deviceCount} 款设备轮换佩戴能进一步提升舒适度。`
      );
    }
    return lines.join('\n\n');
  }

  lines.push(
    `1. Listening Rhythm (${immersionScore}/100): You logged ${totalTxt} across ${meta.activeDays} active days (${dailyTxt}/day), led by ${meta.topDevice || 'your primary headphones'}${meta.streakDays >= 7 ? ` with a ${meta.streakDays}-day streak.` : '.'}`
  );
  if (!hasDb) {
    lines.push(
      `2. Hearing Health: No measured decibel data is available in this scope; keeping daily media volume below 60% is a safe baseline.`
    );
  } else if (healthScore >= 75) {
    lines.push(
      `2. Hearing Health (${healthScore}/100 · Safe): Energy-weighted average is ${avgDbTxt} with only ${ge80Txt} at ≥80 dB — a comfortable, ear-friendly acoustic load.`
    );
  } else if (healthScore >= 52) {
    lines.push(
      `2. Hearing Health (${healthScore}/100 · Moderate): Average level is ${avgDbTxt} (${ge80Txt} at ≥80 dB). Using ANC in noisy places lets you nudge volume 2–3 steps lower.`
    );
  } else {
    lines.push(
      `2. Hearing Caution (${healthScore}/100 · Elevated): Average level reached ${avgDbTxt} (${ge80Txt} at ≥80 dB). Consider enabling system loud-sound reduction and taking 5-minute breaks every hour.`
    );
  }
  if (meta.nightShare >= 0.22) {
    lines.push(
      `3. Daily Tip (Stability ${rhythmScore}/100): Late-night listening accounts for ${nightPct}. Try the timed Soundscape fade-out in Tools to avoid overnight ear fatigue.`
    );
  } else if (meta.longestHours >= 2.5) {
    lines.push(
      `3. Daily Tip (Stability ${rhythmScore}/100): Your longest continuous session reached ${meta.longestHours.toFixed(1)}h — periodic short breaks help relieve ear-canal fatigue.`
    );
  } else {
    lines.push(
      `3. Daily Tip (Stability ${rhythmScore}/100): Well-balanced daily rhythm and session durations across ${meta.deviceCount} audio device(s).`
    );
  }
  return lines.join('\n\n');
}

export function installLocalAI() {
  const panel = document.getElementById('local-ai-panel');
  if (!panel) return { setReport() {} };

  const badgeEl = document.getElementById('local-ai-hw-badge');
  const prefSelect = document.getElementById('local-ai-pref');
  const pickModelBtn = document.getElementById('local-ai-pick-model');
  const generateBtn = document.getElementById('local-ai-generate');
  const copyBtn = document.getElementById('local-ai-copy');
  const statusEl = document.getElementById('local-ai-status');
  const scoresEl = document.getElementById('local-ai-scores');
  const outputEl = document.getElementById('local-ai-output');
  const metaEl = document.getElementById('local-ai-engine-meta');

  let currentReport = null;
  let reportVersion = 0;
  let runAbortController = null;
  let capabilities = null;
  let busy = false;
  let lastText = '';

  const chatPanel = installAIChatPanel();
  const savedPref = localStorage.getItem(PREF_KEY) || 'auto';
  if (prefSelect) prefSelect.value = savedPref;

  const isElectronBridge = typeof window.PodHoursLocalAI?.pickModel === 'function';
  if (pickModelBtn) pickModelBtn.hidden = !isElectronBridge;

  async function ensureProbe() {
    if (!capabilities) {
      capabilities = await probeAllLocalAI();
      logDiag('local-ai', 'hardware probe completed', {
        host: capabilities.host?.host || 'web',
        npu: capabilities.host?.hardware?.npu || (capabilities.webnnNpu ? ['WebNN NPU'] : []),
        gpu: capabilities.host?.hardware?.gpu || (capabilities.webgpu ? [capabilities.webgpuName || 'WebGPU'] : []),
        runtimes: (capabilities.host?.runtimes || []).map((r) => r.id),
      });
    }
    if (badgeEl) badgeEl.textContent = summarizeHardwareBadge(capabilities);
    return capabilities;
  }

  function renderScores(scores) {
    if (!scoresEl) return;
    const items = [
      { label: t('护耳健康指数'), value: scores[0] },
      { label: t('节律稳定度'), value: scores[1] },
      { label: t('聆听沉浸度'), value: scores[2] },
    ];
    scoresEl.replaceChildren(
      ...items.map((item) => {
        const box = document.createElement('div');
        box.className = 'ai-score-card';
        const head = document.createElement('div');
        head.className = 'ai-score-head';
        const name = document.createElement('span');
        name.textContent = item.label;
        const num = document.createElement('strong');
        num.textContent = `${formatNumber(item.value)} / 100`;
        head.append(name, num);
        const track = document.createElement('div');
        track.className = 'ai-score-track';
        const fill = document.createElement('div');
        fill.className = 'ai-score-fill';
        fill.style.width = `${item.value}%`;
        track.append(fill);
        box.append(head, track);
        return box;
      })
    );
    scoresEl.hidden = false;
  }

  async function runGeneration() {
    if (!currentReport || busy) return;
    const myVersion = reportVersion;
    const reportSnap = currentReport;
    runAbortController?.abort();
    const controller = new AbortController();
    runAbortController = controller;
    busy = true;
    panel.dataset.aiBusy = 'true';
    if (generateBtn) generateBtn.disabled = true;
    if (statusEl) {
      statusEl.hidden = false;
      statusEl.textContent = t('正在调用本机硬件加速推理…');
    }

    try {
      const caps = await ensureProbe();
      if (myVersion !== reportVersion || controller.signal.aborted) return;
      const pref = prefSelect?.value || 'auto';
      const { vector, meta } = extractFeatureVector(reportSnap);

      // 第一步：优先在可用硬件（NPU / GPU / CPU）上跑轻量神经特征评分
      const neural = await computeNeuralScores(vector, caps, pref);
      if (myVersion !== reportVersion || controller.signal.aborted) return;
      renderScores(neural.scores);

      const { systemPrompt, userPrompt } = buildPrompts(reportSnap, meta, neural.scores);
      chatPanel.setContext({ meta, scores: neural.scores, summaryText: userPrompt });
      let finalText = '';
      let engineDesc = neural.backend;
      let totalMs = neural.elapsedMs;
      let usedCloud = false;

      // 若用户选择了「云端自定义 AI」并已配置有效终结点，优先调用云端自定义终结点进行流式智能分析
      const cloudConfig = chatPanel.getConfig();
      if (pref === 'cloud' && isCloudAIReady(cloudConfig)) {
        if (statusEl) {
          statusEl.hidden = false;
          statusEl.textContent = t('正在连接自定义云端 AI 终结点分析…');
        }
        const cloudRes = await requestCloudAI({
          config: cloudConfig,
          systemPrompt,
          messages: [{ role: 'user', content: userPrompt }],
          maxTokens: 760,
          signal: controller.signal,
          onDelta: (partial) => {
            if (myVersion !== reportVersion || controller.signal.aborted) return;
            if (outputEl) {
              outputEl.textContent = partial;
              outputEl.hidden = false;
            }
          },
        });
        if (myVersion !== reportVersion || controller.signal.aborted) return;
        finalText = cloudRes.text;
        engineDesc = `${cloudConfig.protocol.toUpperCase()} · ${cloudRes.model}`;
        totalMs = cloudRes.elapsedMs;
        usedCloud = true;
      }

      // 第二步：若桌面端检测到本地大模型（Windows NPU Foundry Local / Ollama / LM Studio / GGUF），优先调用
      if (!finalText && typeof window.PodHoursLocalAI?.generate === 'function' && pref !== 'cpu' && pref !== 'cloud') {
        const desktopRes = await window.PodHoursLocalAI.generate({
          systemPrompt,
          userPrompt,
          preferredBackend: pref,
        });
        if (myVersion !== reportVersion || controller.signal.aborted) return;
        if (desktopRes?.ok && desktopRes.text) {
          finalText = desktopRes.text;
          engineDesc = `${desktopRes.engine} · ${desktopRes.accelerator}`;
          totalMs = desktopRes.elapsedMs;
        }
      }

      // 第三步：若纯网页端支持 Chrome/Edge Built-in AI (Prompt API)，自动调用浏览器原生大模型
      if (!finalText && caps.builtInLLM && pref !== 'cpu') {
        try {
          const llmRes = await runBuiltInLLM(caps.builtInLLM, systemPrompt, userPrompt);
          if (myVersion !== reportVersion || controller.signal.aborted) return;
          if (llmRes?.text) {
            finalText = llmRes.text;
            engineDesc = `${llmRes.backend} + ${neural.backend}`;
            totalMs = +(neural.elapsedMs + llmRes.elapsedMs).toFixed(1);
          }
        } catch {
          // 降级到神经特征驱动的本地结构化深度解读
        }
      }

      if (myVersion !== reportVersion || controller.signal.aborted) return;

      // 第四步：全平台保底 — 使用本机硬件神经评分结果驱动深度结构化解读（离线 100% 稳定）
      if (!finalText) {
        finalText = composeStructuredInsight(meta, neural.scores);
        const hostNpu = caps.host?.hardware?.hasNpu ? caps.host.hardware.npu[0] : '';
        if (hostNpu && !engineDesc.includes('NPU')) {
          engineDesc = `${neural.backend} · ${hostNpu}`;
        }
      }

      lastText = finalText;
      if (outputEl) {
        outputEl.textContent = finalText;
        outputEl.hidden = false;
      }
      if (metaEl) {
        metaEl.textContent = usedCloud
          ? t('推理后端：{engine} · 耗时 {ms} ms · 自定义云端终结点（仅发送汇总统计）', {
              engine: engineDesc,
              ms: formatNumber(totalMs),
            })
          : t('推理后端：{engine} · 耗时 {ms} ms · 纯本机离线处理', {
              engine: engineDesc,
              ms: formatNumber(totalMs),
            });
        metaEl.hidden = false;
      }
      if (copyBtn) copyBtn.hidden = false;
      if (statusEl) statusEl.hidden = true;
      logDiag('local-ai', 'insight generated', { engine: engineDesc, ms: totalMs, scores: neural.scores });
    } catch (error) {
      if (myVersion !== reportVersion || error?.name === 'AbortError' || controller.signal.aborted) return;
      if (statusEl) {
        statusEl.hidden = false;
        statusEl.textContent = t('本机推理暂时不可用，请重试。');
      }
      logDiag('local-ai', 'inference failed', { message: String(error?.message || error) });
    } finally {
      if (runAbortController === controller) {
        runAbortController = null;
        busy = false;
        panel.dataset.aiBusy = 'false';
        if (generateBtn) generateBtn.disabled = false;
      }
    }
  }

  prefSelect?.addEventListener('change', () => {
    localStorage.setItem(PREF_KEY, prefSelect.value);
  });

  pickModelBtn?.addEventListener('click', async () => {
    if (!window.PodHoursLocalAI?.pickModel) return;
    const res = await window.PodHoursLocalAI.pickModel();
    capabilities = null;
    await ensureProbe();
    if (res?.selected && statusEl) {
      statusEl.hidden = false;
      statusEl.textContent = t('已绑定本机模型：{model}', { model: res.model });
    }
  });

  generateBtn?.addEventListener('click', () => void runGeneration());

  copyBtn?.addEventListener('click', async () => {
    if (!lastText) return;
    try {
      await navigator.clipboard.writeText(lastText);
      const copiedMsg = t('已复制 AI 解读');
      showGlassToast(copiedMsg);
      if (statusEl) {
        statusEl.hidden = false;
        statusEl.textContent = copiedMsg;
      }
    } catch {
      // 忽略剪贴板权限拒绝
    }
  });

  window.addEventListener(localeEvent, () => {
    if (lastText && currentReport) {
      // 切换语言后清空旧语言输出，提示按新语言重新生成
      lastText = '';
      if (outputEl) outputEl.hidden = true;
      if (metaEl) metaEl.hidden = true;
      if (scoresEl) scoresEl.hidden = true;
      if (copyBtn) copyBtn.hidden = true;
    }
  });

  void ensureProbe();

  return {
    setReport(report) {
      reportVersion += 1;
      runAbortController?.abort();
      runAbortController = null;
      busy = false;
      panel.dataset.aiBusy = 'false';
      if (generateBtn) generateBtn.disabled = false;
      currentReport = report;
      lastText = '';
      if (outputEl) outputEl.hidden = true;
      if (metaEl) metaEl.hidden = true;
      if (scoresEl) scoresEl.hidden = true;
      if (copyBtn) copyBtn.hidden = true;
      if (statusEl) statusEl.hidden = true;
      if (report) {
        const { meta } = extractFeatureVector(report);
        const healthEst = Number.isFinite(meta.avgDb)
          ? Math.max(35, Math.min(100, Math.round(100 - Math.max(0, meta.avgDb - 65) * 1.8 - meta.ge80Percent * 0.45)))
          : 80;
        const quickScores = [
          healthEst,
          Math.max(40, Math.min(100, 58 + Math.min(35, meta.streakDays * 2))),
          Math.max(45, Math.min(100, Math.round(52 + Math.min(48, meta.dailyHours * 18)))),
        ];
        const { userPrompt } = buildPrompts(report, meta, quickScores);
        chatPanel.setContext({ meta, scores: quickScores, summaryText: userPrompt });
        void ensureProbe();
      } else {
        chatPanel.setContext(null);
      }
    },
  };
}
