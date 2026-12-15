// 全球匿名聆听排行榜客户端：周期切换、名次渲染与主动加入/退出管理。

import { find, element } from './elements.js';
import { inAndroidApp } from './audio-devices.js';
import { logDiag } from './diagnostics.js';
import { formatDuration as duration, formatNumber, localeEvent, localizeStatus, t } from './locale.js';
import { currentViewId, viewEvent } from './navigation.js';

const scopes = { week: '周榜', month: '月榜', year: '年榜' };
const credentialKey = 'podhours.rank.credential';
const nicknameKey = 'podhours.rank.nickname';
const autoSyncKey = 'podhours.rank.autoSync';
const lastSyncSigKey = 'podhours.rank.lastAutoSyncSig';
let worker;
let previewRequest;
let activeScope = 'month';
let boardRequest;
let boardData;
let insightsCache;
let insightsRequest;
let rankingRequest = 0;
let autoSyncSeq = 0;
let activeAutoReqId = '';
let autoSyncController;
let autoPutController;
let inFlightAutoPromise = null;
let ranking;
let rankingBusy = false;

const rawApiOrigin = (document.querySelector('meta[name="podhours-api-origin"]')?.getAttribute('content') || '')
  .trim()
  .replace(/\/+$/, '');
const rawFallbackOrigin = (document.querySelector('meta[name="podhours-api-fallback"]')?.getAttribute('content') || '')
  .trim()
  .replace(/\/+$/, '');
const primaryApiOrigin = rawApiOrigin && rawApiOrigin !== location.origin ? rawApiOrigin : '';
const fallbackApiOrigin = rawFallbackOrigin && rawFallbackOrigin !== location.origin ? rawFallbackOrigin : '';
let lockedApiOrigin = primaryApiOrigin || null;

function buildFetchOptions(options, targetOrigin) {
  const fetchOptions = { cache: 'no-store', ...options };
  if (targetOrigin) {
    fetchOptions.mode = 'cors';
    fetchOptions.credentials = 'omit';
  }
  return fetchOptions;
}

async function api(path, options) {
  const activeOrigin = lockedApiOrigin ?? primaryApiOrigin;
  let response = await fetch(activeOrigin ? `${activeOrigin}${path}` : path, buildFetchOptions(options, activeOrigin));
  if ((response.status === 404 || response.status === 405) && fallbackApiOrigin && activeOrigin !== fallbackApiOrigin) {
    response = await fetch(`${fallbackApiOrigin}${path}`, buildFetchOptions(options, fallbackApiOrigin));
    if (response.ok) lockedApiOrigin = fallbackApiOrigin;
  }
  if (!response.ok) {
    const errPayload = await response.json().catch(() => null);
    const errMsg =
      typeof errPayload?.error === 'string' ? errPayload.error : errPayload?.error?.message || 'request_failed';
    throw new Error(errMsg);
  }
  return response.json();
}

function renderInsights(data) {
  const container = find('leaderboard-insights');
  if (!container) return;
  const periods = data?.periods;
  if (!periods) {
    container.hidden = true;
    return;
  }
  const cards = ['week', 'month', 'year']
    .map((key) => {
      const item = periods[key];
      if (!item) return null;
      const card = element('div', undefined, 'insight-scope-card');
      card.append(element('h3', `${t(scopes[key])} · ${item.period}`));
      const countLine = element('p');
      countLine.append(
        document.createTextNode(`${t('参与人数')} `),
        element('strong', formatNumber(item.participants || 0))
      );
      card.append(countLine);
      if (Number.isFinite(item.averageMinutes) && Number.isFinite(item.medianMinutes)) {
        const avgLine = element('p');
        avgLine.append(
          document.createTextNode(`${t('平均时长')} `),
          element('strong', duration(item.averageMinutes * 60)),
          document.createTextNode(` · ${t('中位数')} `),
          element('strong', duration(item.medianMinutes * 60))
        );
        card.append(avgLine);
      }
      return card;
    })
    .filter(Boolean);
  container.replaceChildren(...cards);
  container.hidden = cards.length === 0;
}

async function loadInsights() {
  if (insightsRequest) return;
  const request = new AbortController();
  insightsRequest = request;
  try {
    const data = await api('/api/v2/insights', { signal: request.signal });
    if (insightsRequest !== request) return;
    insightsCache = data;
    renderInsights(insightsCache);
  } catch {
    if (!request.signal.aborted) find('leaderboard-insights').hidden = true;
  } finally {
    if (insightsRequest === request) insightsRequest = undefined;
  }
}

