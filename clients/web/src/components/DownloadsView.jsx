// 官网独立多平台下载页（参考微信官网双排入口、iOS 原地二维码、Android 32/64 位弹窗及 GitHub 生态矩）。

const REPO_URL = 'https://github.com/Matrtex/PodHours-PodsStats';
const RELEASES_URL = `${REPO_URL}/releases`;

const PRIMARY_PLATFORMS = [
  {
    id: 'android',
    name: 'Android',
    badge: '32 / 64 位原生',
    icon: (
      <svg aria-hidden="true" viewBox="0 0 24 24" fill="currentColor">
        <path d="M17.6 9.48l1.84-3.18a.5.5 0 0 0-.86-.5l-1.88 3.25a11.4 11.4 0 0 0-9.4 0L5.42 5.8a.5.5 0 0 0-.86.5L6.4 9.48A10.78 10.78 0 0 0 1 18h22a10.78 10.78 0 0 0-5.4-8.52ZM7.5 14.5a1.15 1.15 0 1 1 0-2.3 1.15 1.15 0 0 1 0 2.3Zm9 0a1.15 1.15 0 1 1 0-2.3 1.15 1.15 0 0 1 0 2.3Z" />
      </svg>
    ),
  },
  {
    id: 'ios',
    name: 'iOS',
    badge: 'iPhone / iPad',
    icon: (
      <svg aria-hidden="true" viewBox="0 0 24 24" fill="currentColor">
        <path d="M16.37 12.62c-.02-2.25 1.84-3.34 1.92-3.39-1.05-1.53-2.68-1.74-3.26-1.77-1.37-.14-2.7.82-3.4.82-.71 0-1.79-.8-2.95-.78-1.51.02-2.91.89-3.68 2.25-1.59 2.75-.41 6.81 1.12 9.04.76 1.09 1.65 2.31 2.82 2.27 1.14-.05 1.57-.73 2.95-.73 1.37 0 1.77.73 2.96.7 1.23-.02 2-.1 2.74-2.22.88-1.26 1.24-2.49 1.26-2.55-.03-.01-2.46-.95-2.48-3.64ZM14.13 5.95c.62-.76 1.04-1.8.93-2.85-.9.04-2.01.6-2.65 1.36-.57.66-1.08 1.73-.94 2.75 1 .08 2.03-.5 2.66-1.26Z" />
      </svg>
    ),
  },
  {
    id: 'harmonyos',
    name: 'HarmonyOS',
    badge: 'ArkTS / 元服务',
    icon: (
      <svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.9">
        <rect x="3" y="4" width="18" height="16" rx="4.5" />
        <path
          d="M8 10v4m4-4v4m-4-2h4m3-1.5a1.5 1.5 0 0 1 1.5 1.5v1a1.5 1.5 0 0 1-3 0v-1A1.5 1.5 0 0 1 15 10.5Z"
          strokeLinecap="round"
        />
      </svg>
    ),
  },
  {
    id: 'windows',
    name: 'Windows',
    badge: '64 / 32 位双架构',
    icon: (
      <svg aria-hidden="true" viewBox="0 0 24 24" fill="currentColor">
        <path d="M3 5.45 10.94 4.35v7.15H3V5.45Zm8.9-1.24L21 2.9v8.6h-9.1V4.21ZM3 12.5h7.94v7.15L3 18.55V12.5Zm8.9 0H21v8.6l-9.1-1.31V12.5Z" />
      </svg>
    ),
  },
  {
    id: 'macos',
    name: 'macOS',
    badge: 'Apple / Intel',
    icon: (
      <svg
        aria-hidden="true"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <rect x="2.5" y="4" width="19" height="13" rx="2.5" />
        <path d="M8 20h8M10 17v3m4-3v3" />
      </svg>
    ),
  },
  {
    id: 'linux',
    name: 'Linux',
    badge: 'AppImage x64',
    icon: (
      <svg
        aria-hidden="true"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <path d="M12 3c-2.6 0-4.2 1.9-4.2 4.6 0 1.4-.7 2.8-1.8 4.4-1.3 1.9-1.8 4.2-.6 6 1 1.4 3.2 2 6.6 2s5.6-.6 6.6-2c1.2-1.8.7-4.1-.6-6-1.1-1.6-1.8-3-1.8-4.4C16.2 4.9 14.6 3 12 3Z" />
        <circle cx="10.2" cy="7.5" r="0.8" fill="currentColor" />
        <circle cx="13.8" cy="7.5" r="0.8" fill="currentColor" />
        <path d="M10.4 10c1 .7 2.2.7 3.2 0" />
      </svg>
    ),
  },
  {
    id: 'web',
    name: '网页工作台',
    badge: '浏览器 / PWA',
    icon: (
      <svg
        aria-hidden="true"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <circle cx="12" cy="12" r="9.5" />
        <path d="M2.8 12h18.4M12 2.5a13.5 13.5 0 0 0 0 19 13.5 13.5 0 0 0 0-19" />
      </svg>
    ),
  },
];

