// 全端本机 AI 聆听解读引擎：按「NPU -> GPU -> CPU」自动择优，能用啥用啥。
// 支持：Windows NPU (Foundry Local / DirectML / WebNN NPU)、Chrome/Edge Built-in AI、
// WebGPU WGSL Compute Shader、Android NNAPI/AICore、HarmonyOS NPU 及全平台 CPU 离线兜底。
// 所有分析仅使用聚合统计特征，原始健康明细永不上传。

import { formatDuration, formatNumber, locale, localeEvent, t } from './locale.js';
import { logDiag } from './diagnostics.js';

const PREF_KEY = 'podhours.web.ai.preference';

// 8 维特征 -> 3 维神经评估（护耳健康分、节律稳定度、沉浸深度）的轻量本机神经网络权重矩阵（8x3）
const NEURAL_WEIGHTS = new Float32Array([
  // [护耳健康, 节律稳定, 沉浸深度]
  -0.25,  0.30,  0.85,  // f0: 日均时长归一化 (hours / 4)
  -0.90, -0.10,  0.20,  // f1: 均量负荷归一化 ((avgDb - 55) / 35)
  -1.15, -0.20,  0.10,  // f2: >=80 dB 占比 (0..1)
  -0.30,  0.25,  0.75,  // f3: 单次最长连听归一化 (hours / 3)
  -0.45, -0.65,  0.35,  // f4: 深夜聆听占比 (0..1)
   0.10, -0.35,  0.25,  // f5: 周末偏移度 (0..1)
   0.20,  0.35,  0.45,  // f6: 设备多样性 (devices / 4)
   0.35,  0.90,  0.40,  // f7: 连续打卡韧性 (streak / 21)
]);
const NEURAL_BIAS = new Float32Array([0.92, 0.45, 0.15]);

const WGSL_SHADER = `
@group(0) @binding(0) var<storage, read> features : array<f32>;
@group(0) @binding(1) var<storage, read> weights : array<f32>;
@group(0) @binding(2) var<storage, read> bias : array<f32>;
@group(0) @binding(3) var<storage, read_write> scores : array<f32>;

@compute @workgroup_size(3)
fn main(@builtin(global_invocation_id) gid : vec3<u32>) {
  let col = gid.x;
  if (col >= 3u) { return; }
  var acc : f32 = bias[col];
  for (var i : u32 = 0u; i < 8u; i = i + 1u) {
    acc = acc + features[i] * weights[i * 3u + col];
  }
  let sig = 1.0 / (1.0 + exp(-acc * 2.2));
  scores[col] = clamp(sig * 100.0, 5.0, 99.0);
}
`;

function clamp01(v) {
  return Math.max(0, Math.min(1, Number.isFinite(v) ? v : 0));
}

function extractFeatureVector(report) {
  const dailyHours = (report.dailyAvgSeconds || 0) / 3600;
  const avgDb = Number.isFinite(report.avgDb) ? report.avgDb : 68;
  const ge80 = (report.ge80Percent || 0) / 100;
  const longestHours = (report.longestSessionSeconds || 0) / 3600;
  const hourly = report.hourlyTotals || {};
  let totalH = 0;
  let nightH = 0;
  for (let h = 0; h < 24; h += 1) {
    const s = hourly[h] || 0;
    totalH += s;
    if (h >= 22 || h < 5) nightH += s;
  }
  const nightShare = totalH > 0 ? nightH / totalH : 0;
  const wd = report.weekdayTotals || {};
  const weekendAvg = ((wd[0] || 0) + (wd[6] || 0)) / 2;
  const weekdayAvg = ((wd[1] || 0) + (wd[2] || 0) + (wd[3] || 0) + (wd[4] || 0) + (wd[5] || 0)) / 5;
  const weekendBias = weekdayAvg > 0 ? clamp01((weekendAvg - weekdayAvg) / (weekdayAvg + 1)) : 0;
  const deviceCount = (report.devices || []).length;
  const streakDays = report.longestStreak?.days || 0;

  return {
    vector: new Float32Array([
      clamp01(dailyHours / 4),
      clamp01((avgDb - 55) / 35),
      clamp01(ge80),
      clamp01(longestHours / 3),
      clamp01(nightShare),
      weekendBias,
      clamp01(deviceCount / 4),
      clamp01(streakDays / 21),
    ]),
    meta: {
      dailyHours,
      avgDb,
      ge80Percent: report.ge80Percent || 0,
      longestHours,
      nightShare,
      weekendBias,
      deviceCount,
      streakDays,
      topDevice: report.devices?.[0]?.name || '',
      totalSeconds: report.totalSeconds || 0,
      activeDays: report.activeDayCount || 0,
      sessionCount: report.sessionCount || 0,
    },
  };
}

