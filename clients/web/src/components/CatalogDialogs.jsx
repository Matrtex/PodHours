// 设备目录相关弹窗：设备详情、多设备参数横评与「今天戴哪副」抽签机
export default function CatalogDialogs() {
  return (
    <>
      <dialog id="catalog-dialog" className="poster-dialog device-dialog" aria-labelledby="catalog-model-name">
        <header>
          <h2 id="catalog-model-name" dir="auto">
            设备型号
          </h2>
          <div className="catalog-dialog-actions">
            <button
              id="catalog-favorite"
              type="button"
              className="button button-quiet"
              aria-label="收藏型号"
              aria-pressed="false"
              title="收藏型号"
            >
              <span aria-hidden="true">☆</span>
            </button>
            <form method="dialog">
              <button type="submit" className="button button-quiet" aria-label="关闭设备详情" autoFocus>
                ×
              </button>
            </form>
          </div>
        </header>
        <div className="catalog-detail">
          <div className="catalog-detail-artwork">
            <div id="catalog-model-icon" className="catalog-icon" />
            <p id="catalog-photo-credit" className="catalog-photo-credit" hidden>
              <a target="_blank" rel="noopener noreferrer" />
              {' · '}
              <a target="_blank" rel="noopener noreferrer" />
            </p>
          </div>
          <section id="catalog-summary-card" className="catalog-summary-card" hidden>
            <div className="catalog-summary-head">
              <h3>产品介绍</h3>
              <span id="catalog-spec-source" className="catalog-source-badge">
                官方资料
              </span>
            </div>
            <p id="catalog-spec-desc" className="catalog-summary-text" dir="auto" />
          </section>
          <section id="catalog-specs-section" className="catalog-specs-section" hidden>
            <h3 className="catalog-specs-title">核心参数</h3>
            <div id="catalog-specs-grid" className="catalog-specs-grid" />
          </section>
          <dl>
            <div>
              <dt>品牌</dt>
              <dd id="catalog-model-brand" dir="auto" />
            </div>
            <div>
              <dt>分类</dt>
              <dd id="catalog-model-form" />
            </div>
            <div id="catalog-model-release-row" hidden>
              <dt>发布与定位</dt>
              <dd id="catalog-model-release" dir="auto" />
            </div>
            <div id="catalog-model-aliases-row" hidden>
              <dt>编号与别名</dt>
              <dd id="catalog-model-aliases" dir="auto" />
            </div>
          </dl>
          <div className="catalog-detail-footer">
            <p id="catalog-car-note" className="muted" hidden>
              原厂音响配置因车型版本和地区而异。
            </p>
            <div className="catalog-detail-links">
              <button
                id="catalog-dialog-compare"
                type="button"
                className="button button-secondary button-small"
                aria-pressed="false"
              >
                ＋ 加入对比
              </button>
              <a
                id="catalog-official-link"
                className="button button-secondary button-small"
                target="_blank"
                rel="noopener noreferrer"
                hidden
              >
                查看官网
              </a>
            </div>
          </div>
          <section className="catalog-cabinet-box" aria-labelledby="catalog-cabinet-title">
            <h3 id="catalog-cabinet-title">我的耳机柜</h3>
            <div id="catalog-cabinet-tags" className="cabinet-tags" role="group" aria-label="我的耳机柜" />
            <label className="cabinet-note-label" htmlFor="catalog-cabinet-note">
              私人听感手记（仅存当前浏览器）
            </label>
            <input id="catalog-cabinet-note" type="text" maxLength={120} autoComplete="off" />
          </section>
        </div>
      </dialog>

      <dialog
        id="catalog-compare-dialog"
        className="poster-dialog compare-dialog"
        aria-labelledby="catalog-compare-title"
      >
        <header>
          <h2 id="catalog-compare-title">多设备参数横评</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭对比">
              ×
            </button>
          </form>
        </header>
        <div id="catalog-compare-grid" className="compare-grid" />
      </dialog>

      <dialog
        id="catalog-roulette-dialog"
        className="poster-dialog device-dialog roulette-dialog"
        aria-labelledby="catalog-roulette-title"
      >
        <header>
          <h2 id="catalog-roulette-title">今天戴哪副 · 抽签机</h2>
          <form method="dialog">
            <button type="submit" className="button button-quiet" aria-label="关闭抽签机">
              ×
            </button>
          </form>
        </header>
        <div className="roulette-controls">
          <label>
            挑选范围
            <select id="roulette-source" defaultValue="all">
              <option value="all">全图库设备</option>
              <option value="favorites">仅收藏与耳机柜</option>
            </select>
          </label>
          <label>
            使用场景
            <select id="roulette-scene" defaultValue="all">
              <option value="all">全部场景</option>
              <option value="commute">通勤降噪</option>
              <option value="focus">专注办公</option>
              <option value="sport">运动健身</option>
              <option value="sleep">睡前轻听</option>
              <option value="hifi">客厅 Hi-Fi</option>
            </select>
          </label>
        </div>
        <div id="roulette-stage" className="roulette-stage">
          <div id="roulette-icon" className="catalog-icon" />
          <strong id="roulette-name" dir="auto">
            准备就绪
          </strong>
          <p id="roulette-meta" className="muted">
            选好范围与场景，转动抽签选一副今日佩戴的设备
          </p>
        </div>
        <div className="roulette-actions">
          <button id="roulette-spin" type="button" className="button button-primary button-small">
            开始抽签
          </button>
          <button id="roulette-view-detail" type="button" className="button button-secondary button-small" hidden>
            查看详情
          </button>
        </div>
      </dialog>
    </>
  );
}
