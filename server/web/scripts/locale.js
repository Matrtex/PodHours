// 全站 11 语国际化引擎：DOM 文本遍历绑定、数字时长格式化与语言切换。

import { ensureExtraLocale, extraMessages, needsExtraLocale } from './locale-extra.js';
import { funMessages } from './locale-fun.js';
import { messages } from './locales/base-messages.js';

let localeReadyPromise = Promise.resolve();
export function whenLocaleReady() {
  return localeReadyPromise;
}

export const languages = {
  'zh-CN': '简体中文',
  'zh-TW': '繁體中文',
  en: 'English',
  ja: '日本語',
  ko: '한국어',
  fr: 'Français',
  de: 'Deutsch',
  es: 'Español',
  'pt-BR': 'Português (Brasil)',
  ru: 'Русский',
  ar: 'العربية',
};

const languageSearchAliases = {
  'zh-CN': '简体中文 chinese simplified cn 汉语 中文',
  'zh-TW': '繁體中文 繁体中文 traditional tw hk 台湾 香港',
  en: 'english 英文 英语 us uk',
  ja: '日本語 japanese 日文 日语 jp',
  ko: '한국어 korean 韩文 韩语 朝鲜语 kr',
  fr: 'français french 法文 法语 france',
  de: 'deutsch german 德文 德语 germany',
  es: 'español spanish 西班牙文 西班牙语 spain',
  'pt-BR': 'português brasil portuguese 葡萄牙文 葡萄牙语 巴西 brazil',
  ru: 'русский russian 俄文 俄语 russia',
  ar: 'العربية arabic 阿拉伯文 阿拉伯语',
};

const localeKey = 'podhours.web.language';
export let locale = 'zh-CN';
export const localeEvent = 'podhours:language';
const statusCopy = new WeakMap();

export function translate(source, language = locale) {
  return (
    messages.get(source)?.[language] ??
    funMessages.get(source)?.[language] ??
    extraMessages[language]?.[source] ??
    (language.startsWith('zh') ? source : (funMessages.get(source)?.en ?? messages.get(source)?.en ?? source))
  );
}

export function t(source, parts = {}) {
  return translate(source).replace(/\{(\w+)\}/gu, (match, key) => parts[key] ?? match);
}

export function localizeStatus(node, source, parts) {
  node.textContent = t(source, parts);
  statusCopy.set(node, { source, parts });
  node.dataset.localizeStatus = '';
}

// 报告、日历和海报只使用固定的数字格式，按语言与格式复用实例。
const numberFormats = new Map();

export function formatNumber(value, options, language = locale) {
  const key = JSON.stringify([language, options]);
  if (!numberFormats.has(key)) numberFormats.set(key, new Intl.NumberFormat(language, options));
  return numberFormats.get(key).format(value);
}

export function formatDuration(seconds, language = locale) {
  const minutes = Math.floor((seconds || 0) / 60);
  if (!minutes && seconds > 0) return translate('不到 1 分钟', language);
  const unit = (value, unit) => formatNumber(value, { style: 'unit', unit }, language);
  if (minutes < 60) return unit(minutes, 'minute');
  const hours = unit(Math.floor(minutes / 60), 'hour');
  return minutes % 60 ? `${hours} ${unit(minutes % 60, 'minute')}` : hours;
}

const supportedLocale = (tag) => {
  if (/^zh(?:-|$)/iu.test(tag)) {
    return /(?:hant|tw|hk|mo)/iu.test(tag) ? 'zh-TW' : 'zh-CN';
  }
  const base = tag.toLowerCase().split('-')[0];
  if (base === 'pt') return 'pt-BR';
  return Object.hasOwn(languages, base) ? base : undefined;
};

function browserLocale() {
  return (navigator.languages ?? [navigator.language]).map(supportedLocale).find(Boolean) ?? 'en';
}

