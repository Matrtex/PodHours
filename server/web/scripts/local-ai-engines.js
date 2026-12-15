// 本机 AI 算力探测与推理内核（NPU -> GPU -> CPU 自动择优与宿主桥通信）

const NEURAL_WEIGHTS = new Float32Array([
  -0.25, 0.3, 0.85, -0.9, -0.1, 0.2, -1.15, -0.2, 0.1, -0.3, 0.25, 0.75, -0.45, -0.65, 0.35, 0.1, -0.35, 0.25, 0.2,
  0.35, 0.45, 0.35, 0.9, 0.4,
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

export function extractFeatureVector(report) {
  const dailyHours = (report.dailyAvgSeconds || 0) / 3600;
  const hasMeasuredDb = Number.isFinite(report.avgDb) && (report.measuredSeconds ?? 1) > 0;
  const avgDbForModel = hasMeasuredDb ? report.avgDb : 68;
  const ge80 = hasMeasuredDb ? (report.ge80Percent || 0) / 100 : 0;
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
  // 严格按当前筛选范围与所选设备提取有效设备，避免选中耳机或日期筛选后 AI 仍读到全量旧排名
  const scopedDevices = (report.devices || [])
    .filter((d) => (!report.selectedDeviceId || d.id === report.selectedDeviceId) && d.totalSeconds > 0)
    .sort((a, b) => b.totalSeconds - a.totalSeconds);
  const deviceCount = scopedDevices.length;
  const streakDays = report.longestStreak?.days || 0;

  return {
    vector: new Float32Array([
      clamp01(dailyHours / 4),
      clamp01((avgDbForModel - 55) / 35),
      clamp01(ge80),
      clamp01(longestHours / 3),
      clamp01(nightShare),
      weekendBias,
      clamp01(deviceCount / 4),
      clamp01(streakDays / 21),
    ]),
    meta: {
      dailyHours,
      avgDb: hasMeasuredDb ? report.avgDb : null,
      ge80Percent: hasMeasuredDb ? report.ge80Percent || 0 : 0,
      longestHours,
      nightShare,
      weekendBias,
      deviceCount,
      streakDays,
      topDevice: scopedDevices[0]?.name || '',
      totalSeconds: report.totalSeconds || 0,
      activeDays: report.activeDayCount || 0,
      sessionCount: report.sessionCount || 0,
    },
  };
}

async function runWebNNInference(vector, deviceType) {
  if (!navigator.ml?.createContext || typeof MLGraphBuilder === 'undefined') return null;
  const started = performance.now();
  const context = await navigator.ml.createContext({
    deviceType,
    powerPreference: deviceType === 'npu' ? 'low-power' : 'default',
  });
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
  return {
    scores,
    elapsedMs: +(performance.now() - started).toFixed(1),
    backend: `WebNN (${deviceType.toUpperCase()})`,
  };
}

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
    fBuf.destroy();
    wBuf.destroy();
    bBuf.destroy();
    outBuf.destroy();
    readBuf.destroy();

    const scores = Array.from(outVals, (v) => Math.round(Math.max(5, Math.min(99, v))));
    const label = gpuName ? `WebGPU Compute (${gpuName})` : 'WebGPU Compute (GPU)';
    return { scores, elapsedMs: +(performance.now() - started).toFixed(1), backend: label };
  } finally {
    device.destroy?.();
  }
}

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

async function probeBuiltInLLM() {
  try {
    if (typeof globalThis.LanguageModel?.availability === 'function') {
      const status = await globalThis.LanguageModel.availability();
      if (status === 'available' || status === 'readily')
        return { api: 'standard', label: 'Browser Built-in AI (Prompt API)' };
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

export async function runBuiltInLLM(builtIn, systemPrompt, userPrompt) {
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

async function probeHostBridge() {
  const bridge = window.PodHoursLocalAI;
  if (!bridge) return null;
  if (typeof bridge.probe === 'function') {
    try {
      return await bridge.probe();
    } catch {
      return null;
    }
  }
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

  if (navigator.gpu?.requestAdapter) {
    try {
      const adapter = await navigator.gpu.requestAdapter({ powerPreference: 'high-performance' });
      if (adapter) {
        result.webgpu = true;
        const info =
          adapter.info ||
          (typeof adapter.requestAdapterInfo === 'function' ? await adapter.requestAdapterInfo() : null);
        const parts = [info?.vendor, info?.description || info?.device || info?.architecture].filter(Boolean);
        result.webgpuName = parts.join(' ').trim();
      }
    } catch {
      // 无 WebGPU 适配器
    }
  }

  return result;
}

export async function computeNeuralScores(vector, caps, preference) {
  const order =
    preference === 'cpu'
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
