// 报告页：核心指标、14 天趋势、24 小时分布、设备排行、WHO 负荷与成就
var platform = require('../../utils/platform');
var insets = require('../../utils/display-insets');

Page(
  insets.withInsets({
    data: {
      report: null,
    },

    onShow: function () {
      this.setData({ report: getApp().globalData.report });
    },

    goHome: function () {
      platform.switchTab('/pages/index/index');
    },

    copySummary: function () {
      var r = this.data.report;
      if (!r) return;
      platform.copyText(
        '我的 PodHours 聆听报告：累计 ' +
          r.totalLabel +
          '，平均 ' +
          r.avgDb +
          ' dB，最常用 ' +
          (r.devices[0] ? r.devices[0].name : '—') +
          '。https://podhours.daipai.dev/'
      );
      platform.toast('已复制报告摘要');
    },
  })
);