const SECONDARY_PLATFORMS = [
  {
    id: 'watchos',
    name: 'Apple Watch 版',
    icon: (
      <svg
        aria-hidden="true"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <rect x="6.5" y="6" width="11" height="12" rx="3" />
        <path d="M9 6V3h6v3M9 18v3h6v-3" />
      </svg>
    ),
  },
  {
    id: 'wearos',
    name: 'Wear OS 手表版',
    icon: (
      <svg
        aria-hidden="true"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <circle cx="12" cy="12" r="6" />
        <path d="M9.5 6.4 10 3h4l.5 3.4M9.5 17.6 10 21h4l.5-3.4M12 9.5v2.7l1.8 1.2" />
      </svg>
    ),
  },
  {
    id: 'visionos',
    name: 'visionOS 空间版',
    icon: (
      <svg
        aria-hidden="true"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <path d="M3 11.5C3 8.8 5.2 7 8 7h8c2.8 0 5 1.8 5 4.5 0 2.5-1.5 4.5-4 4.5-1.6 0-2.7-.8-3.8-2-.6-.6-1.8-.6-2.4 0-1.1 1.2-2.2 2-3.8 2-2.5 0-4-2-4-4.5Z" />
      </svg>
    ),
  },
  {
    id: 'miniapps',
    name: '小程序 / 轻应用',
    icon: (
      <svg
        aria-hidden="true"
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <rect x="3" y="3" width="8" height="8" rx="2.5" />
        <rect x="13" y="3" width="8" height="8" rx="2.5" />
        <rect x="3" y="13" width="8" height="8" rx="2.5" />
        <rect x="13" y="13" width="8" height="8" rx="2.5" />
      </svg>
    ),
  },
];

const GITHUB_CARDS = [
  {
    key: 'repo',
    title: 'GitHub 开源仓库',
    desc: '浏览全平台源码、Apple / Android / Electron 工程配置与提交记录',
    href: REPO_URL,
  },
  {
    key: 'releases',
    title: 'GitHub Releases 发行版',
    desc: '获取全部历史版本安装包、32/64 位 APK、AAB 与 SHA256SUMS 校验文件',
    href: RELEASES_URL,
  },
  {
    key: 'wiki',
    title: 'GitHub Wiki 使用手册',
    desc: '查阅数据导出步骤、iOS / Android 自签打包、私有部署与云端 AI 配置指南',
    href: `${REPO_URL}/wiki`,
  },
  {
    key: 'issues',
    title: '问题反馈与讨论',
    desc: '提交设备型号补充申请、Bug 报告或查看功能路线图',
    href: `${REPO_URL}/issues`,
  },
];

