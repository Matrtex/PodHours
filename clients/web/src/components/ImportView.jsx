// 工作台首页视图：已有报告横幅、Hero、健康包拖放导入、本机设备探测、多厂商指南与隐私 FAQ
const DEFAULT_EXPORT_STEPS = [
  ['打开「健康」App，轻点右上角个人头像', '在「健康数据」或底部菜单进入导出页面'],
  ['轻点「导出所有健康数据」并确认', 'iPhone 会在数十秒内把健康档案打包成压缩文件'],
  ['存到「文件」，回到这里选取或拖入', '建议优先保存到「我的 iPhone」本地目录，避免 iCloud 尚未下载完整'],
];

const FAQ_ITEMS = [
  [
    '为什么我的耳机没有出现？',
    '「健康」只记录 iPhone 估算的耳机播放音量，AirPods、Beats 以及部分兼容苹果音频暴露测量的蓝牙/有线设备才会有记录。可在 iPhone 的「健康 → 浏览 → 听觉 → 耳机音频音量」确认是否有数据。',
  ],
  [
    '导出文件很大，浏览器会卡吗？',
    '不会一次性读进内存，而是通过 Web Worker 在后台流式边解压边扫描，几百 MB 到数 GB 的导出包都能稳健解析；手机上处理特大文件约需 1～2 分钟，请保持页面留在前台即可。',
  ],
  [
    '同时使用多副耳机或切换设备怎么计时？',
    '全部耳机总报告会自动合并重叠的聆听区间，同一段时间只计一次；按具体设备型号筛选时，仅汇总该设备关联的会话和平均声级。',
  ],
  [
    '数据安全吗？参与公开排行榜会分享什么？',
    '原始健康 ZIP / XML 仅在当前浏览器沙箱解析，文件本身绝不会发送给服务器。只有当你主动点击「加入排行榜」时，才提交自定义昵称及当前 UTC 周、月、年的实测总分钟数用于计算排名，其余健康记录与耳机名称均留在本地。',
  ],
  [
    '设备目录的图片和硬件参数从哪来？',
    '收录 1,777 款耳机、音箱、车载及听音外设与 53 张透明参考图；产品介绍及规格优先采自原厂商公开技术页面并标注「官方资料」，其余条目结合公开行业规范「综合整理」。',
  ],
];

export default function ImportView() {
  return (
    <section id="import" tabIndex={-1} className="app-view import-workbench" aria-labelledby="import-title">
      <div className="container">
        <div id="loaded-report-banner" className="glass-panel loaded-banner" hidden>
          <div className="loaded-banner-text">
            <strong>已有可查看的聆听报告</strong>
            <p className="muted" id="loaded-report-summary" />
          </div>
          <div className="loaded-banner-actions">
            <a className="button button-primary button-small" href="/report">
              查看报告
            </a>
            <button id="banner-clear-import" type="button" className="button button-quiet button-small">
              清除本次导入
            </button>
          </div>
        </div>

        <div className="import-hero glass-panel">
          <div className="import-intro">
            <h1 id="import-title">耳机聆听报告</h1>
            <p className="import-caption">从 Apple 健康导入记录，回看聆听时长、最常用的耳机和每天的使用习惯。</p>
            <p className="privacy-pill">
              <svg
                aria-hidden="true"
                viewBox="0 0 24 24"
                fill="none"
                stroke="currentColor"
                strokeWidth="1.9"
                strokeLinecap="round"
                strokeLinejoin="round"
              >
                <rect x="3" y="11" width="18" height="11" rx="2" />
                <path d="M7 11V7a5 5 0 0 1 10 0v4" />
              </svg>
              <span>原始健康数据仅在当前浏览器内处理</span>
            </p>
            <div id="home-platform-cta" className="home-platform-cta">
              <button id="home-platform-dl-btn" type="button" className="button button-primary button-small">
                下载当前平台客户端
              </button>
              <a id="home-platform-all-link" className="button button-secondary button-small" href="/downloads">
                全部平台与 GitHub ›
              </a>
            </div>
          </div>
          <div className="import-hero-stage" aria-hidden="true">
            <div id="festival-hero-ornament" className="festival-hero-ornament" />
          </div>
        </div>

        <div id="drop-zone" className="drop-zone glass-panel import-upload-card">
          <div className="upload-card-main">
            <input
              id="health-file"
              className="visually-hidden"
              type="file"
              accept=".zip,.xml,.json,.csv,application/zip,application/xml,text/xml,application/json,text/csv"
              aria-describedby="file-hint"
            />
            <label htmlFor="health-file" className="file-picker">
              <span className="file-symbol" aria-hidden="true">
                <svg
                  aria-hidden="true"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4m14-7-5-5-5 5m5-5v12" />
                </svg>
              </span>
              <span className="file-picker-label">
                <strong>选择健康文件</strong>
                <small id="file-hint">
                  支持 Apple / 华为·鸿蒙 / 三星 / 小米 / OPPO / vivo / 荣耀 / Google（ZIP / XML / JSON / CSV）
                </small>
              </span>
            </label>
            <div className="upload-card-actions">
              <button id="load-sample-report" type="button" className="button button-secondary button-small">
                没有健康包？试试示例报告
              </button>
              <label htmlFor="health-file" className="file-arrow-pill" aria-hidden="true" title="选择健康文件">
                <svg
                  aria-hidden="true"
                  className="file-arrow"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.8"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <path d="M5 12h14m-6-6 6 6-6 6" />
                </svg>
              </label>
            </div>
          </div>
          <div className="upload-card-feedback">
            <progress id="import-progress" aria-label="健康数据导入进度" max="100" hidden />
            <div className="import-status-row">
              <p id="import-status" className="status-message" role="status" />
              <button id="import-cancel" type="button" className="button button-secondary button-small" hidden>
                取消导入
              </button>
            </div>
          </div>
        </div>

        <section id="device-source" className="glass-panel device-source" hidden />

        <div className="import-tools">
          <div className="import-guides-grid">
            <section id="guide-export-card" className="glass-panel guide-card" aria-labelledby="guide-export-title">
              <div className="guide-card-head">
                <h2 id="guide-export-title">从 iPhone 导出健康数据</h2>
                <p id="vendor-guide-badge" className="vendor-guide-badge" hidden />
              </div>
              <div
                id="vendor-guide-tabs"
                className="vendor-guide-tabs"
                role="tablist"
                aria-label="选择健康数据来源厂商"
              />
              <ol className="export-steps" id="vendor-export-steps">
                {DEFAULT_EXPORT_STEPS.map(([title, desc]) => (
                  <li key={title}>
                    <div>
                      <b>{title}</b>
                      <span>{desc}</span>
                    </div>
                  </li>
                ))}
              </ol>
            </section>

            <section className="glass-panel guide-card" aria-labelledby="guide-faq-title">
              <h2 id="guide-faq-title">常见问题与隐私边界</h2>
              <div className="data-answers">
                {FAQ_ITEMS.map(([q, a]) => (
                  <details key={q}>
                    <summary>{q}</summary>
                    <p>{a}</p>
                  </details>
                ))}
              </div>
            </section>
          </div>
        </div>
      </div>
    </section>
  );
}
