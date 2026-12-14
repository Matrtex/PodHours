// 自定义云端 AI 终结点配置存储、6 大主流协议流式客户端、18 个常见预设与离线对话兜底。

import { formatDuration, locale, t } from './locale.js';

const CLOUD_CONFIG_KEY = 'podhours.web.ai.cloudConfig.v1';

export const SUPPORTED_PROTOCOLS = ['openai', 'openai_responses', 'anthropic', 'gemini', 'azure_openai', 'ollama'];

export const CLOUD_AI_PRESETS = [
  {
    id: 'openai',
    name: 'OpenAI (Chat)',
    protocol: 'openai',
    baseUrl: 'https://api.openai.com/v1',
    model: 'gpt-4o-mini',
  },
  {
    id: 'openai_resp',
    name: 'OpenAI (Responses)',
    protocol: 'openai_responses',
    baseUrl: 'https://api.openai.com/v1',
    model: 'gpt-4.1-mini',
  },
  {
    id: 'anthropic',
    name: 'Claude (Anthropic)',
    protocol: 'anthropic',
    baseUrl: 'https://api.anthropic.com/v1',
    model: 'claude-3-7-sonnet-latest',
  },
  {
    id: 'gemini',
    name: 'Google Gemini',
    protocol: 'gemini',
    baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
    model: 'gemini-2.5-flash',
  },
  {
    id: 'deepseek',
    name: 'DeepSeek',
    protocol: 'openai',
    baseUrl: 'https://api.deepseek.com/v1',
    model: 'deepseek-chat',
  },
  {
    id: 'openrouter',
    name: 'OpenRouter',
    protocol: 'openai',
    baseUrl: 'https://openrouter.ai/api/v1',
    model: 'openai/gpt-4o-mini',
  },
  { id: 'xai', name: 'xAI (Grok)', protocol: 'openai', baseUrl: 'https://api.x.ai/v1', model: 'grok-3-mini' },
  {
    id: 'groq',
    name: 'Groq',
    protocol: 'openai',
    baseUrl: 'https://api.groq.com/openai/v1',
    model: 'llama-3.3-70b-versatile',
  },
  {
    id: 'mistral',
    name: 'Mistral',
    protocol: 'openai',
    baseUrl: 'https://api.mistral.ai/v1',
    model: 'mistral-small-latest',
  },
  {
    id: 'azure',
    name: 'Azure OpenAI',
    protocol: 'azure_openai',
    baseUrl:
      'https://YOUR-RESOURCE.openai.azure.com/openai/deployments/gpt-4o-mini/chat/completions?api-version=2024-10-21',
    model: 'gpt-4o-mini',
  },
  {
    id: 'dashscope',
    name: '通义千问',
    protocol: 'openai',
    baseUrl: 'https://dashscope.aliyuncs.com/compatible-mode/v1',
    model: 'qwen-plus',
  },
  {
    id: 'moonshot',
    name: 'Kimi (Moonshot)',
    protocol: 'openai',
    baseUrl: 'https://api.moonshot.cn/v1',
    model: 'moonshot-v1-8k',
  },
  {
    id: 'zhipu',
    name: '智谱 GLM',
    protocol: 'openai',
    baseUrl: 'https://open.bigmodel.cn/api/paas/v4',
    model: 'glm-4-flash',
  },
  {
    id: 'siliconflow',
    name: '硅基流动',
    protocol: 'openai',
    baseUrl: 'https://api.siliconflow.cn/v1',
    model: 'Qwen/Qwen2.5-7B-Instruct',
  },
  {
    id: 'doubao',
    name: '火山方舟 · 豆包',
    protocol: 'openai',
    baseUrl: 'https://ark.cn-beijing.volces.com/api/v3',
    model: 'doubao-1-5-pro-32k-250115',
  },
  {
    id: 'hunyuan',
    name: '腾讯混元',
    protocol: 'openai',
    baseUrl: 'https://api.hunyuan.cloud.tencent.com/v1',
    model: 'hunyuan-turbo',
  },
  {
    id: 'ollama',
    name: 'Ollama (原生)',
    protocol: 'ollama',
    baseUrl: 'http://127.0.0.1:11434',
    model: 'qwen2.5:7b',
  },
  {
    id: 'lmstudio',
    name: 'LM Studio (本机)',
    protocol: 'openai',
    baseUrl: 'http://127.0.0.1:1234/v1',
    model: 'local-model',
  },
];