export default function DownloadsView({ assetBase = '/assets' }) {
  return (
    <section id="downloads" className="container view-section app-view downloads-view" hidden tabIndex={-1}>
      <div className="glass-panel downloads-hero">
        <div className="downloads-hero-head">
          <div className="downloads-brand-lockup">
            <img src={`${assetBase}/images/favicon.svg`} width="48" height="48" alt="" />
            <div>
              <h1>PodHours / PodsStats 下载中心</h1>
              <p className="hero-subtitle">
                全端原生开源免费（仅限非商用），原始健康数据绝不离开本机。优先探测 GitHub 直连下载，不可达时自动跳转
                Release 页面。
              </p>
            </div>
          </div>
          <div className="downloads-hero-meta">
            <span id="downloads-latest-badge" className="downloads-version-pill">
              v3.3.0
            </span>
            <a
              className="button button-secondary button-small"
              href={REPO_URL}
              target="_blank"
              rel="noopener noreferrer"
            >
              GitHub 源码
            </a>
            <a
              className="button button-secondary button-small"
              href={RELEASES_URL}
              target="_blank"
              rel="noopener noreferrer"
            >
              全部 Releases
            </a>
          </div>
        </div>

        <div className="downloads-updates-strip" aria-label="近期更新动态">
          <ul id="downloads-updates-list" className="downloads-updates-list" />
          <button id="downloads-more-changelog" type="button" className="downloads-more-link">
            更多更新日志 ›
          </button>
        </div>

        <div className="downloads-primary-grid" role="tablist" aria-label="主要系统与客户端平台">
          {PRIMARY_PLATFORMS.map((item) => (
            <button
              key={item.id}
              type="button"
              id={`downloads-circle-${item.id}`}
              className="downloads-circle-btn"
              data-dl-platform={item.id}
              role="tab"
              aria-selected={item.id === 'windows' ? 'true' : 'false'}
            >
              <span className="downloads-detected-pill" hidden>
                当前设备
              </span>
              {item.id === 'ios' ? (
                <span className="downloads-ios-flip">
                  <span className="downloads-circle-face downloads-ios-front">
                    <span className="downloads-circle-icon">{item.icon}</span>
                    <span className="downloads-circle-name">{item.name}</span>
                  </span>
                  <span className="downloads-circle-face downloads-ios-qr-face" hidden>
                    <span id="downloads-ios-inline-qr" className="downloads-inline-qr" />
                    <span className="downloads-circle-name">扫描二维码下载</span>
                  </span>
                </span>
              ) : (
                <>
                  <span className="downloads-circle-icon">{item.icon}</span>
                  <span className="downloads-circle-name">{item.name}</span>
                </>
              )}
              <span className="downloads-circle-sub">{item.badge}</span>
            </button>
          ))}
        </div>

        <div className="downloads-secondary-row" role="tablist" aria-label="腕表、空间计算与轻量端">
          {SECONDARY_PLATFORMS.map((item) => (
            <button
              key={item.id}
              type="button"
              id={`downloads-chip-${item.id}`}
              className="downloads-chip-btn"
              data-dl-platform={item.id}
              role="tab"
              aria-selected="false"
            >
              <span className="downloads-chip-icon">{item.icon}</span>
              <span>{item.name}</span>
            </button>
          ))}
        </div>
      </div>

      <div id="downloads-detail-card" className="glass-panel downloads-detail-card" aria-live="polite" />
      <p id="downloads-probe-status" className="status-message downloads-probe-status" role="status" />

      <div className="downloads-github-grid" aria-label="GitHub 开源与校验入口">
        {GITHUB_CARDS.map((card) => (
          <a
            key={card.key}
            className="glass-panel downloads-github-card"
            href={card.href}
            target="_blank"
            rel="noopener noreferrer"
          >
            <strong>{card.title}</strong>
            <p>{card.desc}</p>
            <span className="downloads-card-arrow">前往 GitHub ↗</span>
          </a>
        ))}
      </div>

      <dialog
        id="downloads-android-dialog"
        className="poster-dialog diag-dialog downloads-android-dialog"
        aria-labelledby="downloads-android-title"
      >
        <header>
          <h2 id="downloads-android-title">下载 Android 版（原生 64 位 &amp; 32 位）</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭">
              ×
            </button>
          </form>
        </header>
        <div id="downloads-android-modal-body" className="diag-body downloads-android-modal-body" />
      </dialog>
    </section>
  );
}