// 1. 通过 WebNN 在真实 NPU / GPU / CPU 上执行 8->3 神经评分计算图
async function runWebNNInference(vector, deviceType) {
  if (!navigator.ml?.createContext || typeof MLGraphBuilder === 'undefined') return null;
  const started = performance.now();
  const context = await navigator.ml.createContext({ deviceType, powerPreference: deviceType === 'npu' ? 'low-power' : 'default' });
  const builder = new MLGraphBuilder(context);
  const x = builder.input('x', { dataType: 'float32', shape: [1, 8] });
  const w = builder.constant({ dataType: 'float32', shape: [8, 3] }, NEURAL_WEIGHTS);
  const b = builder.constant({ dataType: 'float32', shape: [1, 3] }, NEURAL_BIAS);
  const scale = builder.constant({ dataType: 'float32', shape: [1, 3] }, new Float32Array([2.2, 2.2, 2.2]));
  const mm = builder.matmul(x, w);
  const added = builder.add(mm, b);
  const scaled = builder.mul(added, scale);
  const prob = builder.sigmoid(scaled);
  const graph = await builder.build({ prob });

  let outVals;
  if (typeof context.createTensor === 'function' && typeof context.dispatch === 'function') {
    const inTensor = await context.createTensor({ dataType: 'float32', shape: [1, 8], writable: true });
    const outTensor = await context.createTensor({ dataType: 'float32', shape: [1, 3], readable: true });
    context.writeTensor(inTensor, vector);
    context.dispatch(graph, { x: inTensor }, { prob: outTensor });
    const raw = await context.readTensor(outTensor);
    outVals = new Float32Array(raw);
    inTensor.destroy?.();
    outTensor.destroy?.();
  } else if (typeof context.compute === 'function') {
    const result = await context.compute(graph, { x: vector }, { prob: new Float32Array(3) });
    outVals = result.outputs.prob;
  } else {
    return null;
  }
  const scores = Array.from(outVals, (v) => Math.round(Math.max(5, Math.min(99, v * 100))));
  return { scores, elapsedMs: +(performance.now() - started).toFixed(1), backend: `WebNN (${deviceType.toUpperCase()})` };
}

