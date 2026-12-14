'use strict';

// 桌面端（Windows / Linux / macOS）本机 AI 硬件探测与离线推理调度：
// 优先检测 Windows NPU（Intel AI Boost / AMD Ryzen AI / Qualcomm Hexagon）与 DirectML GPU，
// 按「Foundry Local (Windows NPU) -> Ollama -> LM Studio / OpenAI 兼容本地端点 -> 本机 llama-cli (GGUF)」自动择优，
// 全程仅访问 127.0.0.1 回环地址或本机文件，原始健康记录绝不上传。

const { execFile } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

let cachedHardware = null;

function runExec(cmd, args, timeoutMs = 2800) {
  return new Promise((resolve) => {
    execFile(cmd, args, { timeout: timeoutMs, windowsHide: true, maxBuffer: 512 * 1024 }, (err, stdout) => {
      if (err) return resolve('');
      resolve(String(stdout || '').trim());
    });
  });
}

async function detectWindowsAccelerators() {
  const filter =
    "PNPClass='ComputeAccelerator' OR Name LIKE '%NPU%' OR Name LIKE '%AI Boost%' OR Name LIKE '%Ryzen AI%' OR Name LIKE '%Hexagon%' OR Name LIKE '%Neural%'";
  const psScript = [
    `$npu = @(Get-CimInstance -ClassName Win32_PnPEntity -Filter "${filter}" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name -Unique);`,
    '$gpu = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name -Unique | Where-Object { $_ -and $_ -notmatch "Remote Display|OrayIdd|Parsec|Todesk|Basic Display|Virtual Display" });',
    '@{ npu = $npu; gpu = $gpu } | ConvertTo-Json -Compress',
  ].join(' ');
  const out = await runExec('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', psScript], 6000);
  if (!out) return { npu: [], gpu: [] };
  try {
    const parsed = JSON.parse(out);
    const toList = (v) => (Array.isArray(v) ? v : v ? [v] : []).map((s) => String(s).trim()).filter(Boolean);
    return { npu: toList(parsed.npu), gpu: toList(parsed.gpu) };
  } catch {
    return { npu: [], gpu: [] };
  }
}

async function detectLinuxAccelerators() {
  const npu = [];
  const gpu = [];
  // 检测 Intel/AMD/ARM Linux NPU 加速设备节点 (/dev/accel/*)
  try {
    if (fs.existsSync('/dev/accel')) {
      const nodes = fs.readdirSync('/dev/accel');
      if (nodes.length) npu.push(`Linux NPU Accelerator (${nodes.join(', ')})`);
    }
  } catch {
    // 忽略无权限目录
  }
  const lspci = await runExec('lspci', [], 1800);
  for (const line of lspci.split('\n')) {
    if (/VGA compatible controller|3D controller|Display controller/i.test(line)) {
      const name = line.split(':').slice(2).join(':').trim();
      if (name) gpu.push(name);
    } else if (/Neural|NPU|AI\s+Accelerator/i.test(line)) {
      const name = line.split(':').slice(2).join(':').trim();
      if (name) npu.push(name);
    }
  }
  return { npu, gpu };
}

async function probeHardware() {
  if (cachedHardware) return cachedHardware;
  const cpus = os.cpus() || [];
  const cpuModel = cpus[0]?.model?.trim() || `${process.arch} CPU`;
  let acc = { npu: [], gpu: [] };
  if (process.platform === 'win32') {
    acc = await detectWindowsAccelerators();
  } else if (process.platform === 'linux') {
    acc = await detectLinuxAccelerators();
  }
  cachedHardware = {
    platform: process.platform,
    arch: process.arch,
    cpu: { model: cpuModel, cores: cpus.length || 1 },
    npu: acc.npu,
    gpu: acc.gpu,
    hasNpu: acc.npu.length > 0,
    hasGpu: acc.gpu.length > 0,
  };
  return cachedHardware;
}

async function fetchLocalJson(url, options = {}, timeoutMs = 1800) {
  const res = await fetch(url, { ...options, signal: AbortSignal.timeout(timeoutMs) });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res.json();
}

// 探测本地回环 AI 运行时（优先 Microsoft Foundry Local，支持 Windows NPU）
async function probeLocalRuntimes() {
  const found = [];

  // 1. Microsoft Foundry Local（Windows NPU 官方推荐本地运行时，默认端口 5272 / 5273）
  for (const port of [5272, 5273]) {
    try {
      const data = await fetchLocalJson(`http://127.0.0.1:${port}/v1/models`, {}, 800);
      const models = (data.data || []).map((m) => m.id).filter(Boolean);
      if (models.length) {
        found.push({
          id: 'foundry-local',
          label: 'Microsoft Foundry Local (Windows NPU / DirectML)',
          endpoint: `http://127.0.0.1:${port}/v1/chat/completions`,
          protocol: 'openai',
          model: models[0],
          accelerator: 'NPU / GPU',
        });
        break;
      }
    } catch {
      // 未启动则继续探测下一个本地运行时
    }
  }

  // 2. Ollama 本地服务 (127.0.0.1:11434)
  try {
    const data = await fetchLocalJson('http://127.0.0.1:11434/api/tags', {}, 800);
    const models = (data.models || []).map((m) => m.name).filter(Boolean);
    if (models.length) {
      const preferred = models.find((m) => /qwen|phi|llama|gemma/i.test(m)) || models[0];
      found.push({
        id: 'ollama',
        label: `Ollama (${preferred})`,
        endpoint: 'http://127.0.0.1:11434/api/generate',
        protocol: 'ollama',
        model: preferred,
        accelerator: 'GPU / NPU / CPU',
      });
    }
  } catch {
    // Ollama 未运行
  }

  // 3. 检测本地 OpenAI 兼容推理服务（LM Studio / Jan / llama-server：127.0.0.1:1234 / 8080）
  for (const port of [1234, 8080]) {
    try {
      const data = await fetchLocalJson(`http://127.0.0.1:${port}/v1/models`, {}, 700);
      const models = (data.data || []).map((m) => m.id).filter(Boolean);
      if (models.length) {
        found.push({
          id: `openai-local-${port}`,
          label: `Local LLM :${port} (${models[0]})`,
          endpoint: `http://127.0.0.1:${port}/v1/chat/completions`,
          protocol: 'openai',
          model: models[0],
          accelerator: 'GPU / CPU',
        });
        break;
      }
    } catch {
      // 跳过
    }
  }

  return found;
}

