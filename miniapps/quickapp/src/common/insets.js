// 快应用异形屏（刘海 / 挖孔 / 物理 R 角）自动探测与手动微调持久化
import device from '@system.device';
import storage from '@system.storage';

const KEY = 'podhours-qa-insets-v1';
export const DEFAULTS = { mode: 'auto', top: 0, bottom: 0, side: 0, corner: 0 };
export const PRESETS = {
  standard: { top: 0, bottom: 0, side: 0, corner: 0 },
  cutout: { top: 16, bottom: 0, side: 8, corner: 8 },
  curved: { top: 8, bottom: 12, side: 20, corner: 26 },
  compact: { top: -10, bottom: -12, side: 0, corner: 0 },
};

export function loadInsets() {
  return new Promise((resolve) => {
    storage.get({
      key: KEY,
      success(raw) {
        try {
          resolve({ ...DEFAULTS, ...(raw ? JSON.parse(raw) : {}) });
        } catch {
          resolve({ ...DEFAULTS });
        }
      },
      fail() {
        resolve({ ...DEFAULTS });
      },
    });
  });
}

export function saveInsets(prefs) {
  storage.set({ key: KEY, value: JSON.stringify({ ...DEFAULTS, ...prefs }) });
}

// 快应用基于 750px 设计稿缩放，把系统状态栏高度换算到设计稿像素并叠加手调值
export function measureInsets(prefs) {
  const p = { ...DEFAULTS, ...prefs };
  return new Promise((resolve) => {
    device.getInfo({
      success(info) {
        const auto = p.mode !== 'manual';
        const scale = info.screenWidth ? 750 / info.screenWidth : 2;
        const autoTop = auto ? Math.round((info.statusBarHeight || 28) * scale) : 48;
        const corner = Math.max(0, Math.min(60, Number(p.corner) || 0));
        const top = Math.max(0, autoTop + (Number(p.top) || 0));
        const bottom = Math.max(0, (auto ? 32 : 0) + (Number(p.bottom) || 0));
        const side = Math.max(0, (Number(p.side) || 0) + Math.round(corner * 0.5));
        resolve({
          top,
          bottom,
          side,
          corner,
          source: `${info.brand || 'QuickApp'} 安全区`,
        });
      },
      fail() {
        resolve({ top: 64, bottom: 32, side: 0, corner: 0, source: '快应用默认安全区' });
      },
    });
  });
}