export function defaultCloudAIConfig() {
  return { enabled: false, protocol: 'openai', baseUrl: '', model: '', apiKey: '' };
}

export function loadCloudAIConfig() {
  try {
    const raw = localStorage.getItem(CLOUD_CONFIG_KEY);
    if (!raw) return defaultCloudAIConfig();
    const parsed = JSON.parse(raw);
    return {
      enabled: Boolean(parsed?.enabled),
      protocol: SUPPORTED_PROTOCOLS.includes(parsed?.protocol) ? parsed.protocol : 'openai',
      baseUrl: String(parsed?.baseUrl || '').trim(),
      model: String(parsed?.model || '').trim(),
      apiKey: String(parsed?.apiKey || '').trim(),
    };
  } catch {
    return defaultCloudAIConfig();
  }
}

export function saveCloudAIConfig(config) {
  const clean = {
    enabled: Boolean(config?.enabled),
    protocol: SUPPORTED_PROTOCOLS.includes(config?.protocol) ? config.protocol : 'openai',
    baseUrl: String(config?.baseUrl || '').trim(),
    model: String(config?.model || '').trim(),
    apiKey: String(config?.apiKey || '').trim(),
  };
  try {
    localStorage.setItem(CLOUD_CONFIG_KEY, JSON.stringify(clean));
  } catch {
    // 忽略无痕模式或存储配额限制
  }
  return clean;
}

export function clearCloudAIConfig() {
  try {
    localStorage.removeItem(CLOUD_CONFIG_KEY);
  } catch {
    // 忽略
  }
  return defaultCloudAIConfig();
}

export function isValidEndpointUrl(raw) {
  try {
    const u = new URL(String(raw || '').trim());
    const host = u.hostname.toLowerCase();
    if (!host) return false;
    if (u.protocol === 'https:') return true;
    if (u.protocol === 'http:') {
      return (
        host === 'localhost' ||
        host === '127.0.0.1' ||
        host === '::1' ||
        host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        host.endsWith('.local')
      );
    }
    return false;
  } catch {
    return false;
  }
}

export function isCloudAIReady(config) {
  return Boolean(config?.enabled && config?.model && isValidEndpointUrl(config?.baseUrl));
}

