// 网页与桌面端自定义云端 AI 终结点配置界面与多轮对话式分析交互控制器。

import { formatNumber, localeEvent, t } from './locale.js';
import { logDiag } from './diagnostics.js';
import { showGlassToast } from './liquid-ui.js';
import {
  answerOfflineQuestion,
  buildConversationSystemPrompt,
  clearCloudAIConfig,
  CLOUD_AI_PRESETS,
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
  let history = [];
  let busy = false;
  let abortController = null;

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
      if (enabledInput) enabledInput.checked = true;
      if (baseUrlInput) {
        baseUrlInput.value = '';
        baseUrlInput.focus();
      }
      if (modelInput) modelInput.value = '';
      showConfigStatus(t('已切换为自定义模式：请自选协议并输入任意自定义终结点地址与模型名称。'));
    });

    presetsWrap.replaceChildren(
      customBtn,
      ...CLOUD_AI_PRESETS.map((preset) => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'button button-quiet button-small ai-preset-pill';
        btn.textContent = t(preset.name);
        btn.addEventListener('click', () => {
          config = saveCloudAIConfig({
            ...readFormIntoConfig(),
            enabled: true,
            protocol: preset.protocol,
            baseUrl: preset.baseUrl,
            model: preset.model,
          });
          syncFormFromConfig();
          showConfigStatus(t('已填入 {name} 预设，请补充 API Key 后保存或测试连接。', { name: t(preset.name) }));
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
    chatMessagesEl.hidden = history.length === 0;
    chatMessagesEl.replaceChildren(
      ...history.map((item) => {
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

    history.push({ role: 'user', content: question });
    const assistantMsg = { role: 'assistant', content: '', meta: '', streaming: true };
    history.push(assistantMsg);
    renderMessages();

    busy = true;
    if (aiPanelEl) aiPanelEl.dataset.aiBusy = 'true';
    if (chatSendBtn) chatSendBtn.disabled = true;
    if (chatStopBtn) chatStopBtn.hidden = false;
    abortController = new AbortController();

    const useCloud = (chatModeSelect?.value || 'cloud') === 'cloud' && isCloudAIReady(config);

    try {
      if (useCloud) {
        const systemPrompt = buildConversationSystemPrompt(context.summaryText);
        const turnMessages = history
          .filter((m) => !m.streaming && m.content)
          .slice(-12)
          .map((m) => ({ role: m.role, content: m.content }));
        const reply = await requestCloudAI({
          config,
          systemPrompt,
          messages: turnMessages,
          maxTokens: 900,
          signal: abortController.signal,
          onDelta: (partial) => {
            assistantMsg.content = partial;
            renderMessages();
          },
        });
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
            systemPrompt: buildConversationSystemPrompt(context.summaryText),
            userPrompt: question,
            preferredBackend: 'auto',
          });
          if (desktopRes?.ok && desktopRes.text) {
            localAnswer = desktopRes.text;
            backendLabel = `${desktopRes.engine} · ${desktopRes.accelerator}`;
          }
        }
        if (!localAnswer) {
          localAnswer = answerOfflineQuestion(question, context.meta, context.scores);
        }
        assistantMsg.content = localAnswer;
        assistantMsg.meta = backendLabel;
        assistantMsg.streaming = false;
        renderMessages();
      }
    } catch (error) {
      assistantMsg.streaming = false;
      if (error?.name === 'AbortError') {
        if (!assistantMsg.content) history.pop();
        renderMessages();
        showChatStatus(t('已停止生成'));
      } else {
        if (!assistantMsg.content) history.pop();
        renderMessages();
        showChatStatus(String(error?.message || t('对话请求失败，请检查云端终结点配置。')), true);
      }
    } finally {
      busy = false;
      if (aiPanelEl) aiPanelEl.dataset.aiBusy = 'false';
      abortController = null;
      if (chatSendBtn) chatSendBtn.disabled = false;
      if (chatStopBtn) chatStopBtn.hidden = true;
    }
  }

  protocolSelect?.addEventListener('change', updateProtocolHints);

  toggleBtn?.addEventListener('click', () => {
    if (!configBox) return;
    const nextHidden = !configBox.hidden;
    configBox.hidden = nextHidden;
    toggleBtn.setAttribute('aria-expanded', String(!nextHidden));
  });

  saveBtn?.addEventListener('click', () => {
    config = saveCloudAIConfig(readFormIntoConfig());
    syncFormFromConfig();
    const msg = isCloudAIReady(config)
      ? t('已保存自定义终结点，现在可使用云端智能分析与对话式分析。')
      : t('配置已保存（需勾选启用并填写有效 URL 与模型名后生效）。');
    showConfigStatus(msg);
    showGlassToast(msg);
  });

  testBtn?.addEventListener('click', async () => {
    const candidate = readFormIntoConfig();
    showConfigStatus(t('正在测试自定义终结点连接…'));
    if (testBtn) testBtn.disabled = true;
    try {
      const res = await testCloudConnection(candidate);
      config = saveCloudAIConfig({ ...candidate, enabled: true });
      syncFormFromConfig();
      showConfigStatus(t('连接成功 · {model} · 耗时 {ms} ms', { model: res.model, ms: formatNumber(res.elapsedMs) }));
    } catch (error) {
      showConfigStatus(String(error?.message || t('连接测试失败')), true);
    } finally {
      if (testBtn) testBtn.disabled = false;
    }
  });

  clearBtn?.addEventListener('click', () => {
    config = clearCloudAIConfig();
    syncFormFromConfig();
    showConfigStatus(t('已清除自定义终结点与 API Key。'));
  });

  chatModeSelect?.addEventListener('change', () => {
    chatModeSelect.dataset.userPicked = 'true';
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
    history = [];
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
      context = nextContext;
      history = [];
      renderMessages();
      showChatStatus('');
      if (chatBox) chatBox.hidden = !nextContext;
      refreshEndpointBadge();
    },
  };
}