function refreshBoard() {
  if (!isBoardVisible()) return;
  insightsRequest?.abort();
  insightsRequest = undefined;
  insightsCache = undefined;
  loadBoard(activeScope);
}

async function loadBoard(scope) {
  const controller = new AbortController();
  boardRequest?.abort();
  boardRequest = controller;
  activeScope = scope;
  boardData = undefined;
  renderBoard();
  if (!insightsCache) void loadInsights();
  try {
    const data = await api(`/api/v2/board/${scope}`, { signal: controller.signal });
    if (boardRequest === controller) boardData = data;
  } catch {
    if (boardRequest === controller) boardData = null;
  } finally {
    if (boardRequest === controller) renderBoard();
  }
}

// 语言切换只重绘已有结果，区分加载中、加载失败和本期无记录。
function renderBoard() {
  const scope = activeScope;
  const status = find('leaderboard-status');
  const empty = find('leaderboard-empty');
  const rows = find('leaderboard-rows');
  for (const button of document.querySelectorAll('[data-period]')) {
    button.setAttribute('aria-pressed', String(button.dataset.period === scope));
  }
  if (!boardData) {
    rows.replaceChildren();
    find('leaderboard-period').textContent = `${t(scopes[scope])} · UTC`;
    empty.hidden = false;
    if (boardData === undefined) {
      status.textContent = t('正在加载榜单…');
      return;
    }
    const retry = element('button', t('重试'), 'text-button');
    retry.type = 'button';
    retry.addEventListener('click', () => loadBoard(scope));
    if (primaryApiOrigin) {
      const portal = element('a', t('前往主站榜单'), 'text-button');
      portal.href = `${primaryApiOrigin}/leaderboard`;
      portal.target = '_blank';
      portal.rel = 'noopener noreferrer';
      status.replaceChildren(
        document.createTextNode(`${t('静态站点未直连榜单后端，请前往主站查看或参与榜单。')} `),
        portal,
        document.createTextNode(' · '),
        retry
      );
      return;
    }
    const msg =
      !primaryApiOrigin && fallbackApiOrigin
        ? t('榜单后端服务暂未就绪（请确认 API 域名反代已指向 PodHours 服务）。')
        : t('暂时无法加载榜单。');
    status.replaceChildren(document.createTextNode(`${msg} `), retry);
    return;
  }
  const { period, entries } = boardData;
  find('leaderboard-period').textContent = `${period} · ${t(scopes[scope])} · UTC`;
  status.textContent = entries.length ? '' : t('本期暂无参榜记录。');
  empty.hidden = entries.length > 0;
  rows.replaceChildren(
    ...entries.map((entry) => {
      const row = element('tr');
      const rankCell = element('td');
      if (entry.rank <= 3) {
        rankCell.append(element('span', formatNumber(entry.rank), `rank-badge rank-${entry.rank}`));
      } else {
        rankCell.textContent = formatNumber(entry.rank);
      }
      const nickname = element('td', entry.nickname);
      nickname.dir = 'auto';
      row.append(rankCell, nickname, element('td', duration(entry.minutes * 60)));
      return row;
    })
  );
}

async function refreshRankingPreview() {
  const current = worker;
  if (!current || !canPreview()) return;
  previewRequest?.abort();
  previewRequest = new AbortController();
  const id = ++rankingRequest;
  ranking = undefined;
  find('ranking-submit').disabled = true;
  find('ranking-preview').textContent = t('正在计算当前 UTC 周期…');
  try {
    const { now, periods } = await api('/api/v2/periods', { signal: previewRequest.signal });
    if (worker === current && id === rankingRequest) {
      current.postMessage({ type: 'ranking', requestId: id, now, periods });
    }
  } catch {
    if (worker !== current || id !== rankingRequest) return;
    rankingPreviewError('无法获取当前榜单周期。');
  }
}

function rankingPreviewError(message) {
  const retry = element('button', t('重新计算'), 'text-button');
  retry.type = 'button';
  retry.addEventListener('click', refreshRankingPreview);
  const detail = element('span');
  localizeStatus(detail, message);
  localizeStatus(retry, '重新计算');
  find('ranking-preview').replaceChildren(detail, document.createTextNode(' '), retry);
}

