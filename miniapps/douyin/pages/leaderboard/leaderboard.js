// 排行榜页：读取公开周 / 月 / 年榜单与群体均值，主域不可用时自动切换备用 API 域
var platform = require('../../utils/platform');
var insets = require('../../utils/display-insets');
var api = require('../../utils/api');
var reportUtil = require('../../utils/report');

Page(
  insets.withInsets({
    data: {
      period: 'week',
      loading: true,
      error: '',
      participants: 0,
      avgLabel: '—',
      medianLabel: '—',
      p90Label: '—',
      entries: [],
    },

    onLoad: function () {
      this.loadBoard('week');
    },

    onPullDownRefresh: function () {
      this.loadBoard(this.data.period);
    },

    switchPeriod: function (e) {
      var period = (e.currentTarget.dataset || e.target.dataset).period;
      if (!period || period === this.data.period) return;
      this.setData({ period: period });
      this.loadBoard(period);
    },

    loadBoard: function (period) {
      var self = this;
      this.setData({ loading: true, error: '' });
      Promise.all([
        api.fetchBoard(period),
        api.fetchInsights().catch(function () {
          return null;
        }),
      ])
        .then(function (pair) {
          var board = pair[0] || {};
          var insights = pair[1] && pair[1].periods ? pair[1].periods[period] : null;
          var entries = (board.entries || []).slice(0, 50).map(function (item) {
            return {
              rank: item.rank,
              nickname: item.nickname || '匿名用户',
              label: reportUtil.formatMinutes(item.minutes || 0),
            };
          });
          self.setData({
            loading: false,
            entries: entries,
            participants: insights ? insights.participants || entries.length : entries.length,
            avgLabel: insights && insights.averageMinutes ? reportUtil.formatMinutes(insights.averageMinutes) : '—',
            medianLabel: insights && insights.medianMinutes ? reportUtil.formatMinutes(insights.medianMinutes) : '—',
            p90Label: insights && insights.p90Minutes ? reportUtil.formatMinutes(insights.p90Minutes) : '—',
          });
          platform.stopPullDownRefresh();
        })
        .catch(function () {
          self.setData({ loading: false, error: '当前无法连接到榜单服务，请稍后下拉刷新或前往完整网页版查看。' });
          platform.stopPullDownRefresh();
        });
    },

    openWebBoard: function () {
      platform.navigateTo('/pages/webview/webview?path=/leaderboard');
    },
  })
);