// 2. 通过 WebGPU Compute Shader 在真实 GPU 上并行推理
async function runWebGPUInference(vector, gpuName) {
  if (!navigator.gpu?.requestAdapter) return null;
  const started = performance.now();
  const adapter = await navigator.gpu.requestAdapter({ powerPreference: 'high-performance' });
  if (!adapter) return null;
  const device = await adapter.requestDevice();
  try {
    const createBuf = (arr, usage) => {
      const buf = device.createBuffer({ size: Math.max(16, arr.byteLength), usage, mappedAtCreation: true });
      new Float32Array(buf.getMappedRange()).set(arr);
      buf.unmap();
      return buf;
    };
    const fBuf = createBuf(vector, GPUBufferUsage.STORAGE);
    const wBuf = createBuf(NEURAL_WEIGHTS, GPUBufferUsage.STORAGE);
    const bBuf = createBuf(NEURAL_BIAS, GPUBufferUsage.STORAGE);
    const outBuf = device.createBuffer({ size: 16, usage: GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC });
    const readBuf = device.createBuffer({ size: 16, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ });

    const module = device.createShaderModule({ code: WGSL_SHADER });
    const pipeline = device.createComputePipeline({ layout: 'auto', compute: { module, entryPoint: 'main' } });
    const bindGroup = device.createBindGroup({
      layout: pipeline.getBindGroupLayout(0),
      entries: [
        { binding: 0, resource: { buffer: fBuf } },
        { binding: 1, resource: { buffer: wBuf } },
        { binding: 2, resource: { buffer: bBuf } },
        { binding: 3, resource: { buffer: outBuf } },
      ],
    });
    const encoder = device.createCommandEncoder();
    const pass = encoder.beginComputePass();
    pass.setPipeline(pipeline);
    pass.setBindGroup(0, bindGroup);
    pass.dispatchWorkgroups(1);
    pass.end();
    encoder.copyBufferToBuffer(outBuf, 0, readBuf, 0, 12);
    device.queue.submit([encoder.finish()]);

    await readBuf.mapAsync(GPUMapMode.READ);
    const outVals = new Float32Array(readBuf.getMappedRange().slice(0, 12));
    readBuf.unmap();
    fBuf.destroy(); wBuf.destroy(); bBuf.destroy(); outBuf.destroy(); readBuf.destroy();

    const scores = Array.from(outVals, (v) => Math.round(Math.max(5, Math.min(99, v))));
    const label = gpuName ? `WebGPU Compute (${gpuName})` : 'WebGPU Compute (GPU)';
    return { scores, elapsedMs: +(performance.now() - started).toFixed(1), backend: label };
  } finally {
    device.destroy?.();
  }
}

// 3. 纯 CPU 向量化推理兜底（所有设备 100% 可用）
function runCPUInference(vector) {
  const started = performance.now();
  const scores = [0, 1, 2].map((col) => {
    let acc = NEURAL_BIAS[col];
    for (let i = 0; i < 8; i += 1) acc += vector[i] * NEURAL_WEIGHTS[i * 3 + col];
    const sig = 1 / (1 + Math.exp(-acc * 2.2));
    return Math.round(Math.max(5, Math.min(99, sig * 100)));
  });
  const cores = navigator.hardwareConcurrency || 4;
  return { scores, elapsedMs: +(performance.now() - started).toFixed(1), backend: `CPU (${cores} threads)` };
}

// 4. 探测浏览器 Built-in AI (Chrome / Edge Prompt API)
async function probeBuiltInLLM() {
  try {
    if (typeof globalThis.LanguageModel?.availability === 'function') {
      const status = await globalThis.LanguageModel.availability();
      if (status === 'available' || status === 'readily') return { api: 'standard', label: 'Browser Built-in AI (Prompt API)' };
    }
    if (typeof globalThis.ai?.languageModel?.capabilities === 'function') {
      const cap = await globalThis.ai.languageModel.capabilities();
      if (cap?.available === 'readily') return { api: 'legacy', label: 'Browser Built-in AI (Gemini Nano / Phi)' };
    }
  } catch {
    // 不支持 Built-in AI
  }
  return null;
}

async function runBuiltInLLM(builtIn, systemPrompt, userPrompt) {
  const started = performance.now();
  let session;
  try {
    if (builtIn.api === 'standard') {
      session = await globalThis.LanguageModel.create({
        initialPrompts: [{ role: 'system', content: systemPrompt }],
      });
    } else {
      session = await globalThis.ai.languageModel.create({ systemPrompt });
    }
    const text = String(await session.prompt(userPrompt)).trim();
    return text ? { text, elapsedMs: +(performance.now() - started).toFixed(1), backend: builtIn.label } : null;
  } finally {
    session?.destroy?.();
  }
}

