// 异形屏 / 胶囊按钮 / 物理 R 角自动识别 + 手动微调，结果供所有页面的自定义导航栏与内容边距使用。
var platform = require('./platform');

var KEY = 'podhours-insets-v1';
var DEFAULTS = { mode: 'auto', top: 0, bottom: 0, side: 0, corner: 0 };
var PRESETS = {
  standard: { top: 0, bottom: 0, side: 0, corner: 0 },
  cutout: { top: 8, bottom: 0, side: 4, corner: 4 },
  curved: { top: 4, bottom: 6, side: 10, corner: 14 },
  compact: { top: -6, bottom: -8, side: 0, corner: 0 },
};

function loadInsets() {
  return Object.assign({}, DEFAULTS, platform.getStorage(KEY, {}));
}

function saveInsets(prefs) {
  platform.setStorage(KEY, Object.assign({}, DEFAULTS, prefs));
}

function clamp(value, min, max) {
  return Math.min(max, Math.max(min, Number(value) || 0));
}

// 根据系统安全区与胶囊位置计算导航栏和内容区的避让尺寸（单位 px）
function measure(prefs) {
  var p = Object.assign({}, DEFAULTS, prefs);
  var info = platform.windowInfo();
  var btn = platform.menuButton();
  var auto = p.mode !== 'manual';
  var width = info.windowWidth || 375;
  var screenHeight = info.screenHeight || info.windowHeight || 667;
  var statusBar = info.statusBarHeight || 20;
  var safe = info.safeArea || { top: statusBar, bottom: screenHeight, left: 0, right: width };

  var gap = btn ? Math.max(4, btn.top - statusBar) : 6;
  var navHeight = btn ? btn.height + gap * 2 : 44;
  var top = Math.max(0, (auto ? Math.max(statusBar, safe.top || 0) : 24) + p.top);
  var autoSide = auto ? Math.max(safe.left || 0, width - (safe.right || width)) : 0;
  var corner = clamp(p.corner, 0, 40);
  var side = Math.max(0, autoSide + p.side + Math.round(corner * 0.5));
  var autoBottom = auto ? Math.max(0, screenHeight - (safe.bottom || screenHeight)) : 0;
  var capsuleRight = btn ? Math.max(0, width - btn.left) + 8 : 16;

  return {
    top: top,
    navHeight: navHeight,
    headerTotal: top + navHeight,
    side: side,
    bottom: Math.max(0, autoBottom + p.bottom),
    corner: corner,
    capsuleRight: Math.max(capsuleRight, side + 12),
    source: btn ? '胶囊按钮 + 系统安全区' : '系统安全区',
    mode: p.mode,
  };
}

// 页面混入：注入 ins 数据并在每次显示时重新测量（横竖屏 / 手动调整后立即生效）
function withInsets(options) {
  var onShow = options.onShow;
  options.data = Object.assign({ ins: measure(loadInsets()) }, options.data || {});
  options.onShow = function () {
    this.setData({ ins: measure(loadInsets()) });
    if (onShow) onShow.call(this);
  };
  if (!options.goBack)
    options.goBack = function () {
      platform.navigateBack();
    };
  return options;
}

module.exports = {
  DEFAULTS: DEFAULTS,
  PRESETS: PRESETS,
  loadInsets: loadInsets,
  saveInsets: saveInsets,
  measure: measure,
  withInsets: withInsets,
  clamp: clamp,
};