function buildPayload(config, systemPrompt, messages, maxTokens, stream) {
  const base = String(config.baseUrl || '')
    .trim()
    .replace(/\/+$/, '');
  const model = String(config.model || '').trim();
  const key = String(config.apiKey || '').trim();
  const headers = { 'Content-Type': 'application/json' };
  const normalizedMessages = messages.map((m) => ({ role: m.role, content: m.content }));

  if (config.protocol === 'openai_responses') {
    const url = base.endsWith('/responses') ? base : `${base}/responses`;
    if (key) headers.Authorization = `Bearer ${key}`;
    return {
      url,
      headers,
      body: {
        model,
        instructions: systemPrompt,
        input: normalizedMessages,
        temperature: 0.4,
        max_output_tokens: maxTokens,
      },
      stream: false,
    };
  }

  if (config.protocol === 'anthropic') {
    const url = base.endsWith('/messages') ? base : `${base}/messages`;
    if (key) headers['x-api-key'] = key;
    headers['anthropic-version'] = '2023-06-01';
    headers['anthropic-dangerous-direct-browser-access'] = 'true';
    return {
      url,
      headers,
      body: { model, system: systemPrompt, messages: normalizedMessages, max_tokens: maxTokens, temperature: 0.4 },
      stream: false,
    };
  }

  if (config.protocol === 'gemini') {
    const url = base.includes(':generateContent')
      ? base
      : `${base}/models/${encodeURIComponent(model)}:generateContent`;
    if (key) headers['x-goog-api-key'] = key;
    return {
      url,
      headers,
      body: {
        systemInstruction: { parts: [{ text: systemPrompt }] },
        contents: normalizedMessages.map((m) => ({
          role: m.role === 'user' ? 'user' : 'model',
          parts: [{ text: m.content }],
        })),
        generationConfig: { temperature: 0.4, maxOutputTokens: maxTokens },
      },
      stream: false,
    };
  }

  if (config.protocol === 'azure_openai') {
    const url = base.includes('/chat/completions')
      ? base
      : `${base}/openai/deployments/${encodeURIComponent(model)}/chat/completions?api-version=2024-10-21`;
    if (key) headers['api-key'] = key;
    return {
      url,
      headers,
      body: {
        messages: [{ role: 'system', content: systemPrompt }, ...normalizedMessages],
        temperature: 0.4,
        max_tokens: maxTokens,
        stream: Boolean(stream),
      },
      stream: Boolean(stream),
    };
  }

  if (config.protocol === 'ollama') {
    const url = base.endsWith('/api/chat') ? base : `${base}/api/chat`;
    if (key) headers.Authorization = `Bearer ${key}`;
    return {
      url,
      headers,
      body: {
        model,
        messages: [{ role: 'system', content: systemPrompt }, ...normalizedMessages],
        stream: false,
        options: { temperature: 0.4, num_predict: maxTokens },
      },
      stream: false,
    };
  }

  const url = base.endsWith('/chat/completions') ? base : `${base}/chat/completions`;
  if (key) headers.Authorization = `Bearer ${key}`;
  return {
    url,
    headers,
    body: {
      model,
      messages: [{ role: 'system', content: systemPrompt }, ...normalizedMessages],
      temperature: 0.4,
      max_tokens: maxTokens,
      stream: Boolean(stream),
    },
    stream: Boolean(stream),
  };
}

function parseJsonResponse(protocol, json) {
  if (!json || typeof json !== 'object') return '';
  if (protocol === 'openai_responses') {
    if (typeof json.output_text === 'string' && json.output_text) return json.output_text;
    if (Array.isArray(json.output)) {
      return json.output
        .flatMap((o) => (Array.isArray(o?.content) ? o.content : []))
        .map((c) => c?.text || '')
        .filter(Boolean)
        .join('\n');
    }
    return '';
  }
  if (protocol === 'anthropic') {
    return Array.isArray(json.content)
      ? json.content
          .map((item) => item?.text || '')
          .filter(Boolean)
          .join('\n')
      : '';
  }
  if (protocol === 'gemini') {
    const parts = json.candidates?.[0]?.content?.parts;
    return Array.isArray(parts) ? parts.map((p) => p?.text || '').join('') : '';
  }
  if (protocol === 'ollama') {
    if (typeof json.message?.content === 'string') return json.message.content;
    return typeof json.response === 'string' ? json.response : '';
  }
  const choice = json.choices?.[0];
  const content = choice?.message?.content;
  if (typeof content === 'string') return content;
  if (Array.isArray(content)) return content.map((part) => part?.text || '').join('');
  return typeof choice?.text === 'string' ? choice.text : '';
}

function extractErrorSnippet(rawText) {
  try {
    const parsed = JSON.parse(rawText);
    const msg =
      parsed?.error?.message || (typeof parsed?.error === 'string' ? parsed.error : '') || parsed?.message || '';
    if (msg) return String(msg).slice(0, 180);
  } catch {
    // 非 JSON 错误体直接截断
  }
  return String(rawText || '')
    .trim()
    .slice(0, 140);
}

async function readOpenAISseStream(response, onDelta) {
  if (!response.body) return '';
  const reader = response.body.getReader();
  const decoder = new TextDecoder();
  let buffer = '';
  let fullText = '';

  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    buffer += decoder.decode(value, { stream: true });
    const lines = buffer.split(/\r?\n/);
    buffer = lines.pop() || '';
    for (const rawLine of lines) {
      const line = rawLine.trim();
      if (!line.startsWith('data:')) continue;
      const payload = line.slice(5).trim();
      if (!payload || payload === '[DONE]') continue;
      try {
        const parsed = JSON.parse(payload);
        const delta = parsed?.choices?.[0]?.delta?.content ?? parsed?.choices?.[0]?.message?.content ?? '';
        if (typeof delta === 'string' && delta) {
          fullText += delta;
          if (typeof onDelta === 'function') onDelta(fullText);
        }
      } catch {
        // 忽略半包或心跳注释帧
      }
    }
  }
  return fullText;
}