function showRankingPreview(results) {
  ranking = results;
  const stats = Object.entries(scopes).map(([key, name]) =>
    element('span', `${t(name)} · ${duration(results[key].minutes * 60)}`)
  );
  const eligible = Object.values(results).some(({ minutes }) => minutes > 0);
  find('ranking-preview').replaceChildren(...stats);
  if (!eligible) find('ranking-preview').append(element('p', t('当前周期需累计至少 1 分钟才可参榜。')));
  find('ranking-submit').disabled = rankingBusy || !eligible;
}

function getCredential() {
  try {
    return localStorage.getItem(credentialKey);
  } catch {
    return null;
  }
}

function getSavedNickname() {
  try {
    return (localStorage.getItem(nicknameKey) || '').trim();
  } catch {
    return '';
  }
}

let hydratingNickname = false;
async function hydrateNicknameFromEntry() {
  const credential = getCredential();
  if (!credential || getSavedNickname() || hydratingNickname) return '';
  hydratingNickname = true;
  try {
    const data = await api(`/api/v2/entry/${activeScope}`, {
      headers: { Authorization: `Bearer ${credential}` },
    });
    const name = (data?.entry?.nickname || '').trim();
    if (name) {
      try {
        localStorage.setItem(nicknameKey, name);
      } catch {}
      syncEnrollmentControls();
    }
    return name;
  } catch {
    return '';
  } finally {
    hydratingNickname = false;
  }
}

function isAutoSyncEnabled() {
  try {
    return localStorage.getItem(autoSyncKey) === '1';
  } catch {
    return false;
  }
}

function setAutoSyncEnabled(enabled) {
  try {
    if (enabled) localStorage.setItem(autoSyncKey, '1');
    else localStorage.setItem(autoSyncKey, '0');
  } catch {}
}

function buildSyncSignature(nickname, results) {
  if (!nickname || !results) return '';
  return [
    nickname,
    ...Object.keys(scopes).map((k) => `${k}:${results[k]?.period || ''}:${results[k]?.minutes || 0}`),
  ].join('|');
}

function syncEnrollmentControls() {
  const enrolled = Boolean(getCredential());
  const delBtn = find('ranking-delete');
  const autoWrap = find('ranking-auto-wrap');
  const autoCheck = find('ranking-auto-sync');
  if (delBtn) delBtn.hidden = !enrolled;
  if (autoWrap) autoWrap.hidden = !enrolled;
  if (autoCheck) autoCheck.checked = enrolled && isAutoSyncEnabled();
  const nickInput = find('ranking-nickname');
  if (enrolled && nickInput && !nickInput.value.trim()) {
    const saved = getSavedNickname();
    if (saved) nickInput.value = saved;
  }
}

function generateCredential() {
  return Array.from(crypto.getRandomValues(new Uint8Array(32)), (byte) => byte.toString(16).padStart(2, '0')).join('');
}

function assertStorageWritable() {
  const probeKey = `${credentialKey}.probe`;
  localStorage.setItem(probeKey, '1');
  localStorage.removeItem(probeKey);
}

