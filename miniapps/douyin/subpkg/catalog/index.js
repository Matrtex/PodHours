// 1,777 款音频设备目录分包：预建轻量检索索引、输入防抖与增量路径 setData，避免低端机掉帧
var platform = require('../../utils/platform');
var insets = require('../../utils/display-insets');
var catalog = require('./data');

var FAV_KEY = 'podhours-catalog-favs-v1';
var PAGE_SIZE = 40;
// 模块首次载入时一次性生成小写检索串，避免每次输入重复拼接 1,777 次字符串
var HAYSTACK = catalog.devices.map(function (d) {
  return (d[0] + ' ' + d[2] + ' ' + (d[3] || []).join(' ')).toLowerCase();
});

function formatDevice(d, favs) {
  return {
    brand: d[0],
    categoryKey: d[1],
    categoryLabel: catalog.categories[d[1]] || d[1],
    name: d[2],
    aliases: (d[3] || []).join(' / '),
    release: d[4] || '',
    desc: d[5] || '',
    fav: !!favs[d[2]],
  };
}

Page(
  insets.withInsets({
    data: {
      query: '',
      category: 'all',
      onlyFav: false,
      categories: [],
      total: catalog.devices.length,
      matched: catalog.devices.length,
      visible: [],
      hasMore: false,
      selected: null,
    },

    onLoad: function () {
      var cats = [{ key: 'all', label: '全部分类' }];
      Object.keys(catalog.categories).forEach(function (k) {
        cats.push({ key: k, label: catalog.categories[k] });
      });
      this._favs = platform.getStorage(FAV_KEY, {});
      this._matched = [];
      this._shown = 0;
      this._searchTimer = null;
      this.setData({ categories: cats });
      this.rebuildFilter();
    },

    onUnload: function () {
      if (this._searchTimer) clearTimeout(this._searchTimer);
    },

    rebuildFilter: function () {
      var q = (this.data.query || '').trim().toLowerCase();
      var cat = this.data.category;
      var onlyFav = this.data.onlyFav;
      var favs = this._favs || {};
      var matched = [];

      for (var i = 0; i < catalog.devices.length; i += 1) {
        var d = catalog.devices[i];
        if (cat !== 'all' && d[1] !== cat) continue;
        if (onlyFav && !favs[d[2]]) continue;
        if (q && HAYSTACK[i].indexOf(q) < 0) continue;
        matched.push(d);
      }

      this._matched = matched;
      var firstBatch = matched.slice(0, PAGE_SIZE).map(function (d) {
        return formatDevice(d, favs);
      });
      this._shown = firstBatch.length;
      this.setData({
        matched: matched.length,
        visible: firstBatch,
        hasMore: matched.length > firstBatch.length,
      });
    },

    onSearch: function (e) {
      var self = this;
      var val = e.detail.value || '';
      this.data.query = val;
      if (this._searchTimer) clearTimeout(this._searchTimer);
      this._searchTimer = setTimeout(function () {
        self.setData({ query: val });
        self.rebuildFilter();
      }, 120);
    },

    selectCategory: function (e) {
      var key = (e.currentTarget.dataset || e.target.dataset).key || 'all';
      this.setData({ category: key });
      this.rebuildFilter();
    },

    toggleOnlyFav: function () {
      this.setData({ onlyFav: !this.data.onlyFav });
      this.rebuildFilter();
    },

    // 增量路径 setData，仅向渲染层传递新增的 40 条数据，避免整包数组反复序列化
    loadMore: function () {
      var start = this._shown;
      var favs = this._favs || {};
      var next = this._matched.slice(start, start + PAGE_SIZE);
      if (!next.length) return;
      var patch = { hasMore: this._matched.length > start + next.length };
      for (var i = 0; i < next.length; i += 1) {
        patch['visible[' + (start + i) + ']'] = formatDevice(next[i], favs);
      }
      this._shown = start + next.length;
      this.setData(patch);
    },

    openDetail: function (e) {
      var idx = Number((e.currentTarget.dataset || e.target.dataset).index);
      var item = this.data.visible[idx];
      if (item) this.setData({ selected: item });
    },

    closeDetail: function () {
      this.setData({ selected: null });
    },

    noop: function () {},

    toggleFav: function (e) {
      var name = (e.currentTarget.dataset || e.target.dataset).name;
      if (!name) return;
      if (this._favs[name]) delete this._favs[name];
      else this._favs[name] = true;
      platform.setStorage(FAV_KEY, this._favs);
      if (this.data.selected && this.data.selected.name === name) {
        this.setData({ 'selected.fav': !!this._favs[name] });
      }
      this.rebuildFilter();
    },
  })
);
