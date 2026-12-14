// 顶部液态玻璃导航栏：品牌标志、主视图导航、语言选择器、外观菜单与圣诞彩灯
import ThemeMenus from './ThemeMenus';

const XMAS_BULBS = [
  ['xmas-bulb-a', 75, 9, 3.4, '#e63946'],
  ['xmas-bulb-b', 150, 5, 3.2, '#ffd166'],
  ['xmas-bulb-c', 225, 9, 3.4, '#2ec47c'],
  ['xmas-bulb-a', 300, 5, 3.2, '#ffd166'],
  ['xmas-bulb-b', 375, 9, 3.4, '#e63946'],
  ['xmas-bulb-c', 450, 5, 3.2, '#7ce8d3'],
  ['xmas-bulb-a', 525, 9, 3.4, '#ffd166'],
  ['xmas-bulb-b', 600, 5, 3.2, '#e63946'],
  ['xmas-bulb-c', 675, 9, 3.4, '#ffd166'],
  ['xmas-bulb-a', 750, 5, 3.2, '#2ec47c'],
  ['xmas-bulb-b', 825, 9, 3.4, '#e63946'],
  ['xmas-bulb-c', 900, 5, 3.2, '#ffd166'],
  ['xmas-bulb-a', 975, 9, 3.4, '#7ce8d3'],
  ['xmas-bulb-b', 1050, 5, 3.2, '#ffd166'],
  ['xmas-bulb-c', 1125, 9, 3.4, '#e63946'],
];

export default function SiteHeader({ assetBase = '/assets' }) {
  return (
    <header className="site-header">
      <div className="container header-inner">
        <a className="brand" href="/" aria-label="PodHours 首页">
          <span className="brand-mark">
            <svg className="brand-santa-hat" aria-hidden="true" viewBox="0 0 28 24" fill="none">
              <path d="M5 17 C6 8 13 3 21 6 C23 7 24 10 22 12 C18 11 16 14 17 17 Z" fill="#c92030" />
              <rect x="3" y="16" width="17" height="4.5" rx="2.2" fill="#fcfaf4" />
              <circle cx="23.5" cy="12" r="2.8" fill="#fcfaf4" />
            </svg>
            <img src={`${assetBase}/images/favicon.svg`} width="28" height="28" alt="" />
          </span>
          <span className="brand-name">PodHours</span>
        </a>
        <nav className="site-nav" aria-label="主要导航">
          <span className="nav-indicator" aria-hidden="true" />
          <a href="/" id="import-nav" aria-current="page">
            工作台
          </a>
          <a href="/report" id="report-nav" hidden>
            报告
          </a>
          <a href="/catalog" id="catalog-nav">
            设备目录
          </a>
          <a href="/tools" id="tools-nav">
            耳机工具
          </a>
          <a href="/leaderboard" id="leaderboard-nav">
            排行榜
          </a>
          <a href="/downloads" id="downloads-nav">
            下载
          </a>
        </nav>
        <div className="header-actions">
          <button
            type="button"
            id="pwa-install-btn"
            className="button button-secondary button-small glass-icon-action icon-only"
            hidden
            aria-label="安装轻应用"
            title="安装轻应用"
          >
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <rect x="4" y="2" width="16" height="20" rx="3" />
              <path d="M12 7v7m0 0-3-3m3 3 3-3M9 18h6" />
            </svg>
          </button>
          <a
            className="button button-secondary button-small download-link icon-only"
            href="/downloads"
            aria-label="下载应用"
            title="下载应用"
          >
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4M7 10l5 5 5-5m-5 5V3" />
            </svg>
          </a>
          <details className="language-picker" id="language-picker">
            <summary
              className="language-indicator icon-only"
              aria-label="网页语言"
              title="网页语言"
              aria-expanded="false"
              aria-controls="language-list"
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
                <circle cx="12" cy="12" r="10" />
                <path d="M12 2a14.5 14.5 0 0 0 0 20 14.5 14.5 0 0 0 0-20M2 12h20" />
              </svg>
            </summary>
            <div className="language-options" role="group" aria-label="网页语言">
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
                  id="language-search"
                  type="search"
                  className="menu-search"
                  placeholder="搜索语言"
                  aria-label="搜索语言"
                  autoComplete="off"
                />
              </div>
              <div className="menu-list" id="language-list">
                <button
                  type="button"
                  data-language=""
                  data-search-tags="auto system follow browser 跟随浏览器 自动 默认"
                  aria-pressed="true"
                >
                  <span>跟随浏览器</span>
                </button>
              </div>
              <p className="menu-empty" id="language-empty" hidden>
                未找到匹配项
              </p>
            </div>
          </details>
          <ThemeMenus />
        </div>
      </div>
      <div className="christmas-garland" aria-hidden="true">
        <svg aria-hidden="true" viewBox="0 0 1200 20" preserveAspectRatio="none" fill="none">
          <path
            d="M0 3 Q75 11 150 3 T300 3 T450 3 T600 3 T750 3 T900 3 T1050 3 T1200 3"
            stroke="rgba(46,196,124,0.42)"
            strokeWidth="1.6"
          />
          {XMAS_BULBS.map(([cls, cx, cy, r, fill]) => (
            <circle key={cx} className={cls} cx={cx} cy={cy} r={r} fill={fill} />
          ))}
        </svg>
      </div>
      <div id="festival-header-decor" className="festival-header-decor" aria-hidden="true" />
    </header>
  );
}