async function joinBoard(event) {
  event.preventDefault();
  if (!canPreview() || rankingBusy || !ranking || !find('ranking-consent').checked) return;
  const feedback = find('ranking-feedback');
  const nickname = find('ranking-nickname').value.trim();
  rankingBusy = true;
  find('ranking-submit').disabled = true;
  find('ranking-delete').disabled = true;
  localizeStatus(feedback, '正在提交…');
  try {
    const existingCredential = getCredential();
    if (!existingCredential) {
      try {
        assertStorageWritable();
      } catch {
        localizeStatus(feedback, '浏览器无法保存参榜凭据。请允许本地存储后重试。');
        return;
      }
    }
    const credential = existingCredential || generateCredential();
    await api('/api/v2/entry', {
      method: 'PUT',
      headers: { Authorization: `Bearer ${credential}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ nickname, results: ranking }),
    });
    // 仅在服务端确认参榜成功后落盘凭据与昵称，避免失败后误显已参榜或触发自动提交
    try {
      if (!existingCredential) localStorage.setItem(credentialKey, credential);
      localStorage.setItem(nicknameKey, nickname);
      localStorage.setItem(lastSyncSigKey, buildSyncSignature(nickname, ranking));
    } catch {}
    syncEnrollmentControls();
    localizeStatus(feedback, '已更新公开榜单。');
    find('ranking-consent').checked = false;
    refreshBoard();
  } catch (error) {
    const messages = {
      invalid_nickname: '昵称须为 1 至 24 个字符，并且不能包含控制字符。',
      invalid_minutes: '当前周期的聆听时长无效。请重新计算后提交。',
      period_changed: '榜单周期已更新，请确认新汇总后提交。',
    };
    localizeStatus(feedback, messages[error.message] || '提交失败，请稍后重试。');
    if (error.message === 'period_changed' || error.message === 'invalid_minutes') {
      find('ranking-consent').checked = false;
      refreshRankingPreview();
    }
  } finally {
    rankingBusy = false;
    find('ranking-submit').disabled = !ranking || !Object.values(ranking).some(({ minutes }) => minutes > 0);
    find('ranking-delete').disabled = false;
  }
}

async function leaveBoard() {
  const credential = getCredential();
  if (!canPreview() || !credential || rankingBusy || !confirm(t('退出排行榜并删除此浏览器提交的公开条目？'))) return;
  autoSyncSeq += 1;
  activeAutoReqId = '';
  autoSyncController?.abort();
  autoPutController?.abort();
  rankingBusy = true;
  find('ranking-delete').disabled = true;
  find('ranking-submit').disabled = true;
  const feedback = find('ranking-feedback');
  try {
    // 等待在途自动同步 PUT 中止或结束后再执行 DELETE，避免旧请求重新写回已删除条目
    if (inFlightAutoPromise) await inFlightAutoPromise.catch(() => {});
    await api('/api/v2/entry', { method: 'DELETE', headers: { Authorization: `Bearer ${credential}` } });
  } catch {
    localizeStatus(feedback, '暂时无法退出排行榜，请稍后重试。');
    return;
  } finally {
    rankingBusy = false;
    find('ranking-delete').disabled = false;
    find('ranking-submit').disabled = !ranking || !Object.values(ranking).some(({ minutes }) => minutes > 0);
  }
  localizeStatus(feedback, '已删除周、月、年榜公开条目。');
  try {
    localStorage.removeItem(credentialKey);
    localStorage.removeItem(nicknameKey);
    localStorage.removeItem(autoSyncKey);
    localStorage.removeItem(lastSyncSigKey);
  } catch {}
  syncEnrollmentControls();
  find('ranking-consent').checked = false;
  refreshBoard();
}

function isBoardVisible() {
  return (
    !inAndroidApp &&
    currentViewId() === 'leaderboard' &&
    !document.documentElement.classList.contains('workspace-blocking')
  );
}

function canPreview() {
  return isBoardVisible() && !document.documentElement.classList.contains('workspace-restricted');
}

// 榜单只在当前页面可见时读取，离开后废弃旧周期和参与确认。
function resetPreview() {
  previewRequest?.abort();
  rankingRequest += 1;
  ranking = undefined;
  find('ranking-consent').checked = false;
  find('ranking-preview').replaceChildren();
  find('ranking-submit').disabled = true;
}

async function submitAutoRanking(results, reqId) {
  if (
    reqId !== activeAutoReqId ||
    !isAutoSyncEnabled() ||
    document.documentElement.classList.contains('workspace-restricted')
  )
    return;
  autoPutController?.abort();
  const putController = new AbortController();
  autoPutController = putController;
  const task = (async () => {
    const credential = getCredential();
    const nickname = getSavedNickname() || (await hydrateNicknameFromEntry());
    if (
      reqId !== activeAutoReqId ||
      putController.signal.aborted ||
      !isAutoSyncEnabled() ||
      !credential ||
      !nickname ||
      !results ||
      !Object.values(results).some(({ minutes }) => minutes > 0)
    )
      return;
    const sig = buildSyncSignature(nickname, results);
    try {
      if (localStorage.getItem(lastSyncSigKey) === sig) return;
    } catch {}
    try {
      await api('/api/v2/entry', {
        method: 'PUT',
        headers: { Authorization: `Bearer ${credential}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ nickname, results }),
        signal: putController.signal,
      });
      if (reqId !== activeAutoReqId || putController.signal.aborted || !getCredential()) return;
      try {
        localStorage.setItem(lastSyncSigKey, sig);
      } catch {}
      logDiag('INFO', 'LeaderboardAutoSync', '已自动同步最新公开榜单');
      const feedback = find('ranking-feedback');
      if (feedback && isBoardVisible()) localizeStatus(feedback, '已自动更新公开榜单。');
      refreshBoard();
    } catch (error) {
      if (putController.signal.aborted || error?.name === 'AbortError') return;
      logDiag('WARN', 'LeaderboardAutoSync', `自动更新公开榜单失败：${error?.message || 'network'}`);
    }
  })();
  inFlightAutoPromise = task;
  try {
    await task;
  } finally {
    if (autoPutController === putController) autoPutController = undefined;
    if (inFlightAutoPromise === task) inFlightAutoPromise = null;
  }
}

