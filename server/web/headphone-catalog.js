import { formatNumber, languages, localeEvent, localizeStatus, t, translate } from './locale.js';
import { createCatalogLab } from './catalog-lab.js';
import { currentViewId, viewEvent } from './navigation.js';

const categories = {
  buds: '半入耳',
  inEar: '入耳式',
  overEar: '包耳式',
  onEar: '贴耳式',
  open: '开放式',
  bone: '骨传导',
  clip: '耳夹式',
  hook: '耳挂式',
  glasses: '智能音频眼镜',
  monitor: '监听耳机',
  gaming: '游戏耳机',
  car: '车载音响',
  speaker: '音箱',
  soundbar: '回音壁',
  receiver: '功放与接收器',
  television: '电视',
  hearingAid: '助听设备',
  digital: '数字音频',
  builtIn: '内置输出',
};

const categoryAliases = {
  glasses: ['音频眼镜', '智能眼镜', 'Smart Glasses', 'Eyewear'],
  speaker: ['扬声器'],
  soundbar: ['条形音箱'],
  receiver: ['AV Receiver', '接收机', '黑胶唱机', 'Turntable'],
  television: ['TV', '投影仪'],
  hearingAid: ['助听器'],
  digital: ['数码音频', '声卡', 'DAC', '头盔对讲'],
  builtIn: ['内置扬声器', '设备扬声器'],
};

const headphones = 'M3 16v-4a9 9 0 0 1 18 0v4M7 14H5a2 2 0 0 0-2 2v3a2 2 0 0 0 2 2h2zM17 14h2a2 2 0 0 1 2 2v3a2 2 0 0 1-2 2h-2z';
const stem = 'M5 14a4 4 0 1 1 4 0v5a2 2 0 0 1-4 0zM15 11a4 4 0 1 1 4 0v5a2 2 0 0 1-4 0z';
const hook = 'M5 15V9a5 5 0 0 1 10 0v2a2 2 0 0 1-4 0V9a1 1 0 0 0-2 0v6a2 2 0 1 1-4 0zM14 19a4 4 0 0 0 7-3v-3';
const iconPaths = {
  buds: stem,
  inEar: 'M7 5a5 5 0 0 0-3 9l2 1v3a2 2 0 0 0 4 0v-5a5 5 0 0 0-3-8zM17 4a4 4 0 0 0-2 7l1 1v3a2 2 0 0 0 4 0v-5a4 4 0 0 0-3-6z',
  overEar: headphones,
  onEar: headphones,
  open: hook,
  bone: 'M5 17v-4a7 7 0 0 1 14 0v4M3 17a2 2 0 1 0 4 0 2 2 0 0 0-4 0zM17 17a2 2 0 1 0 4 0 2 2 0 0 0-4 0z',
  clip: 'M8 5c-2-2-5 0-5 4v3a5 5 0 0 0 10 0V9M16 8c2-2 5 0 5 4v3a5 5 0 0 1-10 0v-1',
  hook,
  glasses: 'M2 12h2m16 0h2M4 12a3 3 0 1 0 6 0 3 3 0 1 0-6 0m10 0a3 3 0 1 0 6 0 3 3 0 1 0-6 0m-4 0h4',
  monitor: headphones,
  gaming: `${headphones}M21 19v1a2 2 0 0 1-2 2h-4`,
  // 输出设备图标采用 Lucide，授权见 vendor/NOTICE。
  car: 'm21 8-2 2-1.5-3.7A2 2 0 0 0 15.646 5H8.4a2 2 0 0 0-1.903 1.257L5 10 3 8M7 14h.01M17 14h.01M5 10h14a2 2 0 0 1 2 2v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4a2 2 0 0 1 2-2zM5 18v2M19 18v2',
  speaker: 'M6 2h12a2 2 0 0 1 2 2v16a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2zM12 6h.01M8 14a4 4 0 1 0 8 0 4 4 0 0 0-8 0zM12 14h.01',
  soundbar: 'M4 6h16a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2zM12 12h.01M17 12h.01M7 12h.01',
  receiver: 'M5 16v2M19 16v2M4 8h16a2 2 0 0 1 2 2v4a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-4a2 2 0 0 1 2-2zM18 12h.01',
  television: 'M7 21h10M4 3h16a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z',
  hearingAid: 'M6 8.5a6.5 6.5 0 1 1 13 0c0 6-6 6-6 10a3.5 3.5 0 1 1-7 0M15 8.5a2.5 2.5 0 0 0-5 0v1a2 2 0 1 1 0 4',
  digital: 'M12 22v-5M15 8V2M17 8a1 1 0 0 1 1 1v4a4 4 0 0 1-4 4h-4a4 4 0 0 1-4-4V9a1 1 0 0 1 1-1zM9 8V2',
  builtIn: 'M11 4.702a.705.705 0 0 0-1.203-.498L6.413 7.587A1.4 1.4 0 0 1 5.416 8H3a1 1 0 0 0-1 1v6a1 1 0 0 0 1 1h2.416a1.4 1.4 0 0 1 .997.413l3.383 3.384A.705.705 0 0 0 11 19.298zM16 9a5 5 0 0 1 0 6M19.364 18.364a9 9 0 0 0 0-12.728',
};

