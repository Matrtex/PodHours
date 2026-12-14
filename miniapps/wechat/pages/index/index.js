// 工作台：示例报告、轻量文件导入、完整网页工作台入口与设备目录
var platform = require('../../utils/platform');
var insets = require('../../utils/display-insets');
var listening = require('../../utils/listening');
var reportUtil = require('../../utils/report');
var sample = require('../../utils/sample-data');

var MAX_BYTES = 12 * 1024 * 1024;

Page(
  insets.withInsets({
    data: {
      loading: false,
      report: null,
      platformName: platform.name,
    },

    onShow: function () {
      this.setData({ report: getApp().globalData.report });
    },

    applyRows: function (rows, exportDate, label) {
      if (!rows.length) {
        platform.toast('文件中没有找到耳机聆听记录');
        return;
      }
      var report = reportUtil.buildReport(rows, exportDate);
      report.sourceLabel = label;
      getApp().setReport(report);
      this.setData({ report: report });
      platform.switchTab('/pages/report/report');
    },

    loadSample: function () {
      var data = sample.generateSampleListeningData();
      this.applyRows(data.rows, data.exportDate, '180 天示例数据');
    },

    chooseFile: function () {
      var self = this;
      platform
        .chooseFile()
        .then(function (file) {
          if (file.size > MAX_BYTES) {
            platform.toast('文件较大，请使用完整网页工作台解析');
            return null;
          }
          self.setData({ loading: true });
          return platform.readText(file.path).then(function (text) {
            self.applyRows(listening.parseListening(file.name, text), 0, file.name || '导入文件');
          });
        })
        .catch(function (err) {
          platform.toast((err && err.message) || '导入失败');
        })
        .then(function () {
          self.setData({ loading: false });
        });
    },

    openWorkbench: function () {
      platform.navigateTo('/pages/webview/webview?path=/import');
    },

    openCatalog: function () {
      platform.navigateTo('/subpkg/catalog/index');
    },

    openReport: function () {
      platform.switchTab('/pages/report/report');
    },

    showPrivacy: function () {
      platform.showModal(
        '隐私声明',
        '1. 本地解析零上传：您导入的健康文件与佩戴记录仅在本机沙箱解析，绝不上传任何服务器。\n' +
          '2. 零账号与零追踪：不要求登录，无第三方广告与统计 SDK。\n' +
          '3. 可选联网：仅在您主动查看榜单或打开完整网页工作台时发起只读网络请求。\n' +
          '4. 非医疗建议：WHO 安全预算与声级统计仅作日常护耳参考，不构成医疗诊断。'
      );
    },
  })
);
