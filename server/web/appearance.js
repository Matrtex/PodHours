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

const navigation = ['import', 'report', 'catalog', 'leaderboard'].map((id) => ({
  id,
  link: document.getElementById(`${id}-nav`),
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
