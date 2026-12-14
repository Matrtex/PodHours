// 1,777 款音频设备目录检索、筛选、收藏、详情抽屉与型号建议。

import { formatNumber, localeEvent, localizeStatus, t } from './locale.js';
import { createCatalogLab } from './catalog-lab.js';
import { currentViewId, viewEvent } from './navigation.js';
import {
  alphabetical,
  categories,
  iconPaths,
  loadCatalog,
  normalize,
  resolveSpec,
  searchCatalog,
} from './catalog-data.js';

const favoritesKey = 'podhours.web.headphoneFavorites';
const displayLimit = 24;
const specFieldLabels = [
  ['driver', '驱动与声学'],
  ['anc', '降噪与聆听'],
  ['connectivity', '连接与接口'],
  ['battery', '续航与供电'],
  ['protection', '防护与耐用'],
  ['weight', '重量与尺寸'],
];

const svgNS = 'http://www.w3.org/2000/svg';

function icon(pathData) {
  const svg = document.createElementNS(svgNS, 'svg');
  svg.setAttribute('viewBox', '0 0 24 24');
  svg.setAttribute('fill', 'none');
  svg.setAttribute('stroke', 'currentColor');
  svg.setAttribute('stroke-width', '1.6');
  svg.setAttribute('stroke-linecap', 'round');
  svg.setAttribute('stroke-linejoin', 'round');
  svg.setAttribute('aria-hidden', 'true');
  const path = document.createElementNS(svgNS, 'path');
  path.setAttribute('d', pathData);
  svg.append(path);
  return svg;
}

function describeModel(model) {
  return `${model.brand} · ${t(categories[model.category])}`;
}

function find(id) {
  return document.getElementById(id);
}

function showArtwork(container, model, { credit } = {}) {
  const fallback = () => {
    container.classList.remove('has-device-photo');
    container.replaceChildren(icon(iconPaths[model.category]));
    if (credit) credit.hidden = true;
  };
  const photo = model.photo;
  if (!photo || !/^[a-z0-9_-]+\.(?:webp|png|jpe?g)$/i.test(photo.file)) {
    fallback();
    return;
  }
  const image = document.createElement('img');
  image.alt = credit ? model.name : '';
  image.loading = credit ? 'eager' : 'lazy';
  image.decoding = 'async';
  image.addEventListener(
    'error',
    () => {
      if (container.contains(image)) fallback();
    },
    { once: true }
  );
  container.classList.add('has-device-photo');
  container.replaceChildren(image);
  image.src = new URL(`../images/device-photos/${photo.file}`, import.meta.url).href;
  if (credit) {
    const [source, license] = credit.querySelectorAll('a');
    source.href = photo.source;
    source.textContent = photo.author;
    license.href = photo.licenseURL;
    license.textContent = photo.license;
    credit.hidden = false;
  }
}

function modelCard(model, showModel, lab) {
  const item = document.createElement('li');
  item.className = 'catalog-card-shell';
  const button = document.createElement('button');
  button.type = 'button';
  button.className = 'catalog-card';

  const symbol = document.createElement('span');
  symbol.className = 'catalog-icon';
  showArtwork(symbol, model);
  const labels = document.createElement('span');
  const title = document.createElement('strong');
  title.dir = 'auto';
  title.textContent = model.name;
  const subtitle = document.createElement('small');
  const cabEntry = lab?.getCabinetEntry(model.name);
  const tagText = cabEntry?.tag ? lab.getTagLabel(cabEntry.tag) : '';
  subtitle.textContent = tagText ? `${describeModel(model)} · ${tagText}` : describeModel(model);
  labels.append(title, subtitle);
  button.append(symbol, labels);
  button.addEventListener('click', () => showModel(model));

  const cmpBtn = document.createElement('button');
  cmpBtn.type = 'button';
  const inCmp = Boolean(lab?.isInCompare(model.name));
  cmpBtn.className = `catalog-compare-pin ${inCmp ? 'is-active' : ''}`;
  cmpBtn.setAttribute('aria-pressed', String(inCmp));
  cmpBtn.title = t(inCmp ? '移出对比' : '加入对比');
  cmpBtn.setAttribute('aria-label', `${t(inCmp ? '移出对比' : '加入对比')} ${model.name}`);
  cmpBtn.textContent = inCmp ? '✓' : '⚖';
  cmpBtn.addEventListener('click', (event) => {
    event.stopPropagation();
    lab?.toggleCompare(model);
  });

  item.append(button, cmpBtn);
  return item;
}

