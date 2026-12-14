// 头部配色、全球节日主题、冬季特效与异形屏手动适配菜单组件
const BASE_THEMES = [
  ['system', 'system auto follow device 跟随设备 自动 默认', '跟随设备', true],
  ['white', 'white light aurora 极光白 浅色 白色 亮', '极光白', false],
  ['frost', 'frost ice blue light glacier 冰川蓝 浅色 雪 蓝', '冰川蓝', false],
  ['sakura', 'sakura pink rose light 樱花雾 浅色 粉色', '樱花雾', false],
  ['lavender', 'lavender purple violet light 薰衣草 浅色 紫色', '薰衣草', false],
  ['mint', 'mint green cyan light 薄荷冰 浅色 绿色', '薄荷冰', false],
  ['graphite', 'graphite dark black grey 石墨黑 深色 暗黑', '石墨黑', false],
  ['ocean', 'ocean deep sea blue dark 深海蓝 深色 蓝色', '深海蓝', false],
  ['plum', 'plum twilight purple dark 暮色紫 深色 紫色', '暮色紫', false],
  ['midnight', 'midnight indigo blue dark 午夜靛 深色 靛蓝', '午夜靛', false],
  ['forest', 'forest pine green emerald dark 松林绿 深色 绿色', '松林绿', false],
  ['amber', 'amber gold warm dark 琥珀金 深色 金色 橙', '琥珀金', false],
  ['rose', 'rose burgundy pink dark 玫瑰夜 深色 玫红 粉色 粉', '玫瑰夜', false],
];

const HOLIDAY_THEMES = [
  ['christmas', 'christmas holiday xmas tree 圣诞 圣诞夜 圣诞节 圣诞树', '圣诞夜'],
  ['newyear', 'new year eve fireworks countdown 元旦 跨年 新年', '元旦跨年'],
  ['orthodox', 'orthodox christmas winter star 东正圣诞 冬日星夜 东欧', '冬日星夜'],
  ['spring', 'spring festival lunar new year 春节 农历新年 除夕 新年 红灯笼', '农历春节'],
  ['valentine', 'valentine qixi romance love heart rose 情人节 七夕 浪漫', '情人节 / 七夕'],
  ['lantern', 'lantern festival yuanxiao 元宵灯会 元宵节 汤圆 花灯', '元宵灯会'],
  ['stpatrick', 'st patrick ireland clover shamrock 圣帕特里克节 绿叶 爱尔兰', '圣帕特里克节'],
  ['sakurafest', 'sakura hanami cherry blossom spring 樱花花见季 樱花节 日本', '樱花花见季'],
  ['easter', 'easter earth day egg spring 复活节 世界地球日 彩蛋', '复活节 / 地球日'],
  ['musicday', 'world music day fete musique 国际音乐日 音乐节', '国际音乐日'],
  ['duanwu', 'dragon boat duanwu zongzi 端午节 龙舟 粽子', '端午节'],
  ['midautumn', 'mid autumn mooncake chuseok 中秋节 赏月 玉兔 秋夕', '中秋节'],
  ['halloween', 'halloween pumpkin spooky october 万圣夜 万圣节 南瓜灯', '万圣夜'],
  ['thanksgiving', 'thanksgiving autumn maple harvest 感恩节 枫叶 金秋', '感恩节'],
  ['eid', 'eid mubarak fitr adha crescent star 开斋节 古尔邦节 星月夜', '开斋 · 星月夜'],
];

const GLASS_PRESETS = [
  ['solid', 15, '凝实', false],
  ['balanced', 55, '均衡', true],
  ['clear', 88, '通透', false],
];

const INSET_PRESETS = [
  ['standard', '标准', true],
  ['cutout', '挖孔加宽', false],
  ['rcorner', '大 R 角 / 曲面', false],
  ['compact', '紧凑贴边', false],
];

const INSET_SLIDERS = [
  ['display-top-val', 'display-top-range', '顶部避让（刘海 / 挖孔）', 48],
  ['display-bottom-val', 'display-bottom-range', '底部避让（手势条）', 40],
  ['display-side-val', 'display-side-range', '左右避让（横屏挖孔 / 曲面）', 44],
  ['display-corner-val', 'display-corner-range', '四角 R 角安全弧度', 32],
];

const CHEVRON_ICON = (
  <svg
    className="winter-chevron"
    aria-hidden="true"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    strokeWidth="2"
    strokeLinecap="round"
    strokeLinejoin="round"
  >
    <path d="m9 18 6-6-6-6" />
  </svg>
);