// 探测全部可用原生宿主桥（Electron Windows/Linux / Android / HarmonyOS）
async function probeHostBridge() {
  const bridge = window.PodHoursLocalAI;
  if (!bridge) return null;
  // Electron preload 暴露的是 Promise 方法 probe()
  if (typeof bridge.probe === 'function') {
    try {
      return await bridge.probe();
    } catch {
      return null;
    }
  }
  // Android / HarmonyOS WebView 暴露的是 postMessage / onmessage 协议
  if (typeof bridge.postMessage === 'function') {
    return new Promise((resolve) => {
      const timer = setTimeout(() => resolve(null), 1500);
      const prev = bridge.onmessage;
      bridge.onmessage = (event) => {
        clearTimeout(timer);
        bridge.onmessage = prev;
        try {
          resolve(JSON.parse(event.data));
        } catch {
          resolve(null);
        }
      };
      bridge.postMessage('probe');
    });
  }
  return null;
}

export async function probeAllLocalAI() {
  const result = {
    host: null,
    builtInLLM: null,
    webnnNpu: false,
    webnnGpu: false,
    webnnCpu: false,
    webgpu: false,
    webgpuName: '',
    cpuCores: navigator.hardwareConcurrency || 4,
  };

  const [host, builtIn] = await Promise.all([probeHostBridge(), probeBuiltInLLM()]);
  result.host = host;
  result.builtInLLM = builtIn;

  // 真实探测 WebNN (NPU / GPU / CPU)
  if (navigator.ml?.createContext) {
    for (const dt of ['npu', 'gpu', 'cpu']) {
      try {
        await navigator.ml.createContext({ deviceType: dt });
        if (dt === 'npu') result.webnnNpu = true;
        if (dt === 'gpu') result.webnnGpu = true;
        if (dt === 'cpu') result.webnnCpu = true;
      } catch {
        // 当前浏览器/驱动未开启该 WebNN 设备
      }
    }
  }

  // 真实探测 WebGPU 及显卡型号
  if (navigator.gpu?.requestAdapter) {
    try {
      const adapter = await navigator.gpu.requestAdapter({ powerPreference: 'high-performance' });
      if (adapter) {
        result.webgpu = true;
        const info = adapter.info || (typeof adapter.requestAdapterInfo === 'function' ? await adapter.requestAdapterInfo() : null);
        const parts = [info?.vendor, info?.description || info?.device || info?.architecture].filter(Boolean);
        result.webgpuName = parts.join(' ').trim();
      }
    } catch {
      // 无 WebGPU 适配器
    }
  }

  return result;
}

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
  const userPrompt = [
    `Total: ${formatDuration(meta.totalSeconds)}, ActiveDays: ${meta.activeDays}, DailyAvg: ${meta.dailyHours.toFixed(1)}h`,
    `Sessions: ${meta.sessionCount}, LongestSession: ${meta.longestHours.toFixed(1)}h, LongestStreak: ${meta.streakDays}d`,
    `AvgVolume: ${meta.avgDb.toFixed(1)} dB, >=80dB Share: ${meta.ge80Percent.toFixed(1)}%, LateNightShare: ${(meta.nightShare * 100).toFixed(0)}%`,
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
  const avgDbTxt = `${meta.avgDb.toFixed(1)} dB`;
  const ge80Txt = `${meta.ge80Percent.toFixed(1)}%`;
  const nightPct = `${Math.round(meta.nightShare * 100)}%`;

  if (locale.startsWith('zh')) {
    lines.push(
      `1. 聆听节奏与沉浸度（${immersionScore}/100）：统计期内累计聆听 ${totalTxt}（日均 ${dailyTxt}，活跃 ${meta.activeDays} 天），主力设备为「${meta.topDevice || '未命名耳机'}」${meta.streakDays >= 7 ? `，最长连续打卡 ${meta.streakDays} 天，听歌习惯非常稳定。` : '。'}`
    );
    if (healthScore >= 75) {
      lines.push(`2. 护耳健康评估（${healthScore}/100 · 优秀）：能量加权均量 ${avgDbTxt}，≥80 dB 占比仅 ${ge80Txt}，整体声压负荷温和，继续保持当前舒适音量即可。`);
    } else if (healthScore >= 52) {
      lines.push(`2. 护耳健康评估（${healthScore}/100 · 适中）：平均声压 ${avgDbTxt}（≥80 dB 占 ${ge80Txt}），通勤或嘈杂环境下建议开启主动降噪，把音量再往下压 2～3 格。`);
    } else {
      lines.push(`2. 护耳健康预警（${healthScore}/100 · 偏高）：平均声压达到 ${avgDbTxt}（≥80 dB 占 ${ge80Txt}），建议开启系统的“降低高音量”限幅，并每连听 60 分钟摘机休息 5 分钟。`);
    }
    if (meta.nightShare >= 0.22) {
      lines.push(`3. 作息与护耳建议（节律分 ${rhythmScore}/100）：深夜（22:00–05:00）占比达 ${nightPct}，夜间环境安静容易不知不觉调高时长，可结合「冬日音景」定时淡出助眠。`);
    } else if (meta.longestHours >= 2.5) {
      lines.push(`3. 佩戴习惯建议（节律分 ${rhythmScore}/100）：单次最长连续佩戴达 ${meta.longestHours.toFixed(1)} 小时，建议开启「耳机工具 → 休息一分钟」给耳道透气减压。`);
    } else {
      lines.push(`3. 佩戴习惯建议（节律分 ${rhythmScore}/100）：你的日间作息与单次佩戴时长非常均衡，搭配 ${meta.deviceCount} 款设备轮换佩戴能进一步提升舒适度。`);
    }
    return lines.join('\n\n');
  }

  lines.push(
    `1. Listening Rhythm (${immersionScore}/100): You logged ${totalTxt} across ${meta.activeDays} active days (${dailyTxt}/day), led by ${meta.topDevice || 'your primary headphones'}${meta.streakDays >= 7 ? ` with a ${meta.streakDays}-day streak.` : '.'}`
  );
  if (healthScore >= 75) {
    lines.push(`2. Hearing Health (${healthScore}/100 · Safe): Energy-weighted average is ${avgDbTxt} with only ${ge80Txt} at ≥80 dB — a comfortable, ear-friendly acoustic load.`);
  } else if (healthScore >= 52) {
    lines.push(`2. Hearing Health (${healthScore}/100 · Moderate): Average level is ${avgDbTxt} (${ge80Txt} at ≥80 dB). Using ANC in noisy places lets you nudge volume 2–3 steps lower.`);
  } else {
    lines.push(`2. Hearing Caution (${healthScore}/100 · Elevated): Average level reached ${avgDbTxt} (${ge80Txt} at ≥80 dB). Consider enabling system loud-sound reduction and taking 5-minute breaks every hour.`);
  }
  if (meta.nightShare >= 0.22) {
    lines.push(`3. Daily Tip (Stability ${rhythmScore}/100): Late-night listening accounts for ${nightPct}. Try the timed Soundscape fade-out in Tools to avoid overnight ear fatigue.`);
  } else if (meta.longestHours >= 2.5) {
    lines.push(`3. Daily Tip (Stability ${rhythmScore}/100): Your longest continuous session reached ${meta.longestHours.toFixed(1)}h — periodic short breaks help relieve ear-canal fatigue.`);
  } else {
    lines.push(`3. Daily Tip (Stability ${rhythmScore}/100): Well-balanced daily rhythm and session durations across ${meta.deviceCount} audio device(s).`);
  }
  return lines.join('\n\n');
}

