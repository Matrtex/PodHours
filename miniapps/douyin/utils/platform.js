// 统一封装微信 / 支付宝 / 抖音小程序 API 差异，页面代码只依赖本模块，不直接调用 wx / my / tt。
/* global wx, my, tt */
var host = typeof tt !== 'undefined' ? tt : typeof my !== 'undefined' ? my : wx;
var name = typeof tt !== 'undefined' ? 'douyin' : typeof my !== 'undefined' ? 'alipay' : 'wechat';
var isAlipay = name === 'alipay';

function getStorage(key, fallback) {
  try {
    var value = isAlipay ? host.getStorageSync({ key: key }).data : host.getStorageSync(key);
    return value === undefined || value === null || value === '' ? fallback : value;
  } catch (e) {
    return fallback;
  }
}

function setStorage(key, value) {
  try {
    if (isAlipay) host.setStorageSync({ key: key, data: value });
    else host.setStorageSync(key, value);
  } catch (e) {
    // 存储空间不足时静默忽略，不影响主流程
  }
}

function toast(text) {
  if (isAlipay) host.showToast({ content: text, type: 'none' });
  else host.showToast({ title: text, icon: 'none' });
}

function showModal(title, content) {
  if (isAlipay && typeof host.alert === 'function') {
    host.alert({ title: title, content: content, buttonText: '我知道了' });
  } else if (typeof host.showModal === 'function') {
    host.showModal({ title: title, content: content, showCancel: false, confirmText: '我知道了' });
  } else {
    toast(content);
  }
}

function request(url) {
  return new Promise(function (resolve, reject) {
    host.request({
      url: url,
      method: 'GET',
      dataType: 'json',
      timeout: 8000,
      success: function (res) {
        resolve({ status: isAlipay ? res.status : res.statusCode, data: res.data });
      },
      fail: reject,
    });
  });
}

function windowInfo() {
  try {
    return host.getWindowInfo ? host.getWindowInfo() : host.getSystemInfoSync();
  } catch (e) {
    return { windowWidth: 375, windowHeight: 667, screenHeight: 667, statusBarHeight: 20 };
  }
}

// 胶囊按钮位置（微信 / 抖音原生支持，支付宝新版本支持；不支持时返回 null）
function menuButton() {
  try {
    var rect = host.getMenuButtonBoundingClientRect ? host.getMenuButtonBoundingClientRect() : null;
    return rect && rect.width ? rect : null;
  } catch (e) {
    return null;
  }
}

function chooseFile() {
  return new Promise(function (resolve, reject) {
    if (typeof host.chooseMessageFile !== 'function') {
      reject(new Error('当前平台暂不支持选择文件，请使用完整网页工作台导入'));
      return;
    }
    host.chooseMessageFile({
      count: 1,
      type: 'file',
      extension: ['csv', 'json', 'xml', 'txt'],
      success: function (res) {
        var file = (res.tempFiles || [])[0];
        if (file) resolve({ path: file.path, name: file.name || '', size: file.size || 0 });
        else reject(new Error('未选择文件'));
      },
      fail: reject,
    });
  });
}

function readText(path) {
  return new Promise(function (resolve, reject) {
    host.getFileSystemManager().readFile({
      filePath: path,
      encoding: 'utf8',
      success: function (res) {
        resolve(res.data);
      },
      fail: reject,
    });
  });
}

function copyText(text) {
  if (isAlipay) host.setClipboard({ text: text });
  else host.setClipboardData({ data: text });
}

function navigateTo(url) {
  host.navigateTo({ url: url });
}
function switchTab(url) {
  host.switchTab({ url: url });
}
function navigateBack() {
  host.navigateBack({ delta: 1 });
}
function stopPullDownRefresh() {
  if (host.stopPullDownRefresh) host.stopPullDownRefresh();
}

module.exports = {
  name: name,
  getStorage: getStorage,
  setStorage: setStorage,
  toast: toast,
  showModal: showModal,
  request: request,
  windowInfo: windowInfo,
  menuButton: menuButton,
  chooseFile: chooseFile,
  readText: readText,
  copyText: copyText,
  navigateTo: navigateTo,
  switchTab: switchTab,
  navigateBack: navigateBack,
  stopPullDownRefresh: stopPullDownRefresh,
};