export default function ThemeMenus() {
  return (
    <details className="appearance-menu" id="appearance-menu">
      <summary aria-label="更改网页配色" title="更改网页配色" aria-expanded="false" aria-controls="theme-list">
        <svg
          aria-hidden="true"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.7"
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <path d="M12 3a9 9 0 1 0 0 18h1.5a1.5 1.5 0 0 0 1-2.6 1.5 1.5 0 0 1 1-2.6H17a4 4 0 0 0 4-4C21 7 17 3 12 3Z" />
          <path d="M7.5 12h.01M10 7.5h.01M14.5 7.8h.01M17 11.5h.01" strokeWidth="2.5" />
        </svg>
      </summary>
      <div className="appearance-options" role="group" aria-label="网页配色">
        <div className="menu-search-wrap">
          <svg
            aria-hidden="true"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            strokeWidth="2"
            strokeLinecap="round"
            strokeLinejoin="round"
          >
            <circle cx="11" cy="11" r="7" />
            <path d="m20 20-3.5-3.5" />
          </svg>
          <input
            id="theme-search"
            type="search"
            className="menu-search"
            placeholder="搜索配色"
            aria-label="搜索配色"
            autoComplete="off"
          />
        </div>
        <div className="menu-list theme-grid" id="theme-list">
          {BASE_THEMES.map(([key, tags, label, pressed]) => (
            <button
              key={key}
              type="button"
              data-theme-choice={key}
              data-search-tags={tags}
              aria-pressed={String(pressed)}
            >
              <i aria-hidden="true" />
              <span>{label}</span>
            </button>
          ))}
        </div>

        <details className="winter-collapse holiday-collapse" id="holiday-collapse">
          <summary className="winter-section-head" aria-expanded="false" aria-controls="holiday-panel">
            <span className="winter-section-title">
              {CHEVRON_ICON}
              <span>全球节日主题</span>
            </span>
            <span id="holiday-auto-chip" className="holiday-badge-chip" hidden />
          </summary>
          <div className="holiday-panel" id="holiday-panel">
            <div className="winter-toggles">
              <button type="button" id="auto-holiday-toggle" className="winter-toggle" aria-pressed="true">
                <svg
                  aria-hidden="true"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.8"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <rect x="3" y="4" width="18" height="18" rx="2" />
                  <path d="M16 2v4M8 2v4M3 10h18" />
                  <path d="m9 16 2 2 4-4" />
                </svg>
                <span>按节日日期自动切换</span>
                <em className="winter-switch-dot" aria-hidden="true" />
              </button>
            </div>
            <div className="menu-list theme-grid holiday-grid" id="holiday-list">
              {HOLIDAY_THEMES.map(([key, tags, label]) => (
                <button key={key} type="button" data-theme-choice={key} data-search-tags={tags} aria-pressed="false">
                  <i aria-hidden="true" />
                  <span>{label}</span>
                </button>
              ))}
            </div>
          </div>
        </details>
        <p className="menu-empty" id="theme-empty" hidden>
          未找到匹配项
        </p>

        <div className="appearance-divider" role="separator" />
        <details className="winter-collapse" id="winter-collapse">
          <summary className="winter-section-head" aria-expanded="false" aria-controls="winter-toggles-panel">
            <span className="winter-section-title">
              {CHEVRON_ICON}
              <span>冬季特效</span>
            </span>
            <button type="button" id="winter-all-toggle" className="winter-all-btn">
              全部关闭
            </button>
          </summary>
          <div className="winter-toggles" id="winter-toggles-panel">
            <button
              type="button"
              id="winter-snowfall-toggle"
              className="winter-toggle"
              data-winter-part="snowfall"
              aria-pressed="true"
            >
              <svg
                aria-hidden="true"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                strokeWidth="1.8"
                strokeLinecap="round"
                strokeLinejoin="round"
              >
                <path d="M12 2v20M4.93 7l14.14 10M19.07 7 4.93 17M9 4l3 3 3-3M9 20l3-3 3 3" />
              </svg>
              <span>雪花飘落</span>
              <em className="winter-switch-dot" aria-hidden="true" />
            </button>
            <button
              type="button"
              id="winter-frost-toggle"
              className="winter-toggle"
              data-winter-part="frost"
              aria-pressed="true"
            >
              <svg
                aria-hidden="true"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                strokeWidth="1.8"
                strokeLinecap="round"
                strokeLinejoin="round"
              >
                <path d="m12 2 2.4 5.2L20 9.6l-5.6 2.4L12 17.2 9.6 12 4 9.6l5.6-2.4Z" />
                <path d="M5 19l2-2m12 2-2-2" />
              </svg>
              <span>边缘结冰</span>
              <em className="winter-switch-dot" aria-hidden="true" />
            </button>
            <button
              type="button"
              id="winter-snowcap-toggle"
              className="winter-toggle"
              data-winter-part="snowcap"
              aria-pressed="true"
            >
              <svg
                aria-hidden="true"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                strokeWidth="1.8"
                strokeLinecap="round"
                strokeLinejoin="round"
              >
                <path d="M3 16c2-5 5-8 9-8s7 3 9 8" />
                <path d="M3 16c2.5 1.8 5 1.8 7.5 0s5-1.8 7.5 0 3.5 1 3 0" />
              </svg>
              <span>顶部积雪</span>
              <em className="winter-switch-dot" aria-hidden="true" />
            </button>
          </div>
        </details>

        <details className="winter-collapse" id="glass-opacity-collapse">
          <summary className="winter-section-head" aria-expanded="false" aria-controls="glass-opacity-panel">
            <span className="winter-section-title">
              {CHEVRON_ICON}
              <span>液态玻璃通透度</span>
            </span>
            <span id="glass-opacity-badge" className="display-insets-badge">
              55%
            </span>
          </summary>
          <div className="display-insets-panel" id="glass-opacity-panel">
            <div className="display-preset-row glass-preset-row" role="group" aria-label="液态玻璃通透预设">
              {GLASS_PRESETS.map(([key, pct, label, pressed]) => (
                <button
                  key={key}
                  type="button"
                  className="display-preset-btn"
                  data-glass-preset={key}
                  data-glass-pct={pct}
                  aria-pressed={String(pressed)}
                >
                  {label}
                </button>
              ))}
            </div>
            <label className="display-slider-row">
              <span className="display-slider-head">
                <span>通透程度</span>
                <output id="glass-opacity-val">55%</output>
              </span>
              <input
                id="glass-opacity-range"
                className="display-slider-input"
                type="range"
                min="0"
                max="100"
                step="1"
                defaultValue="55"
              />
            </label>
            <div className="display-actions-row">
              <span className="muted glass-opacity-hint">向左凝实护眼 · 向右晶莹通透</span>
              <button type="button" id="glass-opacity-reset" className="winter-all-btn">
                恢复默认
              </button>
            </div>
          </div>
        </details>

        <details className="winter-collapse" id="display-insets-collapse">
          <summary className="winter-section-head" aria-expanded="false" aria-controls="display-insets-panel">
            <span className="winter-section-title">
              {CHEVRON_ICON}
              <span>异形屏与边距</span>
            </span>
            <span id="display-insets-badge" className="display-insets-badge">
              自动
            </span>
          </summary>
          <div className="display-insets-panel" id="display-insets-panel">
            <p id="display-insets-probe" className="display-probe-note">
              已启用系统自动安全区与 R 角避让
            </p>
            <div className="winter-toggles">
              <button type="button" id="display-auto-toggle" className="winter-toggle" aria-pressed="true">
                <svg
                  aria-hidden="true"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.8"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <rect x="4" y="2" width="16" height="20" rx="4" />
                  <path d="M9 5h6" />
                </svg>
                <span>自动适配刘海/挖孔/R角</span>
                <em className="winter-switch-dot" aria-hidden="true" />
              </button>
            </div>
            <div className="display-preset-row" role="group" aria-label="异形屏适配预设">
              {INSET_PRESETS.map(([key, label, pressed]) => (
                <button
                  key={key}
                  type="button"
                  className="display-preset-btn"
                  data-display-preset={key}
                  aria-pressed={String(pressed)}
                >
                  {label}
                </button>
              ))}
            </div>
            {INSET_SLIDERS.map(([outId, inputId, label, max]) => (
              <label key={inputId} className="display-slider-row">
                <span className="display-slider-head">
                  <span>{label}</span>
                  <output id={outId}>0 px</output>
                </span>
                <input
                  id={inputId}
                  className="display-slider-input"
                  type="range"
                  min="0"
                  max={max}
                  step="2"
                  defaultValue="0"
                />
              </label>
            ))}
            <div className="display-actions-row">
              <button type="button" id="display-preview-btn" className="winter-all-btn">
                预览安全框
              </button>
              <button type="button" id="display-reset-btn" className="winter-all-btn">
                恢复默认
              </button>
            </div>
          </div>
        </details>

        <div className="winter-toggles">
          <button type="button" id="minimal-effects-toggle" className="winter-toggle" aria-pressed="false">
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.8"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <path d="M13 2 3 14h9l-1 8 10-12h-9l1-8z" />
            </svg>
            <span>极简省电（停动效）</span>
            <em className="winter-switch-dot" aria-hidden="true" />
          </button>
        </div>
      </div>
    </details>
  );
}