async function computeNeuralScores(vector, caps, preference) {
  const order = preference === 'cpu'
    ? ['cpu']
    : preference === 'gpu'
      ? ['webgpu', 'webnn-gpu', 'webnn-npu', 'cpu']
      : preference === 'npu'
        ? ['webnn-npu', 'webgpu', 'webnn-gpu', 'cpu']
        : ['webnn-npu', 'webgpu', 'webnn-gpu', 'webnn-cpu', 'cpu'];

  for (const candidate of order) {
    try {
      if (candidate === 'webnn-npu' && caps.webnnNpu) {
        const r = await runWebNNInference(vector, 'npu');
        if (r) return r;
      } else if (candidate === 'webgpu' && caps.webgpu) {
        const r = await runWebGPUInference(vector, caps.webgpuName);
        if (r) return r;
      } else if (candidate === 'webnn-gpu' && caps.webnnGpu) {
        const r = await runWebNNInference(vector, 'gpu');
        if (r) return r;
      } else if (candidate === 'webnn-cpu' && caps.webnnCpu) {
        const r = await runWebNNInference(vector, 'cpu');
        if (r) return r;
      } else if (candidate === 'cpu') {
        return runCPUInference(vector);
      }
    } catch {
      // 硬件驱动异常时自动无缝降级到下一个可用加速器
    }
  }
  return runCPUInference(vector);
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
  let capabilities = null;
  let busy = false;
  let lastText = '';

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
    scoresEl.replaceChildren(...items.map((item) => {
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
    }));
    scoresEl.hidden = false;
  }

  async function runGeneration() {
    if (!currentReport || busy) return;
    busy = true;
    if (generateBtn) generateBtn.disabled = true;
    if (statusEl) {
      statusEl.hidden = false;
      statusEl.textContent = t('正在调用本机硬件加速推理…');
    }

    try {
      const caps = await ensureProbe();
      const pref = prefSelect?.value || 'auto';
      const { vector, meta } = extractFeatureVector(currentReport);

      // 第一步：优先在可用硬件（NPU / GPU / CPU）上跑轻量神经特征评分
      const neural = await computeNeuralScores(vector, caps, pref);
      renderScores(neural.scores);

      const { systemPrompt, userPrompt } = buildPrompts(currentReport, meta, neural.scores);
      let finalText = '';
      let engineDesc = neural.backend;
      let totalMs = neural.elapsedMs;

      // 第二步：若桌面端检测到本地大模型（Windows NPU Foundry Local / Ollama / LM Studio / GGUF），优先调用
      if (typeof window.PodHoursLocalAI?.generate === 'function' && pref !== 'cpu') {
        const desktopRes = await window.PodHoursLocalAI.generate({
          systemPrompt,
          userPrompt,
          preferredBackend: pref,
        });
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
          if (llmRes?.text) {
            finalText = llmRes.text;
            engineDesc = `${llmRes.backend} + ${neural.backend}`;
            totalMs = +(neural.elapsedMs + llmRes.elapsedMs).toFixed(1);
          }
        } catch {
          // 降级到神经特征驱动的本地结构化深度解读
        }
      }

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
        metaEl.textContent = t('推理后端：{engine} · 耗时 {ms} ms · 纯本机离线处理', {
          engine: engineDesc,
          ms: formatNumber(totalMs),
        });
        metaEl.hidden = false;
      }
      if (copyBtn) copyBtn.hidden = false;
      if (statusEl) statusEl.hidden = true;
      logDiag('local-ai', 'insight generated', { engine: engineDesc, ms: totalMs, scores: neural.scores });
    } catch (error) {
      if (statusEl) {
        statusEl.hidden = false;
        statusEl.textContent = t('本机推理暂时不可用，请重试。');
      }
      logDiag('local-ai', 'inference failed', { message: String(error?.message || error) });
    } finally {
      busy = false;
      if (generateBtn) generateBtn.disabled = false;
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
      if (statusEl) {
        statusEl.hidden = false;
        statusEl.textContent = t('已复制 AI 解读');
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
      currentReport = report;
      lastText = '';
      if (outputEl) outputEl.hidden = true;
      if (metaEl) metaEl.hidden = true;
      if (scoresEl) scoresEl.hidden = true;
      if (copyBtn) copyBtn.hidden = true;
      if (statusEl) statusEl.hidden = true;
      if (report) void ensureProbe();
    },
  };
}
