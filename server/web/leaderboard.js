import { find, element } from './elements.js';
import { inAndroidApp } from './audio-devices.js';
import { formatDuration as duration, formatNumber, localeEvent, localizeStatus, t } from './locale.js';
import { currentViewId, viewEvent } from './navigation.js';

const scopes = { week: '周榜', month: '月榜', year: '年榜' };
const credentialKey = 'podhours.rank.credential';
let worker;
let previewRequest;
let activeScope = 'month';
let boardRequest;
let boardData;
let insightsCache;
let insightsRequest;
let rankingRequest = 0;
let ranking;
let rankingBusy = false;

async function api(path, options) {
  const response = await fetch(path, { cache: 'no-store', ...options });
  if (!response.ok) throw new Error((await response.json().catch(() => null))?.error || 'request_failed');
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
  const cards = ['week', 'month', 'year'].map((key) => {
    const item = periods[key];
    if (!item) return null;
    const card = element('div', undefined, 'insight-scope-card');
    card.append(element('h3', `${t(scopes[key])} · ${item.period}`));
    const countLine = element('p');
    countLine.append(
      document.createTextNode(`${t('参与人数')} `),
      element('strong', formatNumber(item.participants || 0)),
    );
    card.append(countLine);
    if (Number.isFinite(item.averageMinutes) && Number.isFinite(item.medianMinutes)) {
      const avgLine = element('p');
      avgLine.append(
        document.createTextNode(`${t('平均时长')} `),
        element('strong', duration(item.averageMinutes * 60)),
        document.createTextNode(` · ${t('中位数')} `),
        element('strong', duration(item.medianMinutes * 60)),
      );
      card.append(avgLine);
    }
    return card;
  }).filter(Boolean);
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
    status.replaceChildren(document.createTextNode(`${t('暂时无法加载榜单。')} `), retry);
    return;
  }
  const { period, entries } = boardData;
  find('leaderboard-period').textContent = `${period} · ${t(scopes[scope])} · UTC`;
  status.textContent = entries.length ? '' : t('本期暂无参榜记录。');
  empty.hidden = entries.length > 0;
  rows.replaceChildren(...entries.map((entry) => {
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
  }));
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
    element('span', `${t(name)} · ${duration(results[key].minutes * 60)}`));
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

function createCredential() {
  const credential = Array.from(crypto.getRandomValues(new Uint8Array(32)), (byte) => byte.toString(16).padStart(2, '0')).join('');
  // 先保存凭据再提交，避免提交成功后丢失榜单删除权限。
  localStorage.setItem(credentialKey, credential);
  return credential;
}

async function joinBoard(event) {
  event.preventDefault();
  if (!canPreview() || rankingBusy || !ranking || !find('ranking-consent').checked) return;
  const feedback = find('ranking-feedback');
  rankingBusy = true;
  find('ranking-submit').disabled = true;
  find('ranking-delete').disabled = true;
  localizeStatus(feedback, '正在提交…');
  try {
    let credential;
    try {
      credential = getCredential() || createCredential();
    } catch {
      localizeStatus(feedback, '浏览器无法保存参榜凭据。请允许本地存储后重试。');
      return;
    }
    find('ranking-delete').hidden = false;
    await api('/api/v2/entry', {
      method: 'PUT',
      headers: { Authorization: `Bearer ${credential}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ nickname: find('ranking-nickname').value.trim(), results: ranking }),
    });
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
  rankingBusy = true;
  find('ranking-delete').disabled = true;
  find('ranking-submit').disabled = true;
  const feedback = find('ranking-feedback');
  try {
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
  localStorage.removeItem(credentialKey);
  find('ranking-delete').hidden = true;
  find('ranking-consent').checked = false;
  refreshBoard();
}

function isBoardVisible() {
  return !inAndroidApp && currentViewId() === 'leaderboard' && !document.documentElement.classList.contains('workspace-blocking');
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

export function setRankingSource(source) {
  if (inAndroidApp) return;
  worker = source;
  resetPreview();
  find('ranking-form').hidden = !source;
  find('ranking-import-link').hidden = Boolean(source);
  if (!source) return;
  source.addEventListener('message', ({ data }) => {
    if (worker !== source || data.requestId !== rankingRequest || !canPreview()) return;
    if (data.type === 'ranking') showRankingPreview(data.results);
    if (data.type === 'error' && data.operation === 'ranking') rankingPreviewError(data.message);
  });
  void refreshRankingPreview();
}

function syncBoard() {
  resetPreview();
  if (isBoardVisible()) {
    refreshBoard();
    void refreshRankingPreview();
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
  find('ranking-delete').hidden = !getCredential();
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