const catalogURL = new URL('./headphone-models.txt', import.meta.url).href;
const aliasesURL = new URL('./headphone-aliases.txt', import.meta.url).href;
const photosURL = new URL('./device-photos.json', import.meta.url).href;
const specsURL = new URL('./device-specs.json', import.meta.url).href;
const favoritesKey = 'podhours.web.headphoneFavorites';
const displayLimit = 24;
const alphabetical = new Intl.Collator('en', { numeric: true, sensitivity: 'base' });
const specFieldLabels = [
  ['driver', '驱动与声学'],
  ['anc', '降噪与聆听'],
  ['connectivity', '连接与接口'],
  ['battery', '续航与供电'],
  ['protection', '防护与耐用'],
  ['weight', '重量与尺寸'],
];
let pendingCatalog;
let catalogSpecsData = null;

function normalize(value) {
  return value.normalize('NFKD').toLowerCase().replaceAll('+', 'plus').replace(/[^\p{L}\p{N}]+/gu, '');
}

function parseAliases(text) {
  const aliases = new Map();
  for (const line of text.split(/\r?\n/u)) {
    if (line.trimStart().startsWith('#')) continue;
    const [canonical, values] = line.split('|').map((field) => field.trim());
    if (canonical && values) {
      const names = values.split('/').map((value) => value.trim()).filter(Boolean);
      aliases.set(canonical, [...(aliases.get(canonical) ?? []), ...names]);
    }
  }
  return aliases;
}

function resolvePhoto(brand, category, name, photos, specsData) {
  if (Object.hasOwn(photos, name)) return photos[name];
  const bfKey = `${brand}|${category}`;
  const fallbackFile = specsData?.brandFormPhotos?.[bfKey]
    ?? specsData?.categories?.[category]?.defaultPhoto
    ?? null;
  if (!fallbackFile) return null;
  return {
    file: fallbackFile,
    author: 'PodHours Studio',
    license: 'Category visual reference',
    source: 'https://podhours.com/',
    licenseURL: 'https://podhours.com/',
  };
}

function resolveSpec(model, specsData) {
  if (!specsData) return null;
  if (specsData.models && Object.hasOwn(specsData.models, model.name)) {
    return specsData.models[model.name];
  }
  const lowerName = model.name.toLowerCase();
  if (Array.isArray(specsData.series)) {
    let best = null;
    for (const item of specsData.series) {
      const p = (item.prefix || '').toLowerCase();
      if (p && lowerName.includes(p) && (!best || p.length > best.prefix.length)) {
        best = item;
      }
    }
    if (best) return best;
  }
  if (specsData.categories && Object.hasOwn(specsData.categories, model.category)) {
    return specsData.categories[model.category];
  }
  return null;
}

