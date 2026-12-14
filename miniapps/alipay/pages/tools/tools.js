// 工具页：WHO 安全聆听预算、护耳小憩计时器、异形屏与屏幕边缘手调
var platform = require('../../utils/platform');
var insets = require('../../utils/display-insets');
var reportUtil = require('../../utils/report');

var BREAK_SECONDS = 5 * 60;

Page(
  insets.withInsets({
    data: {
      db: 75,
      weeklyHours: '126.9 小时',
      dailyLabel: '约 18.1 小时 / 天',
      levelText: '安全舒适区，长时间佩戴风险较低',
      levelClass: 'safe',
      breakRunning: false,
      breakRemain: '05:00',
      ancOff: 6,
      ancOn: 2,
      ancDrop: '下降 67% · 降噪显著',
      prefs: insets.DEFAULTS,
      previewFrame: false,
      presetKey: 'standard',
    },

    onLoad: function () {
      this.syncPrefs(insets.loadInsets(), false);
      this.updateBudget(75);
    },

    onUnload: function () {
      this.clearBreakTimer();
    },

    // 计算 WHO 声级每周安全预算（80 dB = 40h，每升 3 dB 减半）
    updateBudget: function (db) {
      var val = Math.max(55, Math.min(105, Number(db) || 75));
      var hours = reportUtil.whoAllowedHours(val);
      var weekly = hours >= 100 ? Math.round(hours) + ' 小时' : Math.round(hours * 10) / 10 + ' 小时';
      var daily = hours / 7;
      var dailyStr =
        daily >= 1 ? '约 ' + Math.round(daily * 10) / 10 + ' 小时 / 天' : '约 ' + Math.round(daily * 60) + ' 分钟 / 天';
      var levelText =
        val <= 75
          ? '安全舒适区，长时间佩戴风险较低'
          : val <= 85
            ? '中等负荷区，建议每听 60 分钟摘下休息 5 分钟'
            : '高声级预警区，请尽快调低音量或开启降噪';
      this.setData({
        db: val,
        weeklyHours: weekly,
        dailyLabel: dailyStr,
        levelText: levelText,
        levelClass: val <= 75 ? 'safe' : val <= 85 ? 'warn' : 'danger',
      });
    },

    onDbChange: function (e) {
      this.updateBudget(e.detail.value);
    },

    onAncOffChange: function (e) {
      this.updateAnc(Number(e.detail.value), this.data.ancOn);
    },

    onAncOnChange: function (e) {
      this.updateAnc(this.data.ancOff, Number(e.detail.value));
    },

    updateAnc: function (off, on) {
      var drop = off > 0 ? Math.max(0, Math.round(((off - on) / off) * 100)) : 0;
      var desc = drop >= 60 ? '降噪显著' : drop >= 30 ? '日常通勤可用' : '隔音幅度较轻，建议检查耳塞贴合度';
      this.setData({ ancOff: off, ancOn: on, ancDrop: '主观环境声降低 ' + drop + '% · ' + desc });
    },

    clearBreakTimer: function () {
      if (this._timer) {
        clearInterval(this._timer);
        this._timer = null;
      }
    },

    formatClock: function (sec) {
      var m = Math.floor(sec / 60);
      var s = sec % 60;
      return (m < 10 ? '0' + m : '' + m) + ':' + (s < 10 ? '0' + s : '' + s);
    },

    toggleBreak: function () {
      var self = this;
      if (this.data.breakRunning) {
        this.clearBreakTimer();
        this.setData({ breakRunning: false, breakRemain: this.formatClock(BREAK_SECONDS) });
        return;
      }
      var remain = BREAK_SECONDS;
      this.setData({ breakRunning: true, breakRemain: this.formatClock(remain) });
      this._timer = setInterval(function () {
        remain -= 1;
        if (remain <= 0) {
          self.clearBreakTimer();
          self.setData({ breakRunning: false, breakRemain: '05:00' });
          platform.toast('5 分钟护耳小憩完成');
        } else {
          self.setData({ breakRemain: self.formatClock(remain) });
        }
      }, 1000);
    },

    // 异形屏与屏幕边缘避让控制
    syncPrefs: function (next, persist) {
      var merged = Object.assign({}, insets.DEFAULTS, next);
      if (persist) insets.saveInsets(merged);
      this.setData({ prefs: merged, ins: insets.measure(merged) });
    },

    setInsetMode: function (e) {
      var mode = (e.currentTarget.dataset || e.target.dataset).mode;
      this.syncPrefs(Object.assign({}, this.data.prefs, { mode: mode }), true);
    },

    applyPreset: function (e) {
      var key = (e.currentTarget.dataset || e.target.dataset).preset;
      var preset = insets.PRESETS[key];
      if (!preset) return;
      this.setData({ presetKey: key });
      this.syncPrefs(Object.assign({}, this.data.prefs, preset), true);
    },

    onInsetSlide: function (e) {
      var field = (e.currentTarget.dataset || e.target.dataset).field;
      var next = Object.assign({}, this.data.prefs);
      next[field] = Number(e.detail.value) || 0;
      this.syncPrefs(next, true);
    },

    togglePreview: function () {
      this.setData({ previewFrame: !this.data.previewFrame });
    },

    resetInsets: function () {
      this.setData({ presetKey: 'standard', previewFrame: false });
      this.syncPrefs(insets.DEFAULTS, true);
      platform.toast('已恢复系统自动安全区');
    },
    // 调整并持久化液态玻璃通透度
    onGlassChange: function (e) {
      var next = insets.saveGlassOpacity(e && e.detail ? e.detail.value : insets.DEFAULT_GLASS);
      this.setData({
        glassPct: next,
        glassStyle: insets.glassVarsStyle(next),
      });
    },
    setGlassPreset: function (e) {
      var raw = e && e.currentTarget && e.currentTarget.dataset ? e.currentTarget.dataset.pct : insets.DEFAULT_GLASS;
      var next = insets.saveGlassOpacity(raw);
      this.setData({
        glassPct: next,
        glassStyle: insets.glassVarsStyle(next),
      });
      platform.toast('液态玻璃通透度 ' + next + '%');
    },
  })
);
