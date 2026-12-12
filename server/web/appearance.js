const themeKey = 'podhours.web.theme';
const appearanceMenu = document.getElementById('appearance-menu');
const choices = [...appearanceMenu.querySelectorAll('button[data-theme-choice]')];
const themeSummary = appearanceMenu.querySelector('summary');
const deviceScheme = window.matchMedia('(prefers-color-scheme: dark)');
const root = document.documentElement;
const themeColors = document.querySelectorAll('meta[name="theme-color"]');

function savedTheme() {
  try {
    return localStorage.getItem(themeKey);
  } catch {
    return null;
  }
}

const rememberedTheme = savedTheme();
let selectedTheme = choices.some((choice) => choice.dataset.themeChoice === rememberedTheme)
  ? rememberedTheme
  : 'system';

function applyTheme() {
  root.dataset.theme = selectedTheme === 'system'
    ? (deviceScheme.matches ? 'graphite' : 'white')
    : selectedTheme;
  const color = getComputedStyle(root).getPropertyValue('--background').trim();
  for (const tag of themeColors) {
    tag.content = color;
  }
  for (const choice of choices) {
    choice.setAttribute('aria-pressed', String(choice.dataset.themeChoice === selectedTheme));
  }
}

applyTheme();
deviceScheme.addEventListener('change', () => {
  if (selectedTheme === 'system') applyTheme();
});

for (const choice of choices) {
  choice.addEventListener('click', () => {
    selectedTheme = choice.dataset.themeChoice;
    applyTheme();
    try {
      localStorage.setItem(themeKey, selectedTheme);
    } catch {
      // 隐私设置禁用本地存储时，配色仍可在当前页面使用。
    }
    appearanceMenu.open = false;
    themeSummary.focus();
  });
}

appearanceMenu.addEventListener('keydown', (event) => {
  if (event.key === 'Escape' && appearanceMenu.open) {
    event.preventDefault();
    appearanceMenu.open = false;
    themeSummary.focus();
  }
});

function closeMenuOutside(event) {
  if (appearanceMenu.open && !appearanceMenu.contains(event.target)) appearanceMenu.open = false;
}
document.addEventListener('pointerdown', closeMenuOutside);
document.addEventListener('focusin', closeMenuOutside);

// 原生单选框只显示一行。让可见的选项名称随内容换行，同时保留原生菜单和键盘操作。
for (const select of document.querySelectorAll('#device-filter, .catalog-filters select, #poster-theme')) {
  const field = document.createElement('span');
  field.className = 'select-field';
  const value = document.createElement('span');
  value.setAttribute('aria-hidden', 'true');
  value.dir = 'auto';
  select.before(field);
  field.append(value, select);
  const update = () => { value.textContent = select.selectedOptions[0]?.text ?? ''; };
  select.addEventListener('change', update);
  select.addEventListener('input', update);
  // 导入、改名和翻译时，选项文字会在原控件内更新。
  new MutationObserver(update).observe(select, { childList: true, characterData: true, subtree: true });
  update();
}

// 导航在长译文或放大字号下会换行，锚点需要避开整个吸顶区域。
const header = document.querySelector('.site-header');
const headerRow = header.querySelector('.header-inner');
const actions = header.querySelector('.header-actions');
const download = actions.querySelector('.download-link');
const brand = header.querySelector('.brand');
const wordmark = brand.querySelector('span');
const logo = brand.querySelector('img');
const indicator = header.querySelector('.language-indicator');
const languageLabel = document.getElementById('language-name');

function updateHeaderLayout() {
  if (indicator.offsetWidth) {
    // 收起文字后仍可测量其宽度，窗口变宽或换成较短的语言时即可恢复。
    const actionGap = parseFloat(getComputedStyle(actions).columnGap);
    const actionsWidth = themeSummary.offsetWidth + actionGap + parseFloat(getComputedStyle(indicator).minInlineSize)
      + (download.hidden ? 0 : download.offsetWidth + actionGap);
    const brandWidth = logo.offsetWidth + parseFloat(getComputedStyle(brand).columnGap) + wordmark.offsetWidth;
    const available = headerRow.clientWidth - parseFloat(getComputedStyle(headerRow).columnGap) - actionsWidth;
    brand.classList.toggle('icon-only', available < brandWidth);
    indicator.classList.toggle('icon-only', available < brandWidth + languageLabel.offsetWidth);
  }
  root.style.setProperty('--header-height', `${header.offsetHeight}px`);
}
const headerObserver = new ResizeObserver(updateHeaderLayout);
for (const element of [header, headerRow, download, wordmark, languageLabel]) {
  headerObserver.observe(element);
}
updateHeaderLayout();

const navigation = [...document.querySelectorAll('.site-nav a[href^="#"]')].map((link) => ({
  id: link.hash.slice(1),
  link,
}));

function updateCurrentLocation() {
  const section = location.hash.slice(1);
  const current = navigation.find(({ id, link }) => id === section && !link.hidden) ?? navigation[0];
  for (const item of navigation) {
    if (item === current) {
      item.link.setAttribute('aria-current', 'location');
    } else {
      item.link.removeAttribute('aria-current');
    }
  }
}

window.addEventListener('hashchange', updateCurrentLocation);
updateCurrentLocation();