async function probeDesktopAI(savedModelPath = '') {
  const [hardware, runtimes] = await Promise.all([probeHardware(), probeLocalRuntimes()]);
  const modelValid = Boolean(savedModelPath && fs.existsSync(savedModelPath));
  return {
    host: process.platform === 'win32' ? 'Windows Desktop' : process.platform === 'linux' ? 'Linux Desktop' : 'Desktop',
    hardware,
    runtimes,
    selectedModel: modelValid ? path.basename(savedModelPath) : '',
    recommendedTier: hardware.hasNpu ? 'npu' : hardware.hasGpu ? 'gpu' : 'cpu',
  };
}

async function generateWithRuntime(runtime, systemPrompt, userPrompt) {
  if (runtime.protocol === 'ollama') {
    const data = await fetchLocalJson(
      runtime.endpoint,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          model: runtime.model,
          system: systemPrompt,
          prompt: userPrompt,
          stream: false,
          options: { temperature: 0.4, num_predict: 360 },
        }),
      },
      35_000
    );
    return String(data.response || '').trim();
  }
  const data = await fetchLocalJson(
    runtime.endpoint,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: runtime.model,
        messages: [
          { role: 'system', content: systemPrompt },
          { role: 'user', content: userPrompt },
        ],
        temperature: 0.4,
        max_tokens: 360,
        stream: false,
      }),
    },
    35_000
  );
  return String(data.choices?.[0]?.message?.content || '').trim();
}

async function generateWithLocalLlamaCli(modelPath, systemPrompt, userPrompt) {
  if (!modelPath || !fs.existsSync(modelPath) || !/\.gguf$/i.test(modelPath)) return '';
  const cliNames =
    process.platform === 'win32' ? ['llama-cli.exe', 'llama-completion.exe'] : ['llama-cli', 'llama-completion'];
  const fullPrompt = `${systemPrompt}\n\n${userPrompt}\n`;
  for (const bin of cliNames) {
    const out = await runExec(
      bin,
      ['-m', modelPath, '-p', fullPrompt, '-n', '320', '--temp', '0.4', '--no-display-prompt'],
      35_000
    );
    if (out) return out.trim();
  }
  return '';
}

async function generateDesktopInsight({ systemPrompt, userPrompt, preferredBackend = 'auto', modelPath = '' }) {
  const startedAt = Date.now();
  const [hardware, runtimes] = await Promise.all([probeHardware(), probeLocalRuntimes()]);

  // 优先 Foundry Local（Windows NPU），再 Ollama / LM Studio
  let ordered = [...runtimes];
  if (preferredBackend === 'npu') {
    ordered.sort((a, b) => Number(b.id === 'foundry-local') - Number(a.id === 'foundry-local'));
  }

  for (const runtime of ordered) {
    try {
      const text = await generateWithRuntime(runtime, systemPrompt, userPrompt);
      if (text) {
        const hwTag =
          runtime.id === 'foundry-local' && hardware.hasNpu
            ? `Windows NPU (${hardware.npu[0]})`
            : hardware.hasGpu
              ? `GPU (${hardware.gpu[0]})`
              : `CPU (${hardware.cpu.model})`;
        return {
          ok: true,
          text,
          engine: runtime.label,
          accelerator: hwTag,
          elapsedMs: Date.now() - startedAt,
        };
      }
    } catch {
      // 自动降级到下一个本地运行时
    }
  }

  if (modelPath) {
    const cliText = await generateWithLocalLlamaCli(modelPath, systemPrompt, userPrompt);
    if (cliText) {
      return {
        ok: true,
        text: cliText,
        engine: `llama.cpp (${path.basename(modelPath)})`,
        accelerator: hardware.hasGpu ? `GPU / CPU (${hardware.gpu[0]})` : `CPU (${hardware.cpu.model})`,
        elapsedMs: Date.now() - startedAt,
      };
    }
  }

  return {
    ok: false,
    reason: 'no_desktop_runtime',
    hardware,
    elapsedMs: Date.now() - startedAt,
  };
}

module.exports = {
  probeDesktopAI,
  generateDesktopInsight,
};
