// 报告与系统辅助弹窗：重命名、聆听人格海报、诊断日志、意见反馈、开源许可与更新日志
const POSTER_THEMES = [
  ['dusk', '暮色靛蓝'],
  ['moss', '沉静森林'],
  ['ember', '暖焰'],
  ['neon', '点阵霓虹'],
  ['frost', '冬日霜雪'],
  ['glass', '苹果液态玻璃'],
  ['vinyl', '黑胶唱片机'],
  ['christmas', '圣诞夜'],
];

const POSTER_SOCIAL_TARGETS = [
  ['wechat', '微信 / 朋友圈'],
  ['xiaohongshu', '小红书'],
  ['weibo', '微博'],
  ['qq', 'QQ / 空间'],
  ['douyin', '抖音'],
  ['x', 'X'],
  ['telegram', 'Telegram'],
  ['instagram', 'Instagram'],
];

const LICENSES = [
  ['@zip.js/zip.js (2.25.1)', 'BSD 3-Clause'],
  ['saxes (6.0.0) & Lucide icons', 'ISC License'],
  ['xmlchars (2.2.0)', 'MIT License'],
  ['Site Christmas Tree (eliohead)', 'MIT License'],
  ['React 19 & Vite', 'MIT License'],
  ['ZIPFoundation & llama.cpp', 'MIT License'],
  ['Electron & electron-builder', 'MIT License'],
  ['AndroidX & Google Play Services', 'Apache 2.0'],
];