async function scheduleAutoSync(source) {
  if (inAndroidApp || !source || !getCredential() || !isAutoSyncEnabled()) return;
  if (!(getSavedNickname() || (await hydrateNicknameFromEntry()))) return;
  if (document.documentElement.classList.contains('workspace-restricted')) return;
  autoSyncController?.abort();
  autoSyncController = new AbortController();
  const reqId = `auto-${++autoSyncSeq}`;
  activeAutoReqId = reqId;
  try {
    const { now, periods } = await api('/api/v2/periods', { signal: autoSyncController.signal });
    if (worker === source && reqId === activeAutoReqId && isAutoSyncEnabled()) {
      source.postMessage({ type: 'ranking', requestId: reqId, now, periods });
    }
  } catch {
    // 网络暂时不可用或用户切换数据源时静默忽略，不影响导入报告体验。
  }
}

export function setRankingSource(source) {
  if (inAndroidApp) return;
  worker = source;
  autoSyncSeq += 1;
  activeAutoReqId = '';
  autoSyncController?.abort();
  autoPutController?.abort();
  resetPreview();
  find('ranking-form').hidden = !source;
  find('ranking-import-link').hidden = Boolean(source);
  syncEnrollmentControls();
  if (!source) return;
  source.addEventListener('message', ({ data }) => {
    if (worker !== source) return;
    if (typeof data.requestId === 'string' && data.requestId === activeAutoReqId) {
      if (data.type === 'ranking') void submitAutoRanking(data.results, data.requestId);
      return;
    }
    if (data.requestId !== rankingRequest || !canPreview()) return;
    if (data.type === 'ranking') showRankingPreview(data.results);
    if (data.type === 'error' && data.operation === 'ranking') rankingPreviewError(data.message);
  });
  void refreshRankingPreview();
  void scheduleAutoSync(source);
}

function syncBoard() {
  resetPreview();
  syncEnrollmentControls();
  if (isBoardVisible()) {
    refreshBoard();
    void refreshRankingPreview();
    if (getCredential() && !getSavedNickname()) void hydrateNicknameFromEntry();
  } else {
    boardRequest?.abort();
    boardRequest = undefined;
    insightsRequest?.abort();
    insightsRequest = undefined;
  }
}

export function installLeaderboard() {
  if (inAndroidApp) return;
  for (const button of document.querySelectorAll('[data-period]')) {
    button.addEventListener('click', () => loadBoard(button.dataset.period));
  }
  find('ranking-form').addEventListener('submit', joinBoard);
  find('ranking-delete').addEventListener('click', leaveBoard);
  find('ranking-auto-sync')?.addEventListener('change', (event) => {
    const enabled = Boolean(event.target.checked);
    setAutoSyncEnabled(enabled);
    const feedback = find('ranking-feedback');
    if (enabled) {
      localizeStatus(feedback, '已开启自动更新：后续每次导入健康数据将自动更新榜单。');
      if (worker) void scheduleAutoSync(worker);
    } else {
      autoSyncSeq += 1;
      activeAutoReqId = '';
      autoSyncController?.abort();
      autoPutController?.abort();
      localizeStatus(feedback, '已关闭自动更新：后续仅在手动点击发布时更新榜单。');
    }
  });
  syncEnrollmentControls();
  window.addEventListener(viewEvent, syncBoard);
  window.addEventListener('podhours:workspace-locked', syncBoard);
  window.addEventListener('podhours:workspace-unlocked', syncBoard);
  window.addEventListener(localeEvent, () => {
    if (!isBoardVisible()) return;
    if (ranking) showRankingPreview(ranking);
    if (insightsCache) renderInsights(insightsCache);
    renderBoard();
  });
  syncBoard();
}
