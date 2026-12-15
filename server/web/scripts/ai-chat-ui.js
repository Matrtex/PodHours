// 网页与桌面端自定义云端 AI 终结点配置界面与多轮对话式分析交互控制器。

import { formatNumber, localeEvent, t } from './locale.js';
import { logDiag } from './diagnostics.js';
import { showGlassToast } from './liquid-ui.js';
import {
  answerOfflineQuestion,
  buildConversationSystemPrompt,
  clearCloudAIConfig,
  CLOUD_AI_PRESETS,
  extractEndpointHost,
  isCloudAIReady,
  loadCloudAIConfig,
  requestCloudAI,
  saveCloudAIConfig,
  testCloudConnection,
} from './cloud-ai.js';

export function installAIChatPanel() {
  const toggleBtn = document.getElementById('cloud-ai-config-toggle');
  const configBox = document.getElementById('cloud-ai-config-box');
  const presetsWrap = document.getElementById('cloud-ai-presets');
  const enabledInput = document.getElementById('cloud-ai-enabled');
  const protocolSelect = document.getElementById('cloud-ai-protocol');
  const baseUrlInput = document.getElementById('cloud-ai-base-url');
  const modelInput = document.getElementById('cloud-ai-model');
  const apiKeyInput = document.getElementById('cloud-ai-api-key');
  const saveBtn = document.getElementById('cloud-ai-save');
  const testBtn = document.getElementById('cloud-ai-test');
  const clearBtn = document.getElementById('cloud-ai-clear');
  const configStatusEl = document.getElementById('cloud-ai-config-status');
  const endpointBadgeEl = document.getElementById('cloud-ai-endpoint-badge');

  const chatBox = document.getElementById('ai-chat-section');
  const chatMessagesEl = document.getElementById('ai-chat-messages');
  const chatQuickWrap = document.getElementById('ai-chat-quick');
  const chatInput = document.getElementById('ai-chat-input');
  const chatSendBtn = document.getElementById('ai-chat-send');
  const chatStopBtn = document.getElementById('ai-chat-stop');
  const chatClearBtn = document.getElementById('ai-chat-clear');
  const chatModeSelect = document.getElementById('ai-chat-engine');
  const chatStatusEl = document.getElementById('ai-chat-status');

  if (!configBox && !chatBox) {
    return {
      getConfig: loadCloudAIConfig,
      setContext() {},
    };
  }

  let config = loadCloudAIConfig();
  let context = null; // { meta, scores, summaryText }
  // 严格隔离云端与本机对话历史，切换至云端时绝不携带此前本机私密问答
  const histories = { cloud: [], local: [] };
  let contextVersion = 0;
  let configVersion = 0;
  let busy = false;
  let abortController = null;
  let testAbortController = null;

  function activeEngine() {
    return (chatModeSelect?.value || 'cloud') === 'cloud' && isCloudAIReady(config) ? 'cloud' : 'local';
  }

  function activeHistory() {
    return histories[activeEngine()];
  }

  function bumpConfigVersion() {
    configVersion += 1;
    testAbortController?.abort();
    testAbortController = null;
    if (testBtn) testBtn.disabled = false;
  }

  const PROTOCOL_HINTS = {
    openai: { url: 'https://api.openai.com/v1', model: 'gpt-4o-mini' },
    openai_responses: { url: 'https://api.openai.com/v1/responses', model: 'gpt-4.1-mini' },
    anthropic: { url: 'https://api.anthropic.com/v1', model: 'claude-3-7-sonnet-latest' },
    gemini: { url: 'https://generativelanguage.googleapis.com/v1beta', model: 'gemini-2.5-flash' },
    azure_openai: {
      url: 'https://{resource}.openai.azure.com/openai/deployments/{deployment}/chat/completions?api-version=2024-10-21',
      model: 'gpt-4o-mini',
    },
    ollama: { url: 'http://127.0.0.1:11434', model: 'qwen2.5:7b' },
  };

  function updateProtocolHints() {
    const hint = PROTOCOL_HINTS[protocolSelect?.value || 'openai'] || PROTOCOL_HINTS.openai;
    if (baseUrlInput) baseUrlInput.placeholder = hint.url;
    if (modelInput) modelInput.placeholder = hint.model;
  }

  function syncFormFromConfig() {
    if (enabledInput) enabledInput.checked = config.enabled;
    if (protocolSelect) protocolSelect.value = config.protocol;
    if (baseUrlInput) baseUrlInput.value = config.baseUrl;
    if (modelInput) modelInput.value = config.model;
    if (apiKeyInput) apiKeyInput.value = config.apiKey;
    updateProtocolHints();
    refreshEndpointBadge();
  }

  function readFormIntoConfig() {
    return {
      enabled: Boolean(enabledInput?.checked),
      protocol: protocolSelect?.value || 'openai',
      baseUrl: String(baseUrlInput?.value || '').trim(),
      model: String(modelInput?.value || '').trim(),
      apiKey: String(apiKeyInput?.value || '').trim(),
    };
  }

  function refreshEndpointBadge() {
    const ready = isCloudAIReady(config);
    if (endpointBadgeEl) {
      endpointBadgeEl.textContent = ready
        ? t('云端已就绪 · {model}', { model: config.model })
        : t('自定义终结点：未启用');
      endpointBadgeEl.dataset.ready = ready ? 'true' : 'false';
    }
    if (chatModeSelect) {
      const cloudOpt = chatModeSelect.querySelector('option[value="cloud"]');
      if (cloudOpt) {
        cloudOpt.disabled = !ready;
        cloudOpt.textContent = ready
          ? t('云端 AI（{model}）', { model: config.model })
          : t('云端 AI（需先配置终结点）');
      }
      if (!ready && chatModeSelect.value === 'cloud') {
        chatModeSelect.value = 'local';
      } else if (ready && chatModeSelect.dataset.userPicked !== 'true') {
        chatModeSelect.value = 'cloud';
      }
    }
  }

  function showConfigStatus(text, isError = false) {
    if (!configStatusEl) return;
    configStatusEl.hidden = !text;
    configStatusEl.textContent = text;
    configStatusEl.dataset.tone = isError ? 'error' : 'ok';
  }

  function showChatStatus(text, isError = false) {
    if (!chatStatusEl) return;
    chatStatusEl.hidden = !text;
    chatStatusEl.textContent = text;
    chatStatusEl.dataset.tone = isError ? 'error' : 'ok';
  }

  function renderPresets() {
    if (!presetsWrap) return;
    const customBtn = document.createElement('button');
    customBtn.type = 'button';
    customBtn.className = 'button button-quiet button-small ai-preset-pill ai-preset-custom';
    customBtn.textContent = t('完全自定义');
    customBtn.addEventListener('click', () => {
      bumpConfigVersion();
      if (enabledInput) enabledInput.checked = false;
      if (baseUrlInput) {
        baseUrlInput.value = '';
        baseUrlInput.focus();
      }
      if (modelInput) modelInput.value = '';
      if (apiKeyInput) apiKeyInput.value = '';
      showConfigStatus(t('已切换为自定义模式并清空原 API Key：请填写自定义终结点、模型与密钥后保存。'));
    });

    presetsWrap.replaceChildren(
      customBtn,
      ...CLOUD_AI_PRESETS.map((preset) => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'button button-quiet button-small ai-preset-pill';
        btn.textContent = t(preset.name);
        btn.addEventListener('click', () => {
          bumpConfigVersion();
          const currentHost = extractEndpointHost(baseUrlInput?.value || '');
          const nextHost = extractEndpointHost(preset.baseUrl);
          const hostChanged = !currentHost || currentHost !== nextHost;
          if (protocolSelect) protocolSelect.value = preset.protocol;
          if (baseUrlInput) baseUrlInput.value = preset.baseUrl;
          if (modelInput) modelInput.value = preset.model;
          if (hostChanged && apiKeyInput) apiKeyInput.value = '';
          if (enabledInput && hostChanged) enabledInput.checked = false;
          updateProtocolHints();
          showConfigStatus(
            hostChanged
              ? t('已填入 {name} 预设并清空原 API Key，请填入新密钥并保存后生效。', { name: t(preset.name) })
              : t('已填入 {name} 预设，确认参数后点击保存即可生效。', { name: t(preset.name) })
          );
        });
        return btn;
      })
    );
  }

  function renderQuickQuestions() {
    if (!chatQuickWrap) return;
    const questions = [
      t('我的听力负荷安全吗？'),
      t('如何改善夜间听歌习惯？'),
      t('主力耳机佩戴是否过久？'),
      t('给我一份护耳行动建议'),
    ];
    chatQuickWrap.replaceChildren(
      ...questions.map((question) => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'button button-quiet button-small ai-quick-pill';
        btn.textContent = question;
        btn.addEventListener('click', () => void sendQuestion(question));
        return btn;
      })
    );
  }

  const aiPanelEl = document.getElementById('local-ai-panel');

  function createThinkingMatrix() {
    const wrap = document.createElement('div');
    wrap.className = 'ai-thinking-matrix';
    const grid = document.createElement('span');
    grid.className = 'ai-dot-grid';
    grid.setAttribute('aria-hidden', 'true');
    for (let i = 0; i < 15; i += 1) {
      grid.append(document.createElement('i'));
    }
    const label = document.createElement('span');
    label.textContent = t('正在思考…');
    wrap.append(grid, label);
    return wrap;
  }

  function autoResizeChatInput() {
    if (!chatInput) return;
    chatInput.style.blockSize = 'auto';
    chatInput.style.blockSize = `${Math.min(132, Math.max(36, chatInput.scrollHeight))}px`;
  }

  function renderMessages() {
    if (!chatMessagesEl) return;
    const list = activeHistory();
    chatMessagesEl.hidden = list.length === 0;
    chatMessagesEl.replaceChildren(
      ...list.map((item) => {
        const row = document.createElement('div');
        row.className = `ai-chat-bubble ai-chat-bubble-${item.role}`;
        if (item.meta) {
          const meta = document.createElement('div');
          meta.className = 'ai-chat-meta';
          meta.textContent = item.meta;
          row.append(meta);
        }
        if (item.streaming && !item.content) {
          row.append(createThinkingMatrix());
        } else {
          const body = document.createElement('div');
          body.className = 'ai-chat-text';
          body.textContent = item.content;
          row.append(body);
        }
        if (item.role === 'assistant' && item.content && !item.streaming) {
          const copyBtn = document.createElement('button');
          copyBtn.type = 'button';
          copyBtn.className = 'ai-chat-copy';
          copyBtn.textContent = t('复制');
          copyBtn.addEventListener('click', async () => {
            try {
              await navigator.clipboard.writeText(item.content);
              copyBtn.textContent = t('已复制');
              showGlassToast(t('已复制'));
              setTimeout(() => {
                copyBtn.textContent = t('复制');
              }, 1400);
            } catch {
              // 忽略剪贴板权限错误
            }
          });
          row.append(copyBtn);
        }
        return row;
      })
    );
    chatMessagesEl.scrollTop = chatMessagesEl.scrollHeight;
  }

  async function sendQuestion(rawQuestion) {
    const question = String(rawQuestion || '').trim();
    if (!question || busy || !context) return;
    if (chatInput) {
      chatInput.value = '';
      autoResizeChatInput();
    }
    showChatStatus('');

    const myCtxVer = contextVersion;
    const engineKey = activeEngine();
    const useCloud = engineKey === 'cloud';
    const targetHistory = histories[engineKey];
    const ctxSnap = context;
    const cloudConfigSnap = { ...config };

    targetHistory.push({ role: 'user', content: question });
    const assistantMsg = { role: 'assistant', content: '', meta: '', streaming: true };
    targetHistory.push(assistantMsg);
    renderMessages();

    busy = true;
    if (aiPanelEl) aiPanelEl.dataset.aiBusy = 'true';
    if (chatSendBtn) chatSendBtn.disabled = true;
    if (chatStopBtn) chatStopBtn.hidden = false;
    const controller = new AbortController();
    abortController = controller;

    try {
      if (useCloud) {
        const systemPrompt = buildConversationSystemPrompt(ctxSnap.summaryText);
        // 仅携带云端独立历史，本机对话永不发送至第三方云端终结点
        const turnMessages = targetHistory
          .filter((m) => !m.streaming && m.content)
          .slice(-12)
          .map((m) => ({ role: m.role, content: m.content }));
        const reply = await requestCloudAI({
          config: cloudConfigSnap,
          systemPrompt,
          messages: turnMessages,
          maxTokens: 900,
          signal: controller.signal,
          onDelta: (partial) => {
            if (myCtxVer !== contextVersion || controller.signal.aborted) return;
            assistantMsg.content = partial;
            renderMessages();
          },
        });
        if (myCtxVer !== contextVersion || controller.signal.aborted) return;
        assistantMsg.content = reply.text;
        assistantMsg.meta = t('云端 AI · {model} · {ms} ms', {
          model: reply.model,
          ms: formatNumber(reply.elapsedMs),
        });
        assistantMsg.streaming = false;
        renderMessages();
        logDiag('cloud-ai', 'chat reply received', { model: reply.model, ms: reply.elapsedMs });
      } else {
        let localAnswer = '';
        let backendLabel = t('本机离线问答');
        if (typeof window.PodHoursLocalAI?.generate === 'function') {
          const desktopRes = await window.PodHoursLocalAI.generate({
            systemPrompt: buildConversationSystemPrompt(ctxSnap.summaryText),
            userPrompt: question,
            preferredBackend: 'auto',
          });
          if (myCtxVer !== contextVersion || controller.signal.aborted) return;
          if (desktopRes?.ok && desktopRes.text) {
            localAnswer = desktopRes.text;
            backendLabel = `${desktopRes.engine} · ${desktopRes.accelerator}`;
          }
        }
        if (myCtxVer !== contextVersion || controller.signal.aborted) return;
        if (!localAnswer) {
          localAnswer = answerOfflineQuestion(question, ctxSnap.meta, ctxSnap.scores);
        }
        assistantMsg.content = localAnswer;
        assistantMsg.meta = backendLabel;
        assistantMsg.streaming = false;
        renderMessages();
      }
    } catch (error) {
      if (myCtxVer !== contextVersion) return;
      assistantMsg.streaming = false;
      if (error?.name === 'AbortError' || controller.signal.aborted) {
        if (!assistantMsg.content) {
          const idx = targetHistory.indexOf(assistantMsg);
          if (idx >= 0) targetHistory.splice(idx, 1);
        }
        renderMessages();
        showChatStatus(t('已停止生成'));
      } else {
        if (!assistantMsg.content) {
          const idx = targetHistory.indexOf(assistantMsg);
          if (idx >= 0) targetHistory.splice(idx, 1);
        }
        renderMessages();
        showChatStatus(String(error?.message || t('对话请求失败，请检查云端终结点配置。')), true);
      }
    } finally {
      if (abortController === controller) {
        busy = false;
        if (aiPanelEl) aiPanelEl.dataset.aiBusy = 'false';
        abortController = null;
        if (chatSendBtn) chatSendBtn.disabled = false;
        if (chatStopBtn) chatStopBtn.hidden = true;
      }
    }
  }

  for (const field of [enabledInput, protocolSelect, baseUrlInput, modelInput, apiKeyInput]) {
    field?.addEventListener('input', bumpConfigVersion);
    field?.addEventListener('change', bumpConfigVersion);
  }
  protocolSelect?.addEventListener('change', updateProtocolHints);

  toggleBtn?.addEventListener('click', () => {
    if (!configBox) return;
    const nextHidden = !configBox.hidden;
    configBox.hidden = nextHidden;
    toggleBtn.setAttribute('aria-expanded', String(!nextHidden));
  });

  saveBtn?.addEventListener('click', () => {
    bumpConfigVersion();
    config = saveCloudAIConfig(readFormIntoConfig());
    syncFormFromConfig();
    const msg = isCloudAIReady(config)
      ? t('已保存自定义终结点（API Key 仅保存在当前标签页会话），现在可使用云端智能分析与对话式分析。')
      : t('配置已保存（需勾选启用并填写有效 URL 与模型名后生效）。');
    showConfigStatus(msg);
    showGlassToast(msg);
  });

  testBtn?.addEventListener('click', async () => {
    const candidate = readFormIntoConfig();
    bumpConfigVersion();
    const myVer = configVersion;
    const controller = new AbortController();
    testAbortController = controller;
    showConfigStatus(t('正在测试自定义终结点连接…'));
    if (testBtn) testBtn.disabled = true;
    try {
      const res = await testCloudConnection(candidate, { signal: controller.signal });
      // 测试期间若用户已修改、切换或清除配置，丢弃过期的测试结果，绝不覆盖或重新启用云端
      if (myVer !== configVersion || controller.signal.aborted) return;
      showConfigStatus(
        t('连接成功 · {model} · 耗时 {ms} ms（如需启用请勾选并点击「保存」）', {
          model: res.model,
          ms: formatNumber(res.elapsedMs),
        })
      );
    } catch (error) {
      if (myVer !== configVersion || error?.name === 'AbortError' || controller.signal.aborted) return;
      showConfigStatus(String(error?.message || t('连接测试失败')), true);
    } finally {
      if (testAbortController === controller) {
        testAbortController = null;
        if (testBtn) testBtn.disabled = false;
      }
    }
  });

  clearBtn?.addEventListener('click', () => {
    bumpConfigVersion();
    abortController?.abort();
    histories.cloud = [];
    config = clearCloudAIConfig();
    syncFormFromConfig();
    renderMessages();
    showConfigStatus(t('已清除自定义终结点与 API Key。'));
  });

  chatModeSelect?.addEventListener('change', () => {
    chatModeSelect.dataset.userPicked = 'true';
    abortController?.abort();
    renderMessages();
    showChatStatus('');
  });

  chatSendBtn?.addEventListener('click', () => void sendQuestion(chatInput?.value || ''));
  chatInput?.addEventListener('input', autoResizeChatInput);
  chatInput?.addEventListener('keydown', (event) => {
    if (event.key === 'Enter' && !event.shiftKey && !event.isComposing) {
      event.preventDefault();
      void sendQuestion(chatInput.value);
    }
  });

  chatStopBtn?.addEventListener('click', () => {
    abortController?.abort();
  });

  chatClearBtn?.addEventListener('click', () => {
    abortController?.abort();
    histories[activeEngine()] = [];
    renderMessages();
    showChatStatus('');
  });

  window.addEventListener(localeEvent, () => {
    renderPresets();
    renderQuickQuestions();
    refreshEndpointBadge();
  });

  renderPresets();
  renderQuickQuestions();
  syncFormFromConfig();

  return {
    getConfig() {
      return config;
    },
    setContext(nextContext) {
      contextVersion += 1;
      abortController?.abort();
      abortController = null;
      busy = false;
      if (aiPanelEl) aiPanelEl.dataset.aiBusy = 'false';
      if (chatSendBtn) chatSendBtn.disabled = false;
      if (chatStopBtn) chatStopBtn.hidden = true;
      context = nextContext;
      histories.cloud = [];
      histories.local = [];
      renderMessages();
      showChatStatus('');
      if (chatBox) chatBox.hidden = !nextContext;
      refreshEndpointBadge();
    },
  };
}