export default function ReportUtilityDialogs() {
  return (
    <>
      <dialog id="device-dialog" className="poster-dialog device-dialog" aria-labelledby="device-dialog-title">
        <header>
          <h2 id="device-dialog-title">修正耳机名称</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭名称设置">
              ×
            </button>
          </form>
        </header>
        <form id="device-rename-form">
          <label htmlFor="device-alias">报告显示名称</label>
          <input id="device-alias" type="text" maxLength={80} autoComplete="off" required />
          <p id="device-original-name" className="muted" />
          <div id="device-catalog-suggestions" className="catalog-suggestions" hidden>
            <p className="muted" id="device-suggestion-title">
              目录型号
            </p>
            <ul id="device-suggestion-list" aria-labelledby="device-suggestion-title" />
          </div>
          <div className="report-actions">
            <button type="submit" className="button button-primary button-small">
              应用
            </button>
            <button id="device-name-reset" type="button" className="button button-secondary button-small">
              还原名称
            </button>
          </div>
        </form>
      </dialog>

      <dialog id="poster-dialog" className="poster-dialog" aria-labelledby="poster-title">
        <header>
          <h2 id="poster-title">分享聆听人格</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭海报" title="关闭海报">
              ×
            </button>
          </form>
        </header>
        <div className="poster-body">
          <div className="poster-stage">
            <canvas id="poster-preview" role="img" aria-label="聆听人格海报预览" />
          </div>
          <div className="poster-settings">
            <label>
              配色
              <select id="poster-theme" defaultValue="dusk">
                {POSTER_THEMES.map(([val, label]) => (
                  <option key={val} value={val}>
                    {label}
                  </option>
                ))}
              </select>
            </label>
            <label>
              {'比例 '}
              <select id="poster-ratio" defaultValue="9:16">
                <option value="9:16">9:16</option>
                <option value="1:1">1:1</option>
              </select>
            </label>
            <label>
              {'语言 '}
              <select id="poster-language" />
            </label>
            <label className="tool-checkbox">
              <input id="poster-include-fun" type="checkbox" defaultChecked />
              {' 附带勋章与时光机金句'}
            </label>
            <div className="poster-primary-actions">
              <button id="poster-download" type="button" className="button button-primary">
                下载图片
              </button>
              <button id="poster-copy" type="button" className="button button-secondary">
                复制海报
              </button>
              <button id="poster-share" type="button" className="button button-secondary" hidden>
                系统分享
              </button>
            </div>
            <div className="poster-social-block">
              <div className="poster-social-head">
                <span>直接分享到平台</span>
                <button id="poster-copy-caption" type="button" className="poster-caption-btn">
                  复制配文
                </button>
              </div>
              <div className="poster-social-grid" role="group" aria-label="分享海报到社交平台">
                {POSTER_SOCIAL_TARGETS.map(([id, label]) => (
                  <button key={id} type="button" className="poster-social-btn" data-poster-platform={id} disabled>
                    <span className="poster-social-dot" aria-hidden="true" />
                    <span>{label}</span>
                  </button>
                ))}
              </div>
            </div>
            <p id="poster-status" className="status-message" role="status" />
          </div>
        </div>
      </dialog>

      <dialog
        id="diagnostics-dialog"
        className="poster-dialog device-dialog diag-dialog"
        aria-labelledby="diagnostics-title"
      >
        <header>
          <h2 id="diagnostics-title">系统诊断与性能日志</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭诊断">
              ×
            </button>
          </form>
        </header>
        <div className="diag-body">
          <dl id="diag-summary" className="diag-summary" />
          <div id="diag-list" className="diag-list" />
          <div className="diag-actions">
            <button id="diag-to-feedback" type="button" className="button button-secondary button-small">
              反馈此问题
            </button>
            <button id="diag-copy" type="button" className="button button-secondary button-small">
              复制诊断日志
            </button>
            <button id="diag-download" type="button" className="button button-primary button-small">
              导出 .log
            </button>
            <button id="diag-clear" type="button" className="button button-quiet button-small">
              清空日志
            </button>
          </div>
        </div>
      </dialog>

      <dialog id="feedback-dialog" className="poster-dialog device-dialog diag-dialog" aria-labelledby="feedback-title">
        <header>
          <h2 id="feedback-title">意见反馈</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭意见反馈">
              ×
            </button>
          </form>
        </header>
        <div className="diag-body feedback-body">
          <div className="feedback-env-box">
            <span className="feedback-env-label">当前运行环境</span>
            <strong id="feedback-env-preview" dir="ltr">
              PodHours Web
            </strong>
          </div>
          <div className="feedback-form">
            <label className="feedback-field">
              <span>反馈类型</span>
              <select id="feedback-kind" defaultValue="bug">
                <option value="bug">问题报错 (Bug)</option>
                <option value="feature">功能建议</option>
                <option value="catalog">设备型号缺失 / 识别错误</option>
                <option value="ui">界面与体验优化</option>
              </select>
            </label>
            <label className="feedback-field">
              <span>问题标题</span>
              <input
                id="feedback-subject"
                type="text"
                maxLength={100}
                placeholder="一句话概括遇到的问题或建议"
                autoComplete="off"
              />
            </label>
            <label className="feedback-field">
              <span>详细描述</span>
              <textarea
                id="feedback-detail"
                className="feedback-textarea"
                rows={4}
                maxLength={3000}
                placeholder="描述复现步骤、现象或想添加的耳机型号；请勿附带原始健康导出包或参榜凭据。"
              />
            </label>
            <label className="tool-checkbox feedback-diag-check">
              <input id="feedback-include-diag" type="checkbox" />
              <span>附带匿名诊断摘要（不含健康记录或个人隐私）</span>
            </label>
          </div>
          <p id="feedback-status" className="status-message" role="status" />
          <div className="diag-actions feedback-actions">
            <a
              className="button button-quiet button-small feedback-issues-link"
              href="https://github.com/Matrtex/PodHours-PodsStats/issues"
              target="_blank"
              rel="noopener noreferrer"
            >
              浏览已有 Issue
            </a>
            <button id="feedback-copy" type="button" className="button button-secondary button-small">
              复制反馈模板
            </button>
            <a
              id="feedback-submit"
              className="button button-primary button-small"
              href="https://github.com/Matrtex/PodHours-PodsStats/issues/new?template=feedback.yml"
              target="_blank"
              rel="noopener noreferrer"
            >
              前往 GitHub 提 Issue
            </a>
          </div>
        </div>
      </dialog>

      <dialog id="licenses-dialog" className="poster-dialog device-dialog diag-dialog" aria-labelledby="licenses-title">
        <header>
          <h2 id="licenses-title">开源许可与免责声明</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭许可声明">
              ×
            </button>
          </form>
        </header>
        <div className="diag-body licenses-body">
          <section className="license-card">
            <h3>项目许可协议（Non-Commercial · 禁止商用）</h3>
            <p className="muted">
              PodHours / PodsStats 原创重构及扩展部分受非商业使用协议约束（Copyright © 2026
              Matrtex），严禁任何形式的直接或间接商业用途、收费分发、广告变现、商业 SaaS
              服务或闭源整合，仅限个人学习、研究与非营利自用。本项目基于 erdong97/podhours-local
              持续重构；内置或打包的第三方开源组件保留其原始版权与许可条款。
            </p>
          </section>
          <section className="license-card">
            <h3>第三方开源组件许可</h3>
            <ul className="license-list">
              {LICENSES.map(([name, lic]) => (
                <li key={name}>
                  <strong>{name}</strong>
                  <span>{lic}</span>
                </li>
              ))}
            </ul>
          </section>
          <section className="license-card">
            <h3>设备商标与实物图来源说明</h3>
            <p className="muted">
              PodHours 不隶属于 Apple Inc.。AirPods、Apple Watch 等属于 Apple Inc. 的注册商标，部分设备外观图参照 Apple
              等原厂商公开外观资料与工作室透底制作；目录收录 1,777 款产品与 53
              张透明参考图，仅用于本地兼容识别，不代表官方合作或联名。具体参数请以原厂商官方页面为准。
            </p>
          </section>
          <section className="license-card">
            <h3>隐私边界、排行榜与非医疗声明</h3>
            <p className="muted">
              健康导出记录仅在本机浏览器内解析，文件绝不上传服务器；只有主动参与排行榜时，才提交昵称与聚合分钟数用于计算名次。当前站点未接入
              Google Analytics 4、Plausible 等第三方访问统计，也不使用跟踪 Cookie。WHO
              安全预算与声场/扫频测验仅供参考，不构成医疗诊断或临床建议。
            </p>
          </section>
          <div className="diag-actions">
            <a
              className="button button-secondary button-small"
              href="https://github.com/Matrtex/PodHours/blob/main/THIRD_PARTY_LICENSES.md"
              target="_blank"
              rel="noopener noreferrer"
            >
              查看完整许可证全文
            </a>
            <a
              className="button button-primary button-small"
              href="https://github.com/Matrtex/PodHours/blob/main/LICENSE"
              target="_blank"
              rel="noopener noreferrer"
            >
              非商业协议全文
            </a>
          </div>
        </div>
      </dialog>

      <dialog id="privacy-dialog" className="poster-dialog device-dialog diag-dialog" aria-labelledby="privacy-title">
        <header>
          <h2 id="privacy-title">隐私声明</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭隐私声明">
              ×
            </button>
          </form>
        </header>
        <div className="diag-body licenses-body">
          <section className="license-card">
            <h3>核心承诺：原始健康数据绝不离开本机</h3>
            <p className="muted">
              无论是 Apple 健康还是华为/鸿蒙、三星、小米、OPPO、vivo、荣耀、Google 导出文件（ZIP / XML / JSON /
              CSV），全部在您当前设备的浏览器或本地沙箱内解析计算，原始健康文件与逐条佩戴记录绝不上传至任何服务器。
            </p>
          </section>
          <section className="license-card">
            <h3>零账号、零广告、零追踪与端侧 AI</h3>
            <p className="muted">
              无需注册登录，未接入 Google Analytics、Plausible 或任何第三方广告/统计 SDK，也不使用跨站追踪 Cookie。端侧
              AI 聆听解读仅调用您本机的 NPU / GPU / CPU 或本地模型完成推理，绝不外发统计数据。
            </p>
          </section>
          <section className="license-card">
            <h3>仅在主动触发时发生的可选联网</h3>
            <p className="muted">
              ① 公开排行榜：仅当您主动加入时上传自定义昵称、本地随机凭据与 UTC
              周/月/年汇总分钟数（不含耳机型号与明细），可随时一键退出删除；② 更新日志与检查更新：仅只读拉取公开 GitHub
              Releases 版本信息（桌面/App 端可在更新窗口关闭启动自动检查）；③ 意见反馈：仅在您手动提交 GitHub Issue
              时附带脱敏运行环境。
            </p>
          </section>
          <section className="license-card">
            <h3>系统权限与数据控制权</h3>
            <p className="muted">
              蓝牙/音频输出检测仅在前台识别设备与电量；应用锁 PIN
              加盐哈希仅存于本机存储；您可随时点击「清除本次导入」或清空站点存储彻底删除全部本机数据。各项听力测验与 WHO
              参考仅作日常护耳提示，不构成医疗诊断。
            </p>
          </section>
          <div className="diag-actions">
            <a
              className="button button-primary button-small"
              href="https://github.com/Matrtex/PodHours/blob/main/PRIVACY.md"
              target="_blank"
              rel="noopener noreferrer"
            >
              查看完整隐私声明
            </a>
          </div>
        </div>
      </dialog>

      <dialog
        id="changelog-dialog"
        className="poster-dialog device-dialog diag-dialog changelog-dialog"
        aria-labelledby="changelog-title"
      >
        <header>
          <h2 id="changelog-title">更新日志</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭更新日志">
              ×
            </button>
          </form>
        </header>
        <div className="diag-body changelog-body">
          <div id="changelog-env-box" className="feedback-env-box" hidden>
            <span className="feedback-env-label">当前安装版本</span>
            <strong id="changelog-env-summary">v3.4.1 · PodHours Desktop</strong>
          </div>
          <div className="changelog-toolbar">
            <div className="menu-search-wrap changelog-search-wrap">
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
                id="changelog-search"
                type="search"
                className="menu-search"
                placeholder="搜索版本号或更新内容"
                aria-label="搜索版本号或更新内容"
                autoComplete="off"
              />
            </div>
            <div className="segmented changelog-filter" role="group" aria-label="版本筛选">
              <button id="changelog-filter-all" type="button" aria-pressed="true">
                全部版本
              </button>
              <button id="changelog-filter-major" type="button" aria-pressed="false">
                大版本更新
              </button>
            </div>
          </div>
          <div id="changelog-list" className="changelog-list" />
          <p id="changelog-empty" className="menu-empty" hidden>
            未找到匹配的更新记录。
          </p>
          <p id="changelog-status" className="status-message" role="status" />
          <div className="diag-actions">
            <a
              className="button button-secondary button-small"
              href="https://github.com/Matrtex/PodHours-PodsStats/blob/main/RELEASE_NOTES.md"
              target="_blank"
              rel="noopener noreferrer"
            >
              查看完整发行说明
            </a>
            <a
              className="button button-primary button-small"
              href="https://github.com/Matrtex/PodHours-PodsStats/releases"
              target="_blank"
              rel="noopener noreferrer"
            >
              前往 GitHub Releases
            </a>
          </div>
        </div>
      </dialog>
    </>
  );
}