export async function requestCloudAI({ config, systemPrompt, messages, maxTokens = 800, signal, onDelta }) {
  if (!isValidEndpointUrl(config?.baseUrl)) {
    throw new Error(t('请输入有效的 HTTPS 终结点地址（或本机 http://127.0.0.1 地址）。'));
  }
  if (!String(config?.model || '').trim()) {
    throw new Error(t('请先填写云端 AI 模型名称。'));
  }

  const started = performance.now();
  const useDesktopProxy = typeof window.PodHoursLocalAI?.cloudRequest === 'function';
  const streamableProtocol = config.protocol === 'openai' || config.protocol === 'azure_openai';
  const wantStream = !useDesktopProxy && streamableProtocol && typeof onDelta === 'function';
  const req = buildPayload(config, systemPrompt, messages, maxTokens, wantStream);

  if (useDesktopProxy) {
    const res = await window.PodHoursLocalAI.cloudRequest({
      url: req.url,
      headers: req.headers,
      body: JSON.stringify(req.body),
    });
    const elapsedMs = Math.max(1, Math.round(performance.now() - started));
    if (!res?.ok) {
      throw new Error(res?.error || t('云端 AI 请求失败，请检查终结点与网络。'));
    }
    const text = parseJsonResponse(config.protocol, res.json).trim();
    if (!text) throw new Error(t('云端 AI 返回了空内容，请检查模型名称与接口协议。'));
    if (typeof onDelta === 'function') onDelta(text);
    return { text, elapsedMs, model: config.model };
  }

  let response;
  try {
    response = await fetch(req.url, {
      method: 'POST',
      headers: req.headers,
      body: JSON.stringify(req.body),
      signal,
    });
  } catch (err) {
    if (err?.name === 'AbortError') throw err;
    throw new Error(t('无法连接自定义终结点（请检查地址、网络或目标服务是否允许浏览器 CORS 跨域）。'));
  }

  if (!response.ok) {
    const errText = await response.text().catch(() => '');
    const snippet = extractErrorSnippet(errText);
    throw new Error(snippet ? `HTTP ${response.status}: ${snippet}` : `HTTP ${response.status}`);
  }

  const contentType = response.headers.get('content-type') || '';
  let text = '';
  if (req.stream && contentType.includes('text/event-stream')) {
    text = (await readOpenAISseStream(response, onDelta)).trim();
  } else {
    const raw = await response.text();
    let parsed = null;
    try {
      parsed = JSON.parse(raw);
    } catch {
      throw new Error(t('终结点返回了非 JSON 响应，请检查 URL 是否正确。'));
    }
    text = parseJsonResponse(config.protocol, parsed).trim();
    if (text && typeof onDelta === 'function') onDelta(text);
  }

  if (!text) throw new Error(t('云端 AI 返回了空内容，请检查模型名称与接口协议。'));
  return { text, elapsedMs: Math.max(1, Math.round(performance.now() - started)), model: config.model };
}

export async function testCloudConnection(config) {
  return requestCloudAI({
    config: { ...config, enabled: true },
    systemPrompt: 'Reply with only OK.',
    messages: [{ role: 'user', content: 'ping' }],
    maxTokens: 20,
  });
}

export function buildConversationSystemPrompt(summaryText) {
  if (locale.startsWith('zh')) {
    return [
      '你是 PodHours 对话式聆听分析顾问。以下是用户当前聆听报告的脱敏汇总统计（不包含原始健康逐条明细）：',
      summaryText,
      '请严格依据以上数字回答用户问题，给出清晰、实用、温和的护耳与佩戴建议；若数据中未体现相关信息请坦诚告知，非医疗诊断。',
    ].join('\n\n');
  }
  return [
    'You are PodHours conversational listening analyst. Below are anonymized summary statistics for the current report:',
    summaryText,
    'Answer concisely based strictly on these numbers. Be practical and honest when information is unavailable; non-medical guidance.',
  ].join('\n\n');
}