export function installCatalog() {
  const results = find('catalog-list');
  const status = find('catalog-status');
  const search = find('catalog-search');
  const brand = find('catalog-brand');
  const category = find('catalog-form');
  const retry = find('catalog-retry');
  const more = find('catalog-more');
  const onlyFavorites = find('catalog-favorites-only');
  const onlyCabinet = find('catalog-cabinet-only');
  const dialog = find('catalog-dialog');
  const favorite = find('catalog-favorite');
  const favorites = new Set();
  let models;
  let loading = false;
  let matches = [];
  let viewedModel;

  const lab = createCatalogLab({
    getModels: () => models,
    getFavorites: () => favorites,
    resolveSpec: (model) => resolveSpec(model),
    showArtwork,
    describeModel,
    categories,
    onFilterChange: () => {
      if (models) {
        const visibleCount = results.children.length;
        filter();
        while (!more.hidden && results.children.length < visibleCount) advance();
      }
    },
    onOpenModel: (model) => showModel(model),
  });

  try {
    const saved = JSON.parse(localStorage.getItem(favoritesKey));
    if (Array.isArray(saved)) {
      for (const name of saved) {
        if (typeof name === 'string') favorites.add(name);
      }
    }
  } catch {
    // 本地存储不可用时，收藏保留到本页关闭。
  }

  function updateFavoriteButton() {
    const saved = favorites.has(viewedModel.name);
    favorite.setAttribute('aria-pressed', String(saved));
    favorite.title = t(saved ? '取消收藏' : '收藏型号');
    favorite.firstElementChild.textContent = saved ? '★' : '☆';
  }

  function renderModelSpecDetails(model) {
    const spec = resolveSpec(model);
    const useChinese = (document.documentElement.lang || '').toLowerCase().startsWith('zh');
    const summaryCard = find('catalog-summary-card');
    const sourceBadge = find('catalog-spec-source');
    const summaryText = find('catalog-spec-desc');
    const specsSection = find('catalog-specs-section');
    const specsGrid = find('catalog-specs-grid');
    const releaseRow = find('catalog-model-release-row');
    const releaseText = find('catalog-model-release');
    const officialLink = find('catalog-official-link');

    if (!spec) {
      summaryCard.hidden = true;
      specsSection.hidden = true;
      releaseRow.hidden = true;
      officialLink.hidden = true;
      return;
    }

    const description = (useChinese ? spec.zh : spec.en) || spec.zh || spec.en || '';
    summaryText.textContent = description;
    sourceBadge.textContent = t(spec.official ? '官方资料' : '综合整理');
    summaryCard.hidden = !description;

    specsGrid.replaceChildren();
    let specCount = 0;
    if (spec.specs && typeof spec.specs === 'object') {
      for (const [key, labelKey] of specFieldLabels) {
        const value = (useChinese ? spec.specs[key] : spec.specs[`${key}_en`] || spec.specs[key]) || '';
        if (!value) continue;
        const card = document.createElement('div');
        card.className = 'catalog-spec-item';
        const label = document.createElement('span');
        label.className = 'catalog-spec-label';
        label.textContent = t(labelKey);
        const val = document.createElement('span');
        val.className = 'catalog-spec-value';
        val.dir = 'auto';
        val.textContent = value;
        card.append(label, val);
        specsGrid.append(card);
        specCount += 1;
      }
    }
    specsSection.hidden = specCount === 0;

    if (spec.release) {
      releaseText.textContent = spec.release;
      releaseRow.hidden = false;
    } else {
      releaseRow.hidden = true;
    }

    if (spec.url && /^https:\/\//i.test(spec.url)) {
      officialLink.href = spec.url;
      officialLink.textContent = t('查看官网');
      officialLink.hidden = false;
    } else {
      officialLink.hidden = true;
    }
  }

  function showModel(model) {
    viewedModel = model;
    find('catalog-model-name').textContent = model.name;
    find('catalog-model-brand').textContent = model.brand;
    localizeStatus(find('catalog-model-form'), categories[model.category]);
    find('catalog-model-aliases').textContent = model.alternate.join('、');
    find('catalog-model-aliases-row').hidden = !model.alternate.length;
    find('catalog-car-note').hidden = model.category !== 'car';
    showArtwork(find('catalog-model-icon'), model, { credit: find('catalog-photo-credit') });
    renderModelSpecDetails(model);
    lab.renderDialogCabinet(model);
    updateFavoriteButton();
    dialog.showModal();
  }

  function advance(restoreFocus = false) {
    const firstNewIndex = results.children.length;
    const visible = matches.slice(firstNewIndex, firstNewIndex + displayLimit);
    results.append(...visible.map((model) => modelCard(model, showModel, lab)));
    more.hidden = results.children.length >= matches.length;
    if (restoreFocus) results.children[firstNewIndex]?.querySelector('button').focus();
  }

  function filter() {
    if (!models) return;
    matches = searchCatalog(models, search.value, brand.value, category.value);
    if (onlyFavorites.checked) matches = matches.filter(({ name }) => favorites.has(name));
    if (onlyCabinet?.checked) {
      const cabNames = lab.getCabinetNames();
      matches = matches.filter(({ name }) => cabNames.has(name));
    }
    let emptyMessage = '没有符合条件的设备';
    if (onlyCabinet?.checked && !lab.getCabinetNames().size)
      emptyMessage = '耳机柜还没有归档设备，点开任意型号即可设置';
    else if (onlyFavorites.checked && !favorites.size) emptyMessage = '还没有收藏的型号';
    status.textContent = matches.length
      ? t('{value} 款设备', { value: formatNumber(matches.length) })
      : t(emptyMessage);
    results.replaceChildren();
    advance();
  }

  async function prepare() {
    if (currentViewId() !== 'catalog' || models || loading) return;
    loading = true;
    status.textContent = t('正在读取音频设备目录…');
    retry.hidden = true;
    try {
      models = await loadCatalog();
      const brands = [...new Set(models.map((model) => model.brand))];
      const forms = new Set(models.map((model) => model.category));
      brand.append(...brands.map((name) => new Option(name, name)));
      category.append(
        ...Object.entries(categories)
          .filter(([key]) => forms.has(key))
          .map(([key, label]) => new Option(t(label), key))
      );
      filter();
    } catch {
      status.textContent = t('暂时无法读取音频设备目录');
      retry.hidden = false;
    } finally {
      loading = false;
    }
  }

  let searchTimer = 0;
  search.addEventListener('input', () => {
    window.clearTimeout(searchTimer);
    searchTimer = window.setTimeout(filter, 110);
  });
  brand.addEventListener('change', filter);
  category.addEventListener('change', filter);
  onlyFavorites.addEventListener('change', filter);
  onlyCabinet?.addEventListener('change', filter);
  favorite.addEventListener('click', () => {
    if (!favorites.delete(viewedModel.name)) favorites.add(viewedModel.name);
    updateFavoriteButton();
    try {
      localStorage.setItem(favoritesKey, JSON.stringify([...favorites]));
    } catch {
      // 本地存储不可用时，收藏保留到本页关闭。
    }
  });
  dialog.addEventListener('close', () => {
    if (onlyFavorites.checked && !favorites.has(viewedModel.name)) {
      filter();
      onlyFavorites.focus();
    }
  });
  window.addEventListener(localeEvent, () => {
    for (const option of category.options) {
      if (option.value) option.textContent = t(categories[option.value]);
    }
    if (loading) status.textContent = t('正在读取音频设备目录…');
    else if (!retry.hidden) status.textContent = t('暂时无法读取音频设备目录');
    if (dialog.open && viewedModel) {
      updateFavoriteButton();
      renderModelSpecDetails(viewedModel);
    }
    if (models) {
      const visibleCount = results.children.length;
      filter();
      while (!more.hidden && results.children.length < visibleCount) advance();
    }
  });
  retry.addEventListener('click', prepare);
  more.addEventListener('click', () => advance(true));
  window.addEventListener(viewEvent, prepare);
  prepare();
}

