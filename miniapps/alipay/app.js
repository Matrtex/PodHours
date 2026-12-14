// PodHours 小程序入口：仅保存当前报告，原始聆听记录不会上传。
var platform = require('./utils/platform');

App({
  globalData: {
    report: null,
  },
  onLaunch: function () {
    this.globalData.report = platform.getStorage('podhours-report-v1', null);
  },
  setReport: function (report) {
    this.globalData.report = report;
    platform.setStorage('podhours-report-v1', report);
  },
});
