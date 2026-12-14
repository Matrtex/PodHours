// 设备目录互动实验室：我的耳机柜归档、今日戴哪副轮盘抽签与多型号横评。

import { element, find } from './elements.js';
import { localeEvent, t } from './locale.js';

const cabinetKey = 'podhours.web.headphoneCabinet';
const maxCompare = 3;

const cabinetTags = [
  { id: '', label: '未归档' },
  { id: 'active', label: '正在服役' },
  { id: 'idle', label: '吃灰收藏' },
  { id: 'wish', label: '梦想清单' },
];

const scenePresets = {
  all: null,
  commute: ['inEar', 'buds', 'overEar'],
  focus: ['overEar', 'monitor', 'onEar'],
  sport: ['bone', 'clip', 'hook', 'open'],
  sleep: ['buds', 'inEar', 'open'],
  hifi: ['speaker', 'soundbar', 'receiver', 'monitor', 'overEar'],
};

const specRows = [
  ['driver', '驱动与声学'],
  ['anc', '降噪与聆听'],
  ['connectivity', '连接与接口'],
  ['battery', '续航与供电'],
  ['protection', '防护与耐用'],
  ['weight', '重量与尺寸'],
];

export function createCatalogLab(helpers) {
  const { getModels, getFavorites, resolveSpec, showArtwork, describeModel, categories, onFilterChange, onOpenModel } =
    helpers;

  const compareQueue = [];
  let cabinet = {};
  let currentModel = null;
  let rouletteTimer = null;

  try {
    const saved = JSON.parse(localStorage.getItem(cabinetKey));
    if (saved && typeof saved === 'object') cabinet = saved;
  } catch {
    // 隐私模式保留在内存
  }

  function persistCabinet() {
    try {
      localStorage.setItem(cabinetKey, JSON.stringify(cabinet));
    } catch {
      // 忽略本地写入限制
    }
  }

  function getCabinetEntry(name) {
    return cabinet[name] || { tag: '', note: '' };
  }

  function setCabinetEntry(name, patch) {
    const prev = getCabinetEntry(name);
    const next = { ...prev, ...patch };
    if (!next.tag && !next.note?.trim()) {
      delete cabinet[name];
    } else {
      cabinet[name] = next;
    }
    persistCabinet();
  }

  function getCabinetNames() {
    return new Set(Object.keys(cabinet));
  }

  function toggleCompare(model) {
    const idx = compareQueue.findIndex((item) => item.name === model.name);
    if (idx >= 0) {
      compareQueue.splice(idx, 1);
    } else {
      if (compareQueue.length >= maxCompare) compareQueue.shift();
      compareQueue.push(model);
    }
    navigator.vibrate?.(10);
    renderCompareBar();
    updateDialogCompareButton();
    onFilterChange?.();
  }

  function isInCompare(name) {
    return compareQueue.some((item) => item.name === name);
  }

  function renderCompareBar() {
    const bar = find('catalog-compare-bar');
    const chips = find('catalog-compare-chips');
    const openBtn = find('catalog-compare-open');
    if (!bar || !chips || !openBtn) return;

    bar.hidden = compareQueue.length === 0;
    if (!compareQueue.length) return;

    chips.replaceChildren(
      ...compareQueue.map((model) => {
        const chip = element('span', undefined, 'compare-chip');
        const name = element('span', model.name);
        name.dir = 'auto';
        const rm = document.createElement('button');
        rm.type = 'button';
        rm.setAttribute('aria-label', `${t('移出对比')} ${model.name}`);
        rm.textContent = '×';
        rm.addEventListener('click', () => toggleCompare(model));
        chip.append(name, rm);
        return chip;
      })
    );

    openBtn.disabled = compareQueue.length < 2;
    openBtn.textContent = t('开始横评 ({count}/3)', { count: compareQueue.length });
  }

  function openCompareDialog() {
    if (compareQueue.length < 2) return;
    const dialog = find('catalog-compare-dialog');
    const grid = find('catalog-compare-grid');
    if (!dialog || !grid) return;

    const useChinese = (document.documentElement.lang || '').toLowerCase().startsWith('zh');
    grid.style.setProperty('--compare-cols', String(compareQueue.length));

    const cols = compareQueue.map((model) => {
      const spec = resolveSpec(model);
      const col = element('article', undefined, 'compare-col');

      const artWrap = element('div', undefined, 'compare-artwork');
      const iconBox = element('div', undefined, 'catalog-icon');
      showArtwork(iconBox, model);
      artWrap.append(iconBox);

      const title = element('h3', model.name);
      title.dir = 'auto';
      const sub = element('p', describeModel(model), 'muted');

      const list = element('dl', undefined, 'compare-specs-dl');
      const addRow = (labelKey, textVal) => {
        const row = element('div');
        row.append(element('dt', t(labelKey)), element('dd', textVal || '—'));
        list.append(row);
      };
      addRow('品牌', model.brand);
      addRow('分类', t(categories[model.category] || model.category));
      addRow('发布与定位', spec?.release || '—');
      for (const [key, labelKey] of specRows) {
        const val = spec?.specs ? (useChinese ? spec.specs[key] : spec.specs[`${key}_en`] || spec.specs[key]) : '';
        addRow(labelKey, val);
      }

      col.append(artWrap, title, sub, list);
      return col;
    });

    grid.replaceChildren(...cols);
    dialog.showModal();
  }

  function updateDialogCompareButton() {
    const btn = find('catalog-dialog-compare');
    if (!btn || !currentModel) return;
    const active = isInCompare(currentModel.name);
    btn.setAttribute('aria-pressed', String(active));
    btn.textContent = t(active ? '已加入对比' : '＋ 加入对比');
  }

  function renderDialogCabinet(model) {
    currentModel = model;
    const entry = getCabinetEntry(model.name);
    const tagRow = find('catalog-cabinet-tags');
    const noteInput = find('catalog-cabinet-note');
    if (!tagRow || !noteInput) return;

    tagRow.replaceChildren(
      ...cabinetTags.map((item) => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'cabinet-tag-btn';
        btn.textContent = t(item.label);
        btn.setAttribute('aria-pressed', String((entry.tag || '') === item.id));
        btn.addEventListener('click', () => {
          setCabinetEntry(model.name, { tag: item.id });
          renderDialogCabinet(model);
          onFilterChange?.();
        });
        return btn;
      })
    );

    noteInput.value = entry.note || '';
    updateDialogCompareButton();
  }

  function installRoulette() {
    const openBtn = find('catalog-roulette-open');
    const dialog = find('catalog-roulette-dialog');
    const spinBtn = find('roulette-spin');
    const sourceSel = find('roulette-source');
    const sceneSel = find('roulette-scene');
    const stage = find('roulette-stage');
    const iconBox = find('roulette-icon');
    const nameNode = find('roulette-name');
    const metaNode = find('roulette-meta');
    const detailBtn = find('roulette-view-detail');
    if (!openBtn || !dialog) return;

    let chosenModel = null;

    function showPick(model, isFinal = false) {
      if (!model) return;
      showArtwork(iconBox, model);
      nameNode.textContent = model.name;
      metaNode.textContent = describeModel(model);
      stage.classList.toggle('is-spinning', !isFinal);
      stage.classList.toggle('is-winner', isFinal);
      if (isFinal) {
        chosenModel = model;
        detailBtn.hidden = false;
      }
    }

    openBtn.addEventListener('click', () => {
      const all = getModels() || [];
      if (!all.length) return;
      chosenModel = null;
      detailBtn.hidden = true;
      stage.classList.remove('is-spinning', 'is-winner');
      nameNode.textContent = t('准备就绪');
      metaNode.textContent = t('选好范围与场景，转动抽签选一副今日佩戴的设备');
      iconBox.replaceChildren();
      dialog.showModal();
    });

    spinBtn?.addEventListener('click', () => {
      const all = getModels() || [];
      if (!all.length) return;
      const favs = getFavorites();
      const cab = getCabinetNames();
      const allowedForms = scenePresets[sceneSel?.value || 'all'];

      let pool = all;
      if (sourceSel?.value === 'favorites') {
        pool = all.filter((m) => favs.has(m.name) || cab.has(m.name));
      }
      if (allowedForms) {
        const scoped = pool.filter((m) => allowedForms.includes(m.category));
        if (scoped.length) pool = scoped;
      }
      if (!pool.length) pool = all;

      clearInterval(rouletteTimer);
      detailBtn.hidden = true;
      let step = 0;
      const maxSteps = 16;
      rouletteTimer = setInterval(() => {
        step += 1;
        const pick = pool[Math.floor(Math.random() * pool.length)];
        showPick(pick, step >= maxSteps);
        if (step >= maxSteps) {
          clearInterval(rouletteTimer);
          navigator.vibrate?.([14, 30, 20]);
        }
      }, 65);
    });

    detailBtn?.addEventListener('click', () => {
      if (!chosenModel) return;
      dialog.close();
      onOpenModel?.(chosenModel);
    });

    dialog.addEventListener('close', () => clearInterval(rouletteTimer));
  }

  // 绑定详情弹窗内控制事件
  find('catalog-dialog-compare')?.addEventListener('click', () => {
    if (currentModel) toggleCompare(currentModel);
  });
  find('catalog-cabinet-note')?.addEventListener('input', (event) => {
    if (!currentModel) return;
    setCabinetEntry(currentModel.name, { note: event.target.value });
  });
  find('catalog-compare-open')?.addEventListener('click', openCompareDialog);
  find('catalog-compare-clear')?.addEventListener('click', () => {
    compareQueue.length = 0;
    renderCompareBar();
    updateDialogCompareButton();
    onFilterChange?.();
  });

  installRoulette();

  window.addEventListener('podhours:workspace-locked', () => {
    find('catalog-compare-dialog')?.close();
    find('catalog-roulette-dialog')?.close();
  });

  window.addEventListener(localeEvent, () => {
    renderCompareBar();
    if (currentModel) {
      updateDialogCompareButton();
      renderDialogCabinet(currentModel);
    }
  });

  return {
    getCabinetEntry,
    getCabinetNames,
    isInCompare,
    toggleCompare,
    renderDialogCabinet,
    getTagLabel(tagId) {
      const found = cabinetTags.find((item) => item.id === tagId);
      return found ? t(found.label) : '';
    },
  };
}
