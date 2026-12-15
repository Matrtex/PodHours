// 节日快捷悬浮按钮、无障碍播报区与站点页脚
export const APP_VERSION = '3.4.1';

export default function SiteFooter({ assetBase = '/assets' }) {
  return (
    <>
      <button id="festival-fab" type="button" className="festival-fab" hidden aria-label="节日灯效" />
      <div id="a11y-announcer" className="sr-only" role="status" aria-live="polite" aria-atomic="true" />
      <footer className="container site-footer">
        <div className="glass-panel footer-shell">
          <div className="footer-grid">
            <div className="footer-brand-col">
              <div className="footer-brand-row">
                <img src={`${assetBase}/images/favicon.svg`} width="26" height="26" alt="" />
                <span className="footer-brand">PodHours</span>
                <button
                  id="open-changelog-badge"
                  type="button"
                  className="footer-version-trigger"
                  aria-label="更新日志"
                  title="更新日志"
                >
                  <span className="footer-version">{`v${APP_VERSION}`}</span>
                </button>
              </div>
              <p className="footer-summary">从 Apple 健康导入记录，回看聆听时长、最常用的耳机和每天的使用习惯。</p>
            </div>
            <div className="footer-col">
              <h3>功能视图</h3>
              <ul className="footer-links">
                <li>
                  <a href="/">工作台</a>
                </li>
                <li>
                  <a href="/catalog">设备目录</a>
                </li>
                <li>
                  <a href="/tools">耳机工具</a>
                </li>
                <li>
                  <a href="/leaderboard">排行榜</a>
                </li>
                <li>
                  <a href="/downloads">下载中心</a>
                </li>
              </ul>
            </div>
            <div className="footer-col">
              <h3>多端与开源</h3>
              <ul className="footer-links">
                <li>
                  <a href="/downloads">下载应用</a>
                </li>
                <li>
                  <button id="open-changelog" type="button" className="footer-link-btn">
                    更新日志
                  </button>
                </li>
                <li>
                  <a href="https://github.com/Matrtex/PodHours-PodsStats" target="_blank" rel="noopener noreferrer">
                    GitHub 源码
                  </a>
                </li>
                <li>
                  <a
                    href="https://github.com/Matrtex/PodHours-PodsStats/issues"
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    问题反馈
                  </a>
                </li>
              </ul>
            </div>
          </div>
          <div className="footer-legal" role="note" aria-label="法律声明与隐私提醒">
            <p>
              PodHours 不隶属于 Apple。AirPods、Apple Watch 为 Apple Inc. 的商标，部分产品外观参考图源自原厂商公开资料。
            </p>
            <p>
              健康数据在本机解析，原始文件不上传；只有主动参与公开排行时，才上传昵称与周期汇总时长用来计算名次。当前站点未接入第三方跟踪统计（如
              Plausible / Google Analytics 4），亦不使用追踪 Cookie。
            </p>
          </div>
          <div className="footer-bottom">
            <span>本地分析 Apple 健康耳机记录 · 覆盖 1,777 款音频设备 · 支持 11 种语言</span>
            <div className="footer-bottom-actions">
              <button
                id="open-changelog-btn"
                type="button"
                className="button button-secondary button-small footer-diag-btn"
              >
                更新日志
              </button>
              <button id="open-feedback" type="button" className="button button-secondary button-small footer-diag-btn">
                意见反馈
              </button>
              <button
                id="open-diagnostics"
                type="button"
                className="button button-secondary button-small footer-diag-btn"
              >
                诊断日志
              </button>
              <button id="open-privacy" type="button" className="button button-secondary button-small footer-diag-btn">
                隐私声明
              </button>
              <button id="open-licenses" type="button" className="button button-secondary button-small footer-diag-btn">
                许可与声明
              </button>
              <span className="footer-license-tag">PodHours · Non-Commercial Only</span>
            </div>
          </div>
        </div>
      </footer>
    </>
  );
}
