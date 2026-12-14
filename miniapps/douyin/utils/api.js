// 线上公开榜单接口：优先主域名，失败自动回退备用 API 域名。
var platform = require('./platform');

var ORIGINS = ['https://podhours.daipai.dev', 'https://podhours-api.daipai.dev'];
var WEB_URL = 'https://podhours.daipai.dev/';

function getJson(path) {
  var index = 0;
  function attempt(lastError) {
    if (index >= ORIGINS.length) return Promise.reject(lastError || new Error('网络不可用'));
    var origin = ORIGINS[index];
    index += 1;
    return platform.request(origin + path).then(function (res) {
      if (res.status >= 200 && res.status < 300 && res.data && typeof res.data === 'object') return res.data;
      return attempt(new Error('HTTP ' + res.status));
    }, attempt);
  }
  return attempt(null);
}

function fetchBoard(period) {
  return getJson('/api/v2/board/' + period);
}

function fetchInsights() {
  return getJson('/api/v2/insights');
}

module.exports = {
  ORIGINS: ORIGINS,
  WEB_URL: WEB_URL,
  getJson: getJson,
  fetchBoard: fetchBoard,
  fetchInsights: fetchInsights,
};