function parseCatalog(text, aliases, photos, specsData) {
  const entries = new Map();
  for (const rawLine of text.split(/\r?\n/u)) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const [brand, category, models] = line.split('|').map((field) => field.trim());
    if (!brand || !Object.hasOwn(categories, category) || !models) continue;
    for (const name of models.split('/').map((model) => model.trim()).filter(Boolean)) {
      const key = JSON.stringify([brand, category, name]);
      const alternate = [...new Set(aliases.get(name) ?? [])];
      const names = [...new Set([name, ...alternate].map(normalize).filter(Boolean))];
      const categoryNames = Object.keys(languages).map((language) => translate(categories[category], language));
      const search = [brand, name, category, ...categoryNames, ...(categoryAliases[category] ?? []), ...alternate]
        .map(normalize);
      const photo = resolvePhoto(brand, category, name, photos, specsData);
      entries.set(key, { brand, category, name, names, search, alternate, photo });
    }
  }
  return [...entries.values()].sort((first, second) => (
    alphabetical.compare(first.brand, second.brand) || alphabetical.compare(first.name, second.name)
  ));
}

async function readCatalogFile(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`Catalog request: ${response.status}`);
  return response.text();
}

async function readJSON(url) {
  try {
    const parsed = JSON.parse(await readCatalogFile(url));
    return parsed && typeof parsed === 'object' ? parsed : {};
  } catch {
    return {};
  }
}

function loadCatalog() {
  pendingCatalog ??= (async () => {
    const [text, aliases, photos, specsData] = await Promise.all([
      readCatalogFile(catalogURL),
      readCatalogFile(aliasesURL).then(parseAliases).catch(() => new Map()),
      readJSON(photosURL),
      readJSON(specsURL),
    ]);
    catalogSpecsData = specsData;
    const models = parseCatalog(text, aliases, photos, specsData);
    if (!models.length) throw new Error('The audio device catalog is empty');
    return models;
  })().catch((error) => {
    pendingCatalog = undefined;
    throw error;
  });
  return pendingCatalog;
}

function searchCatalog(models, query, brand = '', category = '') {
  const terms = query.trim().split(/\s+/u).map(normalize).filter(Boolean);
  return models.filter((model) => (
    (!brand || model.brand === brand)
    && (!category || model.category === category)
    && terms.every((term) => model.search.some((field) => field.includes(term)))
  ));
}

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
  image.addEventListener('error', () => {
    if (container.contains(image)) fallback();
  }, { once: true });
  container.classList.add('has-device-photo');
  container.replaceChildren(image);
  image.src = new URL(`./device-photos/${photo.file}`, import.meta.url).href;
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
  button.append(symbol, labels, icon('m9 6 6 6-6 6'));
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
    resolveSpec: (model) => resolveSpec(model, catalogSpecsData),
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
    const spec = resolveSpec(model, catalogSpecsData);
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
        const value = (useChinese ? spec.specs[key] : (spec.specs[`${key}_en`] || spec.specs[key])) || '';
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
    if (onlyCabinet?.checked && !lab.getCabinetNames().size) emptyMessage = '耳机柜还没有归档设备，点开任意型号即可设置';
    else if (onlyFavorites.checked && !favorites.size) emptyMessage = '还没有收藏的型号';
    status.textContent = matches.length ? t('{value} 款设备', { value: formatNumber(matches.length) }) : t(emptyMessage);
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
      category.append(...Object.entries(categories).filter(([key]) => forms.has(key))
        .map(([key, label]) => new Option(t(label), key)));
      filter();
    } catch {
      status.textContent = t('暂时无法读取音频设备目录');
      retry.hidden = false;
    } finally {
      loading = false;
    }
  }

  search.addEventListener('input', filter);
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
      matches = models.filter(({ names }) => names.some((key) => (
        key.length >= 6 && sourceTerms.some((term) => term.includes(key))
      ))).sort((first, second) => second.name.length - first.name.length);
      const matchingBrand = models.find(({ brand }) => sourceTerms.includes(normalize(brand)))?.brand;
      if (!matches.length && matchingBrand) matches = searchCatalog(models, '', matchingBrand);
    }
    list.replaceChildren(...matches.slice(0, 5).map((model) => {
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
    }));
    group.hidden = !list.children.length;
  }

  input.addEventListener('input', renderSuggestions);
  return (device) => {
    group.hidden = true;
    list.replaceChildren();
    initialValue = input.value;
    const subtitle = device.subtitle ?? '';
    sourceTerms = [initialValue, device.name, ...subtitle.split('·')].map(normalize).filter(Boolean);
    loadCatalog().then((loaded) => {
      models = loaded;
      renderSuggestions();
    }).catch(() => {
      // 目录不可用时仍可填写自定义名称。
    });
    renderSuggestions();
  };
}