/** 未配置云端终结点时的纯本机离线规则对话兜底，保证对话区始终可用且零数据上传。 */
export function answerOfflineQuestion(question, meta, scores) {
  const q = String(question || '').toLowerCase();
  const [healthScore, rhythmScore, immersionScore] = scores;
  const totalTxt = formatDuration(meta.totalSeconds);
  const dailyTxt = formatDuration(meta.dailyHours * 3600);
  const avgDb = meta.avgDb.toFixed(1);
  const ge80 = meta.ge80Percent.toFixed(1);
  const nightPct = Math.round(meta.nightShare * 100);

  if (locale.startsWith('zh')) {
    if (/(听力|安全|音量|分贝|护耳|耳鸣|噪音|who|db)/.test(q)) {
      return `当前报告平均声压为 ${avgDb} dB，≥80 dB 占比 ${ge80}%，本机护耳健康指数 ${healthScore}/100。${
        healthScore >= 75
          ? '目前声压负荷温和，继续保持舒适音量即可。'
          : '建议把日常音量下调 3 dB（可使声能量减半、每周安全上限翻倍），并在通勤嘈杂时优先开启主动降噪。'
      }（配置上方「自定义云端 AI」终结点可获完整大模型深度多轮解答）`;
    }
    if (/(夜|睡|晚|作息|节律|时段|习惯)/.test(q)) {
      return `你的深夜（22:00–05:00）聆听占比为 ${nightPct}%，节律稳定度 ${rhythmScore}/100，最长连续打卡 ${meta.streakDays} 天。${
        meta.nightShare >= 0.2
          ? '夜间佩戴比例偏高，建议开启「耳机工具 → 音景」定时淡出，避免戴耳机入睡导致耳道疲劳。'
          : '日间作息相对均衡，建议每连听 60 分钟摘机透气 5 分钟。'
      }`;
    }
    if (/(耳机|设备|主力|轮换|哪个|哪副)/.test(q)) {
      return `统计期内共涉及 ${meta.deviceCount} 副设备，主力耳机为「${meta.topDevice || '常用耳机'}」，总聆听 ${totalTxt}（日均 ${dailyTxt}）。多副耳机（如入耳式与头戴式）轮换佩戴能有效缓解耳道压迫感。`;
    }
    return `基于本机统计：累计聆听 ${totalTxt}（活跃 ${meta.activeDays} 天，日均 ${dailyTxt}），平均音量 ${avgDb} dB，最长单次 ${meta.longestHours.toFixed(1)} 小时，综合评分：护耳 ${healthScore} / 节律 ${rhythmScore} / 沉浸 ${immersionScore}。如需更自由的多轮深度分析，可点击上方「自定义云端 AI」填入你的终结点与模型。`;
  }

  if (/(safe|hearing|volume|loud|db|ear|who|plan)/.test(q)) {
    return `Average level is ${avgDb} dB (${ge80}% at ≥80 dB) with a Hearing Health score of ${healthScore}/100. ${
      healthScore >= 75
        ? 'Your acoustic load looks gentle and ear-friendly.'
        : 'Lowering volume by 3 dB halves sound energy and doubles your weekly safe allowance; try ANC in noisy environments.'
    }`;
  }
  if (/(night|sleep|habit|rhythm|schedule)/.test(q)) {
    return `Late-night listening (22:00–05:00) is ${nightPct}% with a rhythm stability score of ${rhythmScore}/100 and a ${meta.streakDays}-day streak. Taking a 5-minute break every hour keeps ears comfortable.`;
  }
  return `Summary: ${totalTxt} across ${meta.activeDays} active days (${dailyTxt}/day), average ${avgDb} dB, primary device ${meta.topDevice || 'Headphones'}, scores ${healthScore}/${rhythmScore}/${immersionScore}. Configure a custom cloud AI endpoint above for full conversational analysis.`;
}