export function bindCatalogSuggestions(dialog, input) {
  const group = find('device-catalog-suggestions');
  const list = find('device-suggestion-list');
  let models;
  let sourceTerms = [];
  let initialValue = '';

  function renderSuggestions() {
    if (!models || !dialog.open) return;
    const current = input.value;
    const normalized = normalize(current);
    let matches = models.filter(({ names }) => names.includes(normalized));
    if (!matches.length && current === initialValue) {
      matches = models.filter(({ names }) => names.some((name) => sourceTerms.includes(name)));
    }
    if (!matches.length && normalized) matches = searchCatalog(models, current);
    if (!matches.length && current === initialValue) {
      matches = models
        .filter(({ names }) => names.some((key) => key.length >= 6 && sourceTerms.some((term) => term.includes(key))))
        .sort((first, second) => second.name.length - first.name.length);
      const matchingBrand = models.find(({ brand }) => sourceTerms.includes(normalize(brand)))?.brand;
      if (!matches.length && matchingBrand) matches = searchCatalog(models, '', matchingBrand);
    }
    list.replaceChildren(
      ...matches.slice(0, 5).map((model) => {
        const item = document.createElement('li');
        const button = document.createElement('button');
        button.type = 'button';
        button.className = 'button button-secondary button-small';
        button.textContent = model.name;
        button.addEventListener('click', () => {
          input.value = model.name;
          input.dispatchEvent(new Event('input', { bubbles: true }));
          input.focus();
        });
        item.append(button);
        return item;
      })
    );
    group.hidden = !list.children.length;
  }

  input.addEventListener('input', renderSuggestions);
  return (device) => {
    group.hidden = true;
    list.replaceChildren();
    initialValue = input.value;
    const subtitle = device.subtitle ?? '';
    sourceTerms = [initialValue, device.name, ...subtitle.split('·')].map(normalize).filter(Boolean);
    loadCatalog()
      .then((loaded) => {
        models = loaded;
        renderSuggestions();
      })
      .catch(() => {
        // 目录不可用时仍可填写自定义名称。
      });
    renderSuggestions();
  };
}
