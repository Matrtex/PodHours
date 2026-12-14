import { translate, localeEvent } from './locale.js';
import { viewEvent } from './navigation.js';

// 为所有独立文本/搜索/日期输入框包一层微容器，使其在开启结冰/积雪时呈现统一边框霜纹与顶部雪帽。
function wrapSnowInput(input) {
  if (!(input instanceof HTMLInputElement)) return;
  if (!['text', 'search', 'date', 'number', 'email', 'url', 'password'].includes(input.type)) return;
  if (input.classList.contains('menu-search')) return;
  if (input.parentElement?.classList.contains('snow-input-wrap')) return;
  const wrap = document.createElement('span');
  wrap.className = 'snow-input-wrap';
  input.before(wrap);
  wrap.append(input);
}

// 统一全站下拉选择器样式并提供可搜索液态玻璃悬浮面板（兼容弹窗 Top Layer 与动态插入的 <select>）。
let activeSelectController = null;
let selectSeq = 0;
const selectControllers = new WeakMap();

export function closeActiveSelect({ restoreFocus = false } = {}) {
  if (!activeSelectController) return;
  activeSelectController.close({ restoreFocus });
}

function createSearchIcon() {
  const ns = 'http://www.w3.org/2000/svg';
  const svg = document.createElementNS(ns, 'svg');
  svg.setAttribute('viewBox', '0 0 24 24');
  svg.setAttribute('fill', 'none');
  svg.setAttribute('stroke', 'currentColor');
  svg.setAttribute('stroke-width', '2');
  svg.setAttribute('aria-hidden', 'true');
  const circle = document.createElementNS(ns, 'circle');
  circle.setAttribute('cx', '11');
  circle.setAttribute('cy', '11');
  circle.setAttribute('r', '7');
  const line = document.createElementNS(ns, 'path');
  line.setAttribute('d', 'm20 20-3.5-3.5');
  line.setAttribute('stroke-linecap', 'round');
  svg.append(circle, line);
  return svg;
}

