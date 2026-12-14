import { languages, translate } from './locale.js';

// 设备目录静态元数据、检索索引、官方图片与参数解析
export const categories = {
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

const headphones =
  'M3 16v-4a9 9 0 0 1 18 0v4M7 14H5a2 2 0 0 0-2 2v3a2 2 0 0 0 2 2h2zM17 14h2a2 2 0 0 1 2 2v3a2 2 0 0 1-2 2h-2z';
const stem = 'M5 14a4 4 0 1 1 4 0v5a2 2 0 0 1-4 0zM15 11a4 4 0 1 1 4 0v5a2 2 0 0 1-4 0z';
const hook = 'M5 15V9a5 5 0 0 1 10 0v2a2 2 0 0 1-4 0V9a1 1 0 0 0-2 0v6a2 2 0 1 1-4 0zM14 19a4 4 0 0 0 7-3v-3';
export const iconPaths = {
  buds: stem,
  inEar:
    'M7 5a5 5 0 0 0-3 9l2 1v3a2 2 0 0 0 4 0v-5a5 5 0 0 0-3-8zM17 4a4 4 0 0 0-2 7l1 1v3a2 2 0 0 0 4 0v-5a4 4 0 0 0-3-6z',
  overEar: headphones,
  onEar: headphones,
  open: hook,
  bone: 'M5 17v-4a7 7 0 0 1 14 0v4M3 17a2 2 0 1 0 4 0 2 2 0 0 0-4 0zM17 17a2 2 0 1 0 4 0 2 2 0 0 0-4 0z',
  clip: 'M8 5c-2-2-5 0-5 4v3a5 5 0 0 0 10 0V9M16 8c2-2 5 0 5 4v3a5 5 0 0 1-10 0v-1',
  hook,
  glasses: 'M2 12h2m16 0h2M4 12a3 3 0 1 0 6 0 3 3 0 1 0-6 0m10 0a3 3 0 1 0 6 0 3 3 0 1 0-6 0m-4 0h4',
  monitor: headphones,
  gaming: `${headphones}M21 19v1a2 2 0 0 1-2 2h-4`,
  car: 'm21 8-2 2-1.5-3.7A2 2 0 0 0 15.646 5H8.4a2 2 0 0 0-1.903 1.257L5 10 3 8M7 14h.01M17 14h.01M5 10h14a2 2 0 0 1 2 2v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4a2 2 0 0 1 2-2zM5 18v2M19 18v2',
  speaker:
    'M6 2h12a2 2 0 0 1 2 2v16a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2zM12 6h.01M8 14a4 4 0 1 0 8 0 4 4 0 0 0-8 0zM12 14h.01',
  soundbar: 'M4 6h16a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2zM12 12h.01M17 12h.01M7 12h.01',
  receiver: 'M5 16v2M19 16v2M4 8h16a2 2 0 0 1 2 2v4a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2v-4a2 2 0 0 1 2-2zM18 12h.01',
  television: 'M7 21h10M4 3h16a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z',
  hearingAid: 'M6 8.5a6.5 6.5 0 1 1 13 0c0 6-6 6-6 10a3.5 3.5 0 1 1-7 0M15 8.5a2.5 2.5 0 0 0-5 0v1a2 2 0 1 1 0 4',
  digital: 'M12 22v-5M15 8V2M17 8a1 1 0 0 1 1 1v4a4 4 0 0 1-4 4h-4a4 4 0 0 1-4-4V9a1 1 0 0 1 1-1zM9 8V2',
  builtIn:
    'M11 4.702a.705.705 0 0 0-1.203-.498L6.413 7.587A1.4 1.4 0 0 1 5.416 8H3a1 1 0 0 0-1 1v6a1 1 0 0 0 1 1h2.416a1.4 1.4 0 0 1 .997.413l3.383 3.384A.705.705 0 0 0 11 19.298zM16 9a5 5 0 0 1 0 6M19.364 18.364a9 9 0 0 0 0-12.728',
};

const catalogURL = new URL('../data/headphone-models.txt', import.meta.url).href;
const aliasesURL = new URL('../data/headphone-aliases.txt', import.meta.url).href;
const photosURL = new URL('../data/device-photos.json', import.meta.url).href;
const specsURL = new URL('../data/device-specs.json', import.meta.url).href;
export const alphabetical = new Intl.Collator('en', { numeric: true, sensitivity: 'base' });
let pendingCatalog;
let catalogSpecsData = null;

export function normalize(value) {
  return value
    .normalize('NFKD')
    .toLowerCase()
    .replaceAll('+', 'plus')
    .replace(/[^\p{L}\p{N}]+/gu, '');
}

function parseAliases(text) {
  const aliases = new Map();
  for (const line of text.split(/\r?\n/u)) {
    if (line.trimStart().startsWith('#')) continue;
    const [canonical, values] = line.split('|').map((field) => field.trim());
    if (canonical && values) {
      const names = values
        .split('/')
        .map((value) => value.trim())
        .filter(Boolean);
      aliases.set(canonical, [...(aliases.get(canonical) ?? []), ...names]);
    }
  }
  return aliases;
}

function resolvePhoto(brand, category, name, photos, specsData) {
  if (Object.hasOwn(photos, name)) return photos[name];
  const bfKey = `${brand}|${category}`;
  const fallbackFile = specsData?.brandFormPhotos?.[bfKey] ?? specsData?.categories?.[category]?.defaultPhoto ?? null;
  if (!fallbackFile) return null;
  return {
    file: fallbackFile,
    author: 'PodHours Studio',
    license: 'Category visual reference',
    source: 'https://podhours.com/',
    licenseURL: 'https://podhours.com/',
  };
}

export function resolveSpec(model) {
  const specsData = catalogSpecsData;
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
    for (const name of models
      .split('/')
      .map((model) => model.trim())
      .filter(Boolean)) {
      const key = JSON.stringify([brand, category, name]);
      const alternate = [...new Set(aliases.get(name) ?? [])];
      const names = [...new Set([name, ...alternate].map(normalize).filter(Boolean))];
      const categoryNames = Object.keys(languages).map((language) => translate(categories[category], language));
      const search = [brand, name, category, ...categoryNames, ...(categoryAliases[category] ?? []), ...alternate].map(
        normalize
      );
      const photo = resolvePhoto(brand, category, name, photos, specsData);
      entries.set(key, { brand, category, name, names, search, alternate, photo });
    }
  }
  return [...entries.values()].sort(
    (first, second) => alphabetical.compare(first.brand, second.brand) || alphabetical.compare(first.name, second.name)
  );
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

export function loadCatalog() {
  pendingCatalog ??= (async () => {
    const [text, aliases, photos, specsData] = await Promise.all([
      readCatalogFile(catalogURL),
      readCatalogFile(aliasesURL)
        .then(parseAliases)
        .catch(() => new Map()),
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

export function searchCatalog(models, query, brand = '', category = '') {
  const terms = query.trim().split(/\s+/u).map(normalize).filter(Boolean);
  return models.filter(
    (model) =>
      (!brand || model.brand === brand) &&
      (!category || model.category === category) &&
      terms.every((term) => model.search.some((field) => field.includes(term)))
  );
}
