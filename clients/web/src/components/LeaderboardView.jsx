// 公开排行榜视图：周期切换、群体均值概览、排名表与自愿参与表单
export default function LeaderboardView() {
  return (
    <section
      id="leaderboard"
      className="container app-view page-section leaderboard"
      aria-labelledby="leaderboard-title"
      tabIndex={-1}
      hidden
    >
      <header className="section-header">
        <div className="section-heading">
          <h2 id="leaderboard-title">聆听排行榜</h2>
          <p id="leaderboard-period" className="range-badge muted" />
        </div>
        <div className="segmented period-switch" role="group" aria-label="排行榜周期">
          <button data-period="week" type="button" aria-pressed="false">
            本周
          </button>
          <button data-period="month" type="button" aria-pressed="true">
            本月
          </button>
          <button data-period="year" type="button" aria-pressed="false">
            本年
          </button>
        </div>
      </header>
      <div id="leaderboard-insights" className="glass-panel leaderboard-insights" hidden />
      <div className="leaderboard-grid">
        <div className="glass-panel leaderboard-table">
          <table aria-label="聆听时长排名">
            <thead>
              <tr>
                <th scope="col">排名</th>
                <th scope="col">昵称</th>
                <th scope="col">时长</th>
              </tr>
            </thead>
            <tbody id="leaderboard-rows" />
          </table>
          <div id="leaderboard-empty" className="leaderboard-state">
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="1.5"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <path d="M3 14h2a2 2 0 0 1 2 2v3a2 2 0 0 1-4 0v-7a9 9 0 0 1 18 0v7a2 2 0 0 1-4 0v-3a2 2 0 0 1 2-2h2" />
            </svg>
            <p id="leaderboard-status" role="status">
              正在获取排行榜…
            </p>
          </div>
        </div>

        <aside className="glass-panel join-panel" aria-labelledby="join-title">
          <h3 id="join-title">加入排行榜</h3>
          <p>榜单由参与者自报。确认后仅公开昵称和 UTC 周、月、年的汇总分钟数。请使用同一浏览器更新或移除记录。</p>
          <a id="ranking-import-link" className="button button-secondary button-small" href="/">
            {'先导入健康文件 '}
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              fill="none"
              stroke="currentColor"
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
            >
              <path d="M5 12h14m-7-7 7 7-7 7" />
            </svg>
          </a>
          <form id="ranking-form" hidden>
            <label className="nickname-field" htmlFor="ranking-nickname">
              公开昵称
              <input
                id="ranking-nickname"
                name="nickname"
                type="text"
                maxLength={24}
                required
                autoComplete="nickname"
              />
            </label>
            <div id="ranking-preview" className="ranking-preview" />
            <label className="checkbox-field">
              <input id="ranking-consent" type="checkbox" required />
              {' 我同意公开以上信息'}
            </label>
            <button id="ranking-submit" className="button button-primary button-small" type="submit">
              发布到排行榜
            </button>
          </form>
          <div id="ranking-auto-wrap" className="ranking-auto-wrap" hidden>
            <label className="checkbox-field ranking-auto-label">
              <input id="ranking-auto-sync" type="checkbox" />
              <span>每次自动更新榜单</span>
            </label>
            <p className="ranking-auto-hint muted">
              开启后，每次导入新的 Apple 健康记录将使用当前确认昵称自动更新名次。
            </p>
          </div>
          <button id="ranking-delete" className="button button-secondary button-small" type="button" hidden>
            退出并删除记录
          </button>
          <p id="ranking-feedback" className="status-message" role="status" />
        </aside>
      </div>
    </section>
  );
}