function enhanceSelect(select) {
  if (selectControllers.has(select)) return;
  const instanceId = ++selectSeq;

  const field = document.createElement('span');
  field.className = 'select-field';
  const trigger = document.createElement('button');
  trigger.type = 'button';
  trigger.className = 'select-trigger';
  trigger.setAttribute('aria-haspopup', 'listbox');
  trigger.setAttribute('aria-expanded', 'false');
  trigger.setAttribute('aria-controls', `podhours-listbox-${instanceId}`);

  const valueSpan = document.createElement('span');
  valueSpan.className = 'select-value';
  valueSpan.dir = 'auto';
  const chevron = document.createElement('span');
  chevron.className = 'select-chevron';
  chevron.setAttribute('aria-hidden', 'true');
  trigger.append(valueSpan, chevron);

  select.classList.add('select-native');
  select.tabIndex = -1;
  select.setAttribute('aria-hidden', 'true');
  select.before(field);
  field.append(trigger, select);

  const dropdown = document.createElement('div');
  dropdown.className = 'select-dropdown';
  dropdown.hidden = true;

  const searchWrap = document.createElement('div');
  searchWrap.className = 'menu-search-wrap';
  const searchInput = document.createElement('input');
  searchInput.type = 'search';
  searchInput.size = 1;
  searchInput.className = 'menu-search';
  searchInput.autocomplete = 'off';
  searchInput.spellcheck = false;
  searchInput.setAttribute('aria-controls', `podhours-listbox-${instanceId}`);
  searchWrap.append(createSearchIcon(), searchInput);

  const list = document.createElement('div');
  list.className = 'menu-list';
  list.id = `podhours-listbox-${instanceId}`;
  list.setAttribute('role', 'listbox');

  const emptyHint = document.createElement('p');
  emptyHint.className = 'menu-empty';
  emptyHint.hidden = true;

  dropdown.append(searchWrap, list, emptyHint);

  let isOpen = false;
  let optionButtons = [];
  let activeIndex = -1;

  const syncLocalizedLabels = () => {
    const placeholder = translate('搜索选项');
    searchInput.placeholder = placeholder;
    searchInput.setAttribute('aria-label', placeholder);
    emptyHint.textContent = translate('未找到匹配项');
  };

  const updateTrigger = () => {
    const selected = select.selectedOptions[0] ?? select.options[select.selectedIndex] ?? select.options[0];
    valueSpan.textContent = selected ? selected.textContent.trim() : '';
    trigger.disabled = select.disabled;
    const labelText = select.getAttribute('aria-label') || select.closest('label')?.firstChild?.textContent.trim();
    if (labelText) trigger.setAttribute('aria-label', [labelText, valueSpan.textContent].filter(Boolean).join(' · '));
  };

  const setActiveIndex = (nextIndex) => {
    const visible = optionButtons.filter((btn) => !btn.hidden && !btn.disabled);
    for (const btn of optionButtons) btn.classList.remove('is-active');
    if (!visible.length) {
      activeIndex = -1;
      searchInput.removeAttribute('aria-activedescendant');
      return;
    }
    const clamped = ((nextIndex % visible.length) + visible.length) % visible.length;
    activeIndex = clamped;
    const target = visible[clamped];
    target.classList.add('is-active');
    searchInput.setAttribute('aria-activedescendant', target.id);
    target.scrollIntoView({ block: 'nearest' });
  };

  const filterOptions = (rawQuery) => {
    const query = rawQuery.trim().toLowerCase();
    let visibleCount = 0;
    const groupVisibility = new Map();
    for (const btn of optionButtons) {
      const text = (btn.dataset.searchText || '').toLowerCase();
      const matched = !query || text.includes(query);
      btn.hidden = !matched;
      if (matched) {
        visibleCount += 1;
        if (btn.dataset.groupId) groupVisibility.set(btn.dataset.groupId, true);
      }
    }
    for (const header of list.querySelectorAll('.select-group-label')) {
      header.hidden = !groupVisibility.get(header.dataset.groupId);
    }
    emptyHint.hidden = visibleCount > 0;
    activeIndex = -1;
    if (visibleCount > 0 && query) {
      setActiveIndex(0);
    }
  };

  const buildList = () => {
    list.replaceChildren();
    optionButtons = [];
    let groupSeq = 0;

    let optSeq = 0;
    const appendOption = (option, groupId = '') => {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.id = `podhours-listbox-${instanceId}-opt-${++optSeq}`;
      btn.setAttribute('role', 'option');
      const label = option.textContent.trim();
      btn.textContent = label;
      btn.dir = 'auto';
      btn.disabled = option.disabled;
      btn.dataset.value = option.value;
      btn.dataset.searchText = `${label} ${option.value}`;
      if (groupId) btn.dataset.groupId = groupId;
      const isSelected = option.selected || option.value === select.value;
      btn.setAttribute('aria-selected', String(isSelected));
      btn.addEventListener('click', () => {
        if (btn.disabled) return;
        const changed = select.value !== option.value;
        select.value = option.value;
        updateTrigger();
        controller.close({ restoreFocus: true });
        if (changed) {
          select.dispatchEvent(new Event('input', { bubbles: true }));
          select.dispatchEvent(new Event('change', { bubbles: true }));
        }
      });
      optionButtons.push(btn);
      list.append(btn);
    };

    for (const child of select.children) {
      if (child.tagName === 'OPTGROUP') {
        const gid = `g-${++groupSeq}`;
        const label = document.createElement('div');
        label.className = 'select-group-label';
        label.dataset.groupId = gid;
        label.textContent = child.label;
        list.append(label);
        for (const opt of child.children) {
          if (opt.tagName === 'OPTION') appendOption(opt, gid);
        }
      } else if (child.tagName === 'OPTION') {
        appendOption(child);
      }
    }
  };

  const positionDropdown = () => {
    const rect = field.getBoundingClientRect();
    const margin = 12;
    const width = Math.max(rect.width, 224);
    const maxWidth = Math.min(360, window.innerWidth - margin * 2);
    const finalWidth = Math.min(width, maxWidth);
    const left = Math.max(margin, Math.min(rect.left, window.innerWidth - finalWidth - margin));

    dropdown.style.inlineSize = `${finalWidth}px`;
    dropdown.style.left = `${left}px`;

    const spaceBelow = window.innerHeight - rect.bottom - margin;
    const spaceAbove = rect.top - margin;
    const preferUp = spaceBelow < 220 && spaceAbove > spaceBelow;
    const availableHeight = Math.max(150, Math.min(350, (preferUp ? spaceAbove : spaceBelow) - 8));
    dropdown.style.maxBlockSize = `${availableHeight}px`;

    if (preferUp) {
      dropdown.style.top = 'auto';
      dropdown.style.bottom = `${Math.max(margin, window.innerHeight - rect.top + 8)}px`;
    } else {
      dropdown.style.bottom = 'auto';
      dropdown.style.top = `${Math.max(margin, rect.bottom + 8)}px`;
    }
  };

  const controller = {
    field,
    dropdown,
    updateTrigger,
    open() {
      if (isOpen || select.disabled) return;
      closeActiveSelect();
      isOpen = true;
      activeSelectController = controller;
      syncLocalizedLabels();
      buildList();
      searchInput.value = '';
      filterOptions('');

      const host = select.closest('dialog') || document.body;
      if (dropdown.parentElement !== host) host.append(dropdown);
      dropdown.hidden = false;
      positionDropdown();

      field.classList.add('is-open');
      trigger.setAttribute('aria-expanded', 'true');

      const selectedBtn = optionButtons.find((btn) => btn.getAttribute('aria-selected') === 'true');
      if (selectedBtn) selectedBtn.scrollIntoView({ block: 'nearest' });

      requestAnimationFrame(() => {
        if (isOpen) searchInput.focus({ preventScroll: true });
      });
    },
    close({ restoreFocus = false } = {}) {
      if (!isOpen) return;
      isOpen = false;
      if (activeSelectController === controller) activeSelectController = null;
      dropdown.hidden = true;
      dropdown.remove();
      list.replaceChildren();
      optionButtons = [];
      field.classList.remove('is-open');
      trigger.setAttribute('aria-expanded', 'false');
      searchInput.value = '';
      searchInput.removeAttribute('aria-activedescendant');
      if (restoreFocus) trigger.focus({ preventScroll: true });
    },
    reposition() {
      if (!field.isConnected) controller.close();
      else if (isOpen) positionDropdown();
    },
  };

  trigger.addEventListener('click', (event) => {
    event.preventDefault();
    if (isOpen) controller.close();
    else controller.open();
  });

  trigger.addEventListener('keydown', (event) => {
    if (event.key === 'ArrowDown' || event.key === 'ArrowUp' || event.key === 'Enter' || event.key === ' ') {
      event.preventDefault();
      controller.open();
    }
  });

  searchInput.addEventListener('input', () => filterOptions(searchInput.value));
  dropdown.addEventListener('keydown', (event) => {
    const visible = optionButtons.filter((btn) => !btn.hidden && !btn.disabled);
    if (event.key === 'Escape') {
      event.preventDefault();
      event.stopPropagation();
      if (searchInput.value) {
        searchInput.value = '';
        filterOptions('');
      } else {
        controller.close({ restoreFocus: true });
      }
      return;
    }
    if (event.key === 'ArrowDown') {
      event.preventDefault();
      setActiveIndex(activeIndex + 1);
    } else if (event.key === 'ArrowUp') {
      event.preventDefault();
      setActiveIndex(activeIndex <= 0 ? visible.length - 1 : activeIndex - 1);
    } else if (event.key === 'Home' && visible.length) {
      event.preventDefault();
      setActiveIndex(0);
    } else if (event.key === 'End' && visible.length) {
      event.preventDefault();
      setActiveIndex(visible.length - 1);
    } else if (event.key === 'Enter') {
      event.preventDefault();
      const target = activeIndex >= 0 ? visible[activeIndex] : visible[0];
      if (target) target.click();
    } else if (event.key === 'Tab') {
      controller.close();
    }
  });

  select.addEventListener('change', updateTrigger);
  select.addEventListener('input', updateTrigger);
  new MutationObserver(() => {
    updateTrigger();
    if (isOpen) {
      buildList();
      filterOptions(searchInput.value);
    }
  }).observe(select, {
    childList: true,
    characterData: true,
    subtree: true,
    attributes: true,
    attributeFilter: ['disabled'],
  });

  selectControllers.set(select, controller);
  updateTrigger();
}

// 表单创建时只增强所属子树，图表、目录等高频渲染无需扫描整个文档。
export function enhanceControls(root) {
  for (const input of root.querySelectorAll('input')) wrapSnowInput(input);
  for (const select of root.querySelectorAll('select')) enhanceSelect(select);
}

document.addEventListener(
  'close',
  (event) => {
    if (activeSelectController && event.target.contains(activeSelectController.field)) closeActiveSelect();
  },
  true
);
window.addEventListener(viewEvent, () => closeActiveSelect());
window.addEventListener('podhours:workspace-locked', () => closeActiveSelect());

document.addEventListener('pointerdown', (event) => {
  if (!activeSelectController) return;
  if (activeSelectController.field.contains(event.target) || activeSelectController.dropdown.contains(event.target))
    return;
  closeActiveSelect();
});

window.addEventListener('resize', () => activeSelectController?.reposition(), { passive: true });
window.addEventListener('scroll', () => activeSelectController?.reposition(), { passive: true, capture: true });
window.addEventListener(localeEvent, () => {
  closeActiveSelect();
  for (const select of document.querySelectorAll('select')) {
    selectControllers.get(select)?.updateTrigger();
  }
});
