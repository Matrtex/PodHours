// 1,777 款音频设备目录视图：关键词/品牌/分类筛选、收藏与耳机柜、随机转盘及多设备横评栏
export default function CatalogView() {
  return (
    <section
      id="catalog"
      className="container app-view page-section"
      aria-labelledby="catalog-title"
      tabIndex={-1}
      hidden
    >
      <header className="section-header">
        <div className="section-heading">
          <h2 id="catalog-title">音频设备目录</h2>
        </div>
      </header>
      <div className="catalog-filters glass-panel">
        <label>
          {'搜索设备 '}
          <input id="catalog-search" type="search" placeholder="型号、品牌、分类或编号" autoComplete="off" />
        </label>
        <label>
          {'品牌 '}
          <select id="catalog-brand" defaultValue="">
            <option value="">全部品牌</option>
          </select>
        </label>
        <label>
          {'分类 '}
          <select id="catalog-form" defaultValue="">
            <option value="">全部分类</option>
          </select>
        </label>
      </div>
      <div className="catalog-toolbar">
        <p id="catalog-status" className="muted" role="status" />
        <div className="catalog-toolbar-actions">
          <label className="glass-pill-toggle">
            <input id="catalog-favorites-only" type="checkbox" />
            {' 只看收藏'}
          </label>
          <label className="glass-pill-toggle">
            <input id="catalog-cabinet-only" type="checkbox" />
            {' 只看耳机柜'}
          </label>
          <button id="catalog-roulette-open" type="button" className="button button-secondary button-small">
            🎲 今天戴哪副
          </button>
        </div>
      </div>
      <button id="catalog-retry" className="button button-secondary" type="button" hidden>
        重试
      </button>
      <ul id="catalog-list" className="catalog-list" aria-label="音频设备型号" />
      <button id="catalog-more" className="button button-secondary catalog-more" type="button" hidden>
        显示更多型号
      </button>
      <div
        id="catalog-compare-bar"
        className="glass-panel catalog-compare-bar"
        role="region"
        aria-label="多设备参数横评"
        hidden
      >
        <div id="catalog-compare-chips" className="compare-chips" />
        <div className="compare-bar-actions">
          <button id="catalog-compare-open" type="button" className="button button-primary button-small" disabled>
            开始横评 (0/3)
          </button>
          <button id="catalog-compare-clear" type="button" className="button button-quiet button-small">
            清空
          </button>
        </div>
      </div>
    </section>
  );
}