export function installLanguage() {
  const picker = document.getElementById('language-picker');
  const summary = picker.querySelector('summary');
  const panel = picker.querySelector('.language-options');
  const list = document.getElementById('language-list') ?? panel;
  const searchInput = document.getElementById('language-search');
  const emptyState = document.getElementById('language-empty');
  const bindings = [];
  // 只注册初始文档内的固定文案，导入数据和目录中的型号不会进入翻译词表。
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let node = walker.nextNode(); node; node = walker.nextNode()) {
    const source = node.data.trim();
    if (messages.has(source) || funMessages.has(source)) {
      const target = node;
      const original = node.data;
      bindings.push(() => {
        target.data = original.replace(source, t(source));
      });
    }
  }
  for (const attribute of ['content', 'aria-label', 'title', 'placeholder']) {
    for (const node of document.querySelectorAll(`[${attribute}]`)) {
      const source = node.getAttribute(attribute);
      if (messages.has(source) || funMessages.has(source)) bindings.push(() => node.setAttribute(attribute, t(source)));
    }
  }
  const title = document.title;
  for (const [code, name] of Object.entries(languages)) {
    const choice = document.createElement('button');
    choice.type = 'button';
    choice.dataset.language = code;
    choice.dataset.searchTags = `${code} ${name} ${languageSearchAliases[code] ?? ''}`;
    choice.lang = code;
    const labelSpan = document.createElement('span');
    labelSpan.textContent = name;
    choice.append(labelSpan);
    list.append(choice);
  }
  const choices = [...list.querySelectorAll('button[data-language]')];
  let selectedLanguage = '';
  try {
    const saved = localStorage.getItem(localeKey);
    if (Object.hasOwn(languages, saved)) selectedLanguage = saved;
  } catch {
    // 隐私模式下仍可切换当前页面的语言。
  }

  function filterLanguages(rawQuery) {
    const q = (rawQuery ?? '').trim().toLowerCase();
    let visibleCount = 0;
    for (const choice of choices) {
      const hay = `${choice.textContent} ${choice.dataset.searchTags ?? ''}`.toLowerCase();
      const matched = !q || hay.includes(q);
      choice.hidden = !matched;
      if (matched) visibleCount += 1;
    }
    if (emptyState) emptyState.hidden = visibleCount > 0;
  }

  function apply() {
    locale = selectedLanguage || browserLocale();
    if (needsExtraLocale(locale)) {
      const target = locale;
      localeReadyPromise = ensureExtraLocale(target).then(() => {
        if (locale === target) apply();
      });
    }
    document.documentElement.lang = locale;
    document.documentElement.dir = locale === 'ar' ? 'rtl' : 'ltr';
    for (const choice of choices) {
      choice.setAttribute('aria-pressed', String(choice.dataset.language === selectedLanguage));
    }
    document.title = t(title);
    for (const update of bindings) update();
    const label = `${t('网页语言')} · ${languages[locale]}`;
    summary.setAttribute('aria-label', label);
    summary.title = label;
    for (const node of document.querySelectorAll('[data-localize-status]')) {
      const { source, parts } = statusCopy.get(node);
      node.textContent = t(source, parts);
    }
    window.dispatchEvent(new Event(localeEvent));
  }

  searchInput?.addEventListener('input', () => filterLanguages(searchInput.value));
  picker.addEventListener('toggle', () => {
    summary.setAttribute('aria-expanded', String(picker.open));
    if (picker.open && searchInput) {
      filterLanguages(searchInput.value);
      requestAnimationFrame(() => searchInput.focus({ preventScroll: true }));
    } else if (!picker.open && searchInput && searchInput.value) {
      searchInput.value = '';
      filterLanguages('');
    }
  });

  list.addEventListener('click', (event) => {
    const choice = event.target.closest('button[data-language]');
    if (!choice) return;
    selectedLanguage = choice.dataset.language;
    try {
      localStorage.setItem(localeKey, selectedLanguage);
    } catch {
      // 隐私模式下仍可切换当前页面的语言。
    }
    apply();
    picker.open = false;
    summary.focus();
  });

  picker.addEventListener('keydown', (event) => {
    const visibleChoices = choices.filter((item) => !item.hidden);
    const inSearch = event.target === searchInput;
    if (event.key === 'Escape' && picker.open) {
      event.preventDefault();
      if (inSearch && searchInput.value) {
        searchInput.value = '';
        filterLanguages('');
        return;
      }
      picker.open = false;
      summary.focus();
      return;
    }
    if (!visibleChoices.length) return;
    const index = visibleChoices.indexOf(event.target);
    const last = visibleChoices.length - 1;
    let next;
    switch (event.key) {
      case 'ArrowDown':
        next = inSearch ? 0 : (index + 1) % visibleChoices.length;
        break;
      case 'ArrowUp':
        next = inSearch ? last : index <= 0 ? last : index - 1;
        break;
      case 'Home':
        if (!inSearch && index >= 0) next = 0;
        break;
      case 'End':
        if (!inSearch && index >= 0) next = last;
        break;
      default:
        return;
    }
    if (next === undefined) return;
    event.preventDefault();
    picker.open = true;
    visibleChoices[next].focus();
  });

  function closeOutside(event) {
    if (picker.open && !picker.contains(event.target)) picker.open = false;
  }
  document.addEventListener('pointerdown', closeOutside);
  document.addEventListener('focusin', closeOutside);
  window.addEventListener('languagechange', () => {
    if (!selectedLanguage) apply();
  });
  apply();
}
