// 报告视图：头部操作栏、筛选栏、概览/习惯/趣味/设备对比四大分组与本机 AI 面板
const DATE_PRESETS = [
  ['0', '全部', true],
  ['7', '近 7 天', false],
  ['30', '近 30 天', false],
  ['90', '近 90 天', false],
  ['365', '近一年', false],
];

const REPORT_TABS = [
  ['overview', '概览', true],
  ['habits', '习惯', false],
  ['fun', '趣味', false],
  ['compare', '设备对比', false],
];

const SUMMARY_METRICS = [
  ['total-duration', '总聆听时长', 'summary-hero-metric'],
  ['active-days', '活跃天数', undefined],
  ['daily-average', '日均时长', undefined],
  ['average-volume', '平均音量', undefined],
  ['session-count', '聆听次数', undefined],
  ['high-volume', '高音量占比（≥80 dB）', undefined],
];

export default function ReportView() {
  return (
    <section
      id="report"
      className="container app-view page-section"
      aria-labelledby="report-title"
      tabIndex={-1}
      hidden
    >
      <header className="section-header report-header">
        <div className="section-heading">
          <h2 id="report-title">聆听报告</h2>
          <p id="report-range" className="range-badge muted" />
        </div>
        <div className="report-actions">
          <a className="button button-secondary button-small" href="/">
            更换文件
          </a>
          <button
            id="wear-sync-button"
            className="button button-secondary button-small"
            type="button"
            hidden
            aria-label="同步到手表"
            title="同步到手表"
          >
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.9"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <rect x="6" y="6" width="12" height="12" rx="3" />
              <path d="M9 6V3.5A1.5 1.5 0 0 1 10.5 2h3A1.5 1.5 0 0 1 15 3.5V6M9 18v2.5A1.5 1.5 0 0 0 10.5 22h3a1.5 1.5 0 0 0 1.5-1.5V18" />
            </svg>
            <span>同步手表</span>
          </button>
          <button id="export-csv" className="button button-secondary button-small" type="button">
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
            {' 导出 CSV'}
          </button>
          <button id="export-image" className="button button-primary button-small" type="button">
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <rect x="3" y="3" width="18" height="18" rx="2" />
              <circle cx="8.5" cy="8.5" r="1.5" />
              <path d="m21 15-5-5L5 21" />
            </svg>
            {' 分享聆听人格'}
          </button>
        </div>
      </header>
      <p id="report-export-status" className="status-message" role="status" />
      <p id="sample-report-note" className="glass-panel sample-report-note" role="status" hidden>
        当前正在浏览内置示例报告（模拟 180 天记录，不参与公开榜单）。
      </p>

      <div className="filter-bar glass-panel">
        <div className="filter-top-row">
          <div className="segmented date-presets" role="group" aria-label="日期快捷选择">
            {DATE_PRESETS.map(([days, label, pressed]) => (
              <button key={days} data-range-days={days} aria-pressed={String(pressed)} type="button">
                {label}
              </button>
            ))}
          </div>
          <div className="filter-actions">
            <button id="device-rename" type="button" className="button button-secondary button-small" hidden>
              修正耳机名称
            </button>
            <button id="date-reset" type="button" className="button button-quiet button-small">
              重置筛选
            </button>
          </div>
        </div>
        <div className="filter-fields">
          <label>
            {'起始日期 '}
            <input type="date" id="date-start" />
          </label>
          <label>
            {'结束日期 '}
            <input type="date" id="date-end" />
          </label>
          <label>
            {'耳机 '}
            <select id="device-filter" defaultValue="">
              <option value="">全部耳机</option>
            </select>
          </label>
        </div>
      </div>

      <p id="report-empty" className="glass-panel report-empty" role="status" hidden>
        这个范围内没有耳机聆听记录。
      </p>
      <div id="report-content">
        <div className="report-tabs-wrap">
          <div className="segmented report-tabs" id="report-tabs" role="tablist" aria-label="报告内容分组">
            {REPORT_TABS.map(([key, label, selected]) => (
              <button
                key={key}
                type="button"
                role="tab"
                id={`report-tab-${key}`}
                data-report-tab={key}
                aria-selected={String(selected)}
              >
                {label}
              </button>
            ))}
          </div>
        </div>

        <div
          className="report-tab-panel"
          data-report-panel="overview"
          role="tabpanel"
          aria-labelledby="report-tab-overview"
        >
          <dl className="summary-metrics glass-panel">
            {SUMMARY_METRICS.map(([id, label, cls]) => (
              <div key={id} className={cls}>
                <dt>{label}</dt>
                <dd id={id}>–</dd>
              </div>
            ))}
          </dl>

          <div className="report-grid report-grid-overview">
            <section className="glass-panel metric-panel trend-panel" aria-labelledby="trend-title">
              <div className="metric-panel-head">
                <h3 id="trend-title">聆听趋势</h3>
                <div className="segmented segmented-compact" role="group" aria-label="趋势图表样式">
                  <button type="button" data-trend-style="wave" aria-pressed="true">
                    波浪曲线
                  </button>
                  <button type="button" data-trend-style="bars" aria-pressed="false">
                    柱图
                  </button>
                </div>
              </div>
              <div id="trend-chart" className="trend-chart" />
            </section>
            <section className="glass-panel metric-panel calendar-panel" aria-labelledby="calendar-title">
              <h3 id="calendar-title">聆听日历</h3>
              <div id="calendar-chart" className="calendar-chart" />
              <div className="calendar-meta">
                <p id="day-detail" className="muted">
                  选择日期查看当天记录
                </p>
                <span className="calendar-scale" aria-label="聆听时长从少到多">
                  {'少 '}
                  <i data-level="0" />
                  <i data-level="1" />
                  <i data-level="2" />
                  <i data-level="3" />
                  <i data-level="4" />
                  {' 多'}
                </span>
              </div>
              <ul id="day-sessions" className="day-sessions" />
            </section>
            <section className="glass-panel metric-panel session-panel" aria-labelledby="sessions-title">
              <div className="session-heading">
                <h3 id="sessions-title">近期聆听记录</h3>
                <p className="muted">
                  {'最长一次 '}
                  <strong id="longest-session">–</strong>
                </p>
              </div>
              <div id="sessions-list" className="sessions-list" />
            </section>
            <section
              id="local-ai-panel"
              className="glass-panel metric-panel local-ai-panel"
              aria-labelledby="local-ai-title"
            >
              <div className="local-ai-head">
                <div className="local-ai-title-wrap">
                  <h3 id="local-ai-title">AI 智能与对话式分析</h3>
                  <span id="local-ai-hw-badge" className="vendor-guide-badge">
                    正在探测本机算力…
                  </span>
                  <span id="cloud-ai-endpoint-badge" className="cloud-ai-endpoint-badge" data-ready="false">
                    自定义终结点：未启用
                  </span>
                </div>
                <div className="local-ai-controls">
                  <select id="local-ai-pref" aria-label="AI 加速与推理引擎偏好" defaultValue="auto">
                    <option value="auto">本机自动择优（NPU → GPU → CPU）</option>
                    <option value="cloud">云端自定义 AI 终结点</option>
                    <option value="npu">本机 NPU 优先</option>
                    <option value="gpu">本机 GPU 优先</option>
                    <option value="cpu">本机 CPU 省电</option>
                  </select>
                  <button
                    id="cloud-ai-config-toggle"
                    type="button"
                    className="button button-secondary button-small"
                    aria-expanded="false"
                    aria-controls="cloud-ai-config-box"
                  >
                    自定义云端 AI
                  </button>
                  <button
                    id="local-ai-pick-model"
                    type="button"
                    className="button button-secondary button-small"
                    hidden
                  >
                    导入本地模型
                  </button>
                  <button id="local-ai-generate" type="button" className="button button-primary button-small">
                    生成 AI 解读
                  </button>
                  <button id="local-ai-copy" type="button" className="button button-quiet button-small" hidden>
                    复制解读
                  </button>
                </div>
              </div>
              <p className="muted local-ai-privacy">
                默认仅在本机调用 NPU / GPU / CPU 离线推理。主动启用自定义云端 AI
                终结点后，仅发送当前报告脱敏统计摘要至你指定的接口，绝不上传原始健康记录。
              </p>

              <div id="cloud-ai-config-box" className="cloud-ai-config-box" hidden>
                <div className="cloud-ai-enable-row">
                  <label className="cloud-ai-switch" htmlFor="cloud-ai-enabled">
                    <input id="cloud-ai-enabled" type="checkbox" />
                    <span>启用自定义云端 AI 终结点</span>
                  </label>
                  <span className="muted">API Key 仅保存在当前浏览器本机存储，可随时清除</span>
                </div>
                <div className="cloud-ai-presets-block">
                  <span className="cloud-ai-presets-label">快捷预设常见终结点（也可点选「完全自定义」手动填写）</span>
                  <div id="cloud-ai-presets" className="cloud-ai-presets" />
                </div>
                <div className="cloud-ai-grid">
                  <div className="cloud-ai-field">
                    <label htmlFor="cloud-ai-protocol">AI 接口协议</label>
                    <select id="cloud-ai-protocol" defaultValue="openai">
                      <option value="openai">OpenAI Chat 兼容 (/v1/chat/completions)</option>
                      <option value="openai_responses">OpenAI Responses API (/v1/responses)</option>
                      <option value="anthropic">Anthropic Messages (/v1/messages)</option>
                      <option value="gemini">Google Gemini (generateContent)</option>
                      <option value="azure_openai">Azure OpenAI (api-key)</option>
                      <option value="ollama">Ollama 原生 (/api/chat)</option>
                    </select>
                  </div>
                  <div className="cloud-ai-field">
                    <label htmlFor="cloud-ai-model">模型名称 / 部署名</label>
                    <input id="cloud-ai-model" type="text" placeholder="gpt-4o-mini" autoComplete="off" />
                  </div>
                  <div className="cloud-ai-field cloud-ai-field-full">
                    <label htmlFor="cloud-ai-base-url">自定义终结点 URL（支持 Base URL 或完整接口路径）</label>
                    <input
                      id="cloud-ai-base-url"
                      type="url"
                      placeholder="https://api.openai.com/v1"
                      autoComplete="off"
                    />
                  </div>
                  <div className="cloud-ai-field cloud-ai-field-full">
                    <label htmlFor="cloud-ai-api-key">API Key（本地 Ollama / 无鉴权网关可留空）</label>
                    <input id="cloud-ai-api-key" type="password" placeholder="sk-..." autoComplete="off" />
                  </div>
                </div>
                <div className="cloud-ai-actions">
                  <button id="cloud-ai-save" type="button" className="button button-primary button-small">
                    保存终结点配置
                  </button>
                  <button id="cloud-ai-test" type="button" className="button button-secondary button-small">
                    测试连接
                  </button>
                  <button id="cloud-ai-clear" type="button" className="button button-quiet button-small">
                    清除配置与密钥
                  </button>
                </div>
                <p id="cloud-ai-config-status" className="status-message cloud-ai-config-status" role="status" hidden />
              </div>

              <p id="local-ai-status" className="status-message" role="status" hidden />
              <div id="local-ai-scores" className="ai-scores-grid" hidden />
              <div id="local-ai-output" className="local-ai-output" hidden />
              <p id="local-ai-engine-meta" className="muted local-ai-engine-meta" hidden />

              <div id="ai-chat-section" className="ai-chat-section" hidden>
                <div className="ai-chat-head">
                  <h4>对话式聆听分析</h4>
                  <div className="ai-chat-controls">
                    <select id="ai-chat-engine" aria-label="对话推理引擎" defaultValue="local">
                      <option value="cloud">云端 AI（需先配置终结点）</option>
                      <option value="local">本机离线问答</option>
                    </select>
                    <button id="ai-chat-clear" type="button" className="button button-quiet button-small">
                      清空对话
                    </button>
                  </div>
                </div>
                <div id="ai-chat-quick" className="ai-chat-quick" />
                <div id="ai-chat-messages" className="ai-chat-messages" aria-live="polite" hidden />
                <p id="ai-chat-status" className="status-message ai-chat-status" role="status" hidden />
                <div className="ai-chat-composer">
                  <textarea
                    id="ai-chat-input"
                    rows={1}
                    placeholder="围绕这份聆听报告继续提问，例如：我的听力安全吗？给我一份护耳计划…"
                    aria-label="输入聆听分析问题"
                  />
                  <button id="ai-chat-stop" type="button" className="button button-secondary button-small" hidden>
                    停止
                  </button>
                  <button id="ai-chat-send" type="button" className="button button-primary button-small">
                    发送
                  </button>
                </div>
              </div>
            </section>
          </div>
        </div>

        <div
          className="report-tab-panel"
          data-report-panel="habits"
          role="tabpanel"
          aria-labelledby="report-tab-habits"
          hidden
        >
          <div className="report-grid report-grid-habits">
            <section className="glass-panel metric-panel" aria-labelledby="device-title">
              <h3 id="device-title">耳机分布</h3>
              <div id="device-chart" className="metric-bars" />
            </section>
            <section className="glass-panel metric-panel hour-panel" aria-labelledby="hour-title">
              <h3 id="hour-title">聆听时段</h3>
              <div className="hour-radar-box">
                <canvas id="hour-radar-canvas" width="148" height="148" aria-label="24 小时聆听雷达分布" />
                <p id="hour-peak-summary" className="hour-peak-pill" />
              </div>
              <div id="hour-chart" className="trend-chart" />
            </section>
            <section className="glass-panel metric-panel" aria-labelledby="weekday-title">
              <h3 id="weekday-title">星期分布</h3>
              <div id="weekday-chart" className="metric-bars" />
            </section>
            <section className="glass-panel metric-panel" aria-labelledby="volume-title">
              <h3 id="volume-title">音量分布</h3>
              <div id="volume-chart" className="metric-bars" />
            </section>
            <section className="glass-panel metric-panel source-panel" aria-labelledby="source-title">
              <h3 id="source-title">记录来源</h3>
              <div id="source-chart" className="metric-bars" />
            </section>
          </div>

          <div className="persona-highlights-grid">
            <section className="glass-panel persona-spotlight" aria-labelledby="persona-card-title">
              <h3 id="persona-card-title">聆听人格</h3>
              <p className="persona-title-display" id="profile-label">
                –
              </p>
              <div id="profile-detail" className="persona-traits" />
            </section>
            <section className="glass-panel records-spotlight" aria-labelledby="records-card-title">
              <h3 id="records-card-title">报告详情</h3>
              <dl id="report-details" className="records-list" />
            </section>
          </div>
        </div>

        <div
          className="report-tab-panel"
          data-report-panel="fun"
          role="tabpanel"
          aria-labelledby="report-tab-fun"
          hidden
        >
          <div className="fun-insights-grid">
            <section
              id="timemachine-panel"
              className="glass-panel timemachine-panel"
              aria-labelledby="timemachine-title"
            >
              <div className="fun-card-head">
                <div>
                  <h3 id="timemachine-title">聆听时光机</h3>
                  <p className="muted">将累计聆听分钟数换算成直观的生活刻度</p>
                </div>
              </div>
              <div id="timemachine-grid" className="timemachine-grid" />
              <p id="timemachine-quote" className="timemachine-quote" />
              <div className="report-who-box">
                <div className="lab-readout-row">
                  <span className="muted">WHO 暴露负荷</span>
                  <strong id="report-who-pct">–</strong>
                </div>
                <div className="who-safety-track" aria-hidden="true">
                  <div id="report-who-fill" className="who-safety-fill is-safe" />
                </div>
                <p id="report-who-hint" className="muted" />
              </div>
            </section>

            <section id="badges-panel" className="glass-panel badges-panel" aria-labelledby="badges-title">
              <div className="fun-card-head">
                <div>
                  <h3 id="badges-title">聆听成就勋章</h3>
                  <p id="badges-summary" className="muted" />
                </div>
                <div className="segmented badge-filter-switch" role="group" aria-label="勋章筛选">
                  <button type="button" data-badge-filter="all" aria-pressed="true">
                    全部徽章
                  </button>
                  <button type="button" data-badge-filter="unlocked" aria-pressed="false">
                    已解锁
                  </button>
                  <button type="button" data-badge-filter="locked" aria-pressed="false">
                    待解锁
                  </button>
                </div>
              </div>
              <div id="badges-categories" className="badge-categories-bar" role="group" aria-label="勋章分类筛选" />
              <div
                id="badge-selected-detail"
                className="badge-selected-detail"
                role="region"
                aria-live="polite"
                hidden
              />
              <div id="badges-grid" className="badges-grid" />
            </section>
          </div>
        </div>

        <div
          className="report-tab-panel"
          data-report-panel="compare"
          role="tabpanel"
          aria-labelledby="report-tab-compare"
          hidden
        >
          <section id="pk-panel" className="glass-panel pk-panel" aria-labelledby="pk-title">
            <div className="pk-header">
              <h3 id="pk-title">双耳机对决台</h3>
              <div className="pk-selectors">
                <select id="pk-first" aria-label="对比耳机一" />
                <button
                  id="pk-swap"
                  type="button"
                  className="button button-secondary button-small pk-swap-btn"
                  aria-label="对调两副耳机"
                  title="对调两副耳机"
                >
                  ⇄
                </button>
                <select id="pk-second" aria-label="对比耳机二" />
              </div>
            </div>
            <div id="pk-results" className="pk-results" />
            <p id="pk-verdict" className="pk-verdict" role="status" hidden />
          </section>
        </div>
      </div>

      <div className="report-footer glass-panel">
        <a className="button button-secondary button-small" href="/leaderboard">
          查看聆听排行榜
        </a>
        <button id="clear-import" type="button" className="button button-quiet button-small">
          清除本次导入
        </button>
      </div>
    </section>
  );
}
