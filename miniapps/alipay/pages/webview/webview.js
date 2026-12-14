// 完整网页工作台嵌套页：支持大体积 Apple 健康 ZIP 解析与参与线上榜单
var api = require('../../utils/api');

var ALLOWED_PATHS = { '/': true, '/import': true, '/catalog': true, '/tools': true, '/leaderboard': true };

Page({
  data: {
    url: api.WEB_URL,
  },
  onLoad: function (options) {
    var path = (options && options.path) || '/';
    var safePath = ALLOWED_PATHS[path] ? path : '/';
    var base = api.WEB_URL.replace(/\/+$/, '');
    this.setData({ url: base + safePath });
  },
});
