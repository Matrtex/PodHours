// 按需懒加载非基础语言扩展词典（ja/ko/fr/de/es/pt-BR/ru），避免中文/英文首屏同步下载 425 KB 无用语言包。
export const extraMessages = {};

const EXTRA_LANGS = new Set(['ja', 'ko', 'fr', 'de', 'es', 'pt-BR', 'ru']);
const inflight = new Map();

export function needsExtraLocale(language) {
  return EXTRA_LANGS.has(language) && !extraMessages[language];
}

export function ensureExtraLocale(language) {
  if (!EXTRA_LANGS.has(language) || extraMessages[language]) {
    return Promise.resolve(extraMessages[language] || null);
  }
  if (inflight.has(language)) return inflight.get(language);
  const url = new URL(`./locales/${language}.js`, import.meta.url).href;
  const task = import(/* @vite-ignore */ url)
    .then((mod) => {
      extraMessages[language] = mod.default || {};
      return extraMessages[language];
    })
    .catch(() => null)
    .finally(() => {
      inflight.delete(language);
    });
  inflight.set(language, task);
  return task;
}
