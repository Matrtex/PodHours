package dev.daipai.podhours;

import android.app.Activity;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.TextView;
import java.util.Locale;

/**
 * 原生「耳机工具」标签页：WHO 安全聆听预算、5 分钟护耳小憩计时、主动降噪对比、
 * 原生 AudioTrack 左右耳低音贴合试听、除尘扫频、6k–20kHz 高频听力极限与冬夜护耳白噪音。
 */
final class ToolsTab {
    private final Activity activity;
    private final NativeTheme theme;
    private final AudioManager audioManager;
    private final NativeAudioLab audioLab;
    private final Handler handler = new Handler(Looper.getMainLooper());

    private int breakSec = 300;
    private boolean breakRunning;
    private int ancOff = 6;
    private int ancOn = 2;
    private int hearingFreq = 12000;
    private boolean sweepRunning;
    private final boolean[] noiseRunning = { false };
    private TextView breakClockTv;
    private Button breakBtn;
    private Runnable breakTick;

    ToolsTab(Activity activity, NativeTheme theme, AudioManager audioManager, NativeAudioLab audioLab) {
        this.activity = activity;
        this.theme = theme;
        this.audioManager = audioManager;
        this.audioLab = audioLab;
    }

    View build() {
        ScrollView scroll = new ScrollView(activity);
        LinearLayout root = new LinearLayout(activity);
        root.setOrientation(LinearLayout.VERTICAL);
        int pad = NativeUi.dp(activity, 16);
        root.setPadding(pad, NativeUi.dp(activity, 12), pad, NativeUi.dp(activity, 28));

        // 1. 当前音频输出路由
        LinearLayout outCard = NativeUi.card(activity, theme);
        outCard.addView(NativeUi.heading(activity, theme, "当前音频输出路由", 16));
        TextView outTv = NativeUi.muted(activity, theme, describeAudioOutput(), 13);
        outTv.setPadding(0, NativeUi.dp(activity, 6), 0, NativeUi.dp(activity, 10));
        outCard.addView(outTv);
        outCard.addView(NativeUi.pillButton(activity, theme, "刷新检测输出设备", false,
                () -> outTv.setText(describeAudioOutput())));
        root.addView(outCard);

        // 2. WHO 安全聆听预算
        LinearLayout whoCard = NativeUi.card(activity, theme);
        whoCard.addView(NativeUi.heading(activity, theme, "WHO 每日安全聆听预算", 16));
        TextView dbTv = NativeUi.heading(activity, theme, "75 dB · 约 127 小时 / 周", 20);
        dbTv.setTextColor(theme.accent);
        dbTv.setPadding(0, NativeUi.dp(activity, 8), 0, NativeUi.dp(activity, 4));
        TextView dbTip = NativeUi.muted(activity, theme, "安全舒适区，长时间佩戴听力风险较低", 12);
        SeekBar dbBar = new SeekBar(activity);
        dbBar.setMax(50);
        dbBar.setProgress(20); // 55 + 20 = 75 dB
        dbBar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar sb, int p, boolean u) {
                int db = 55 + p;
                double wk = ListeningModels.whoAllowedHours(db);
                String wkStr = wk >= 100 ? Math.round(wk) + " 小时 / 周" : String.format(Locale.US, "%.1f 小时 / 周", wk);
                dbTv.setText(db + " dB · 约 " + wkStr);
                dbTv.setTextColor(db <= 75 ? theme.accent : (db <= 85 ? theme.warn : theme.danger));
                dbTip.setText(db <= 75 ? "安全舒适区，适合日常长时间聆听"
                        : (db <= 85 ? "中等声级负荷，建议每听 60 分钟休息 5 分钟" : "高音量预警区，请尽快调低音量或开启主动降噪"));
            }
            @Override public void onStartTrackingTouch(SeekBar sb) { }
            @Override public void onStopTrackingTouch(SeekBar sb) { }
        });
        whoCard.addView(dbTv);
        whoCard.addView(dbBar);
        whoCard.addView(dbTip);
        root.addView(whoCard);

        // 3. 原生 AudioTrack 声学自检（耳塞贴合 + 除尘扫频 + 高频极限）
        LinearLayout labCard = NativeUi.card(activity, theme);
        labCard.addView(NativeUi.heading(activity, theme, "原生声学自测与护理（AudioTrack）", 16));
        TextView labStatus = NativeUi.muted(activity, theme, "请先将媒体音量调至舒适低档再点击试听", 12);
        labStatus.setPadding(0, NativeUi.dp(activity, 4), 0, NativeUi.dp(activity, 10));
        labCard.addView(labStatus);

        LinearLayout earRow = new LinearLayout(activity);
        earRow.setOrientation(LinearLayout.HORIZONTAL);
        Button leftBtn = NativeUi.pillButton(activity, theme, "试听左耳低音", false, () -> {
            labStatus.setText("正在播放左耳 125 Hz 低音…");
            audioLab.playChannelBass(-1, () -> activity.runOnUiThread(() -> labStatus.setText("左耳低音测试完成")));
        });
        Button rightBtn = NativeUi.pillButton(activity, theme, "试听右耳低音", false, () -> {
            labStatus.setText("正在播放右耳 125 Hz 低音…");
            audioLab.playChannelBass(1, () -> activity.runOnUiThread(() -> labStatus.setText("右耳低音测试完成")));
        });
        addHalf(earRow, leftBtn, false);
        addHalf(earRow, rightBtn, true);
        labCard.addView(earRow);

        LinearLayout sweepRow = new LinearLayout(activity);
        sweepRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        slp.topMargin = NativeUi.dp(activity, 8);
        sweepRow.setLayoutParams(slp);
        Button sweepBtn = NativeUi.pillButton(activity, theme, "除尘轻柔扫频", false, () -> {
            ReportFunSection.markLabUsed(activity);
            labStatus.setText("正在进行 100→300 Hz 扫频…");
            audioLab.playDustSweep(() -> activity.runOnUiThread(() -> labStatus.setText("扫频结束")));
        });
        Button stopBtn = NativeUi.pillButton(activity, theme, "停止全部声音", false, () -> {
            audioLab.stop();
            sweepRunning = false;
            noiseRunning[0] = false;
            labStatus.setText("已停止音频输出");
        });
        addHalf(sweepRow, sweepBtn, false);
        addHalf(sweepRow, stopBtn, true);
        labCard.addView(sweepRow);

        TextView freqTv = NativeUi.muted(activity, theme, "高频听力极限与听觉年龄测验：12,000 Hz", 13);
        freqTv.setPadding(0, NativeUi.dp(activity, 12), 0, 0);
        TextView ageResultTv = NativeUi.muted(activity, theme, "", 13);
        ageResultTv.setTextColor(theme.accent);
        ageResultTv.setPadding(0, NativeUi.dp(activity, 6), 0, 0);
        ageResultTv.setVisibility(View.GONE);
        SeekBar freqBar = new SeekBar(activity);
        freqBar.setMax(140); // 6000 + p*100 -> 20000 Hz
        freqBar.setProgress(60);
        freqBar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar sb, int p, boolean u) {
                hearingFreq = 6000 + p * 100;
                freqTv.setText(String.format(Locale.US, "高频听力极限与听觉年龄测验：%,d Hz", hearingFreq));
            }
            @Override public void onStartTrackingTouch(SeekBar sb) { }
            @Override public void onStopTrackingTouch(SeekBar sb) { }
        });
        labCard.addView(freqTv);
        labCard.addView(freqBar);

        LinearLayout hearRow = new LinearLayout(activity);
        hearRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams hlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        hlp.topMargin = NativeUi.dp(activity, 6);
        hearRow.setLayoutParams(hlp);
        Button autoSweepBtn = NativeUi.pillButton(activity, theme, "自动扫频测听觉年龄", true, () -> {
            ReportFunSection.markLabUsed(activity);
            sweepRunning = true;
            hearingFreq = 6000;
            freqBar.setProgress(0);
            ageResultTv.setVisibility(View.GONE);
            labStatus.setText("6 kHz → 20 kHz 缓步爬升中，刚听不见时点「我听不见了」定格…");
            audioLab.startHearingSweep(6000, 20000, 18,
                    hz -> activity.runOnUiThread(() -> {
                        if (!sweepRunning) return;
                        hearingFreq = hz;
                        freqBar.setProgress(Math.max(0, Math.min(140, (hz - 6000) / 100)));
                        freqTv.setText(String.format(Locale.US, "高频听力极限与听觉年龄测验：%,d Hz", hz));
                    }),
                    () -> activity.runOnUiThread(() -> {
                        if (!sweepRunning) return;
                        sweepRunning = false;
                        ageResultTv.setText(ToolsFunLabSection.evaluateHearingAge(20000));
                        ageResultTv.setVisibility(View.VISIBLE);
                        labStatus.setText("自动扫频已完成");
                    }),
                    () -> activity.runOnUiThread(() -> {
                        sweepRunning = false;
                        ageResultTv.setVisibility(View.GONE);
                        labStatus.setText("音频输出初始化失败，请确认耳机连接和系统音量后重试");
                    }));
        });
        Button lockBtn = NativeUi.pillButton(activity, theme, "我听不见了 / 定格", false, () -> {
            if (!sweepRunning || !audioLab.isPlaying()) {
                labStatus.setText("请先启动自动扫频，在听不见声音时再点击定格");
                return;
            }
            audioLab.stop();
            sweepRunning = false;
            ageResultTv.setText(ToolsFunLabSection.evaluateHearingAge(hearingFreq));
            ageResultTv.setVisibility(View.VISIBLE);
            labStatus.setText("已定格听觉极限频率");
        });
        addHalf(hearRow, autoSweepBtn, false);
        addHalf(hearRow, lockBtn, true);
        labCard.addView(hearRow);

        Button toneBtn = NativeUi.pillButton(activity, theme, "点播当前频段纯音", false, () -> {
            ReportFunSection.markLabUsed(activity);
            sweepRunning = false;
            labStatus.setText(String.format(Locale.US, "正在播放 %,d Hz 纯音…", hearingFreq));
            audioLab.playPureTone(hearingFreq, () -> activity.runOnUiThread(() -> labStatus.setText("纯音播放完成")));
        });
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        tlp.topMargin = NativeUi.dp(activity, 6);
        toneBtn.setLayoutParams(tlp);
        labCard.addView(toneBtn);
        labCard.addView(ageResultTv);
        root.addView(labCard);

        // 4. 360° 空间声场盲测雷达小游戏 + 5 轨冬日音景混音器（与 Web 端完全同步）
        root.addView(ToolsFunLabSection.buildSpatialRadarCard(activity, theme, audioLab, handler));
        root.addView(ToolsFunLabSection.buildSoundscapeMixerCard(activity, theme, audioLab, handler, noiseRunning));

        // 5. 主动降噪主观自评 + 5 分钟护耳小憩
        LinearLayout ancCard = NativeUi.card(activity, theme);
        ancCard.addView(NativeUi.heading(activity, theme, "主动降噪主观对比", 16));
        TextView ancResult = NativeUi.muted(activity, theme, ancSummary(), 13);
        ancResult.setTextColor(theme.accent);
        ancResult.setPadding(0, NativeUi.dp(activity, 4), 0, NativeUi.dp(activity, 8));
        ancCard.addView(ancResult);
        addAncBar(ancCard, "关闭降噪环境吵闹度", ancOff, v -> { ancOff = v; ancResult.setText(ancSummary()); });
        addAncBar(ancCard, "开启降噪环境吵闹度", ancOn, v -> { ancOn = v; ancResult.setText(ancSummary()); });
        root.addView(ancCard);

        LinearLayout breakCard = NativeUi.card(activity, theme);
        breakCard.addView(NativeUi.heading(activity, theme, "护耳小憩计时器", 16));
        breakClockTv = NativeUi.heading(activity, theme, formatClock(breakSec), 32);
        breakClockTv.setTextColor(theme.accent);
        breakClockTv.setPadding(0, NativeUi.dp(activity, 8), 0, NativeUi.dp(activity, 8));
        breakBtn = NativeUi.pillButton(activity, theme, breakRunning ? "停止小憩" : "开始 5 分钟护耳小憩", false, this::toggleBreak);
        breakCard.addView(breakClockTv);
        breakCard.addView(breakBtn);
        root.addView(breakCard);

        scroll.addView(root);
        return scroll;
    }

    void release() {
        handler.removeCallbacksAndMessages(null);
        // 离开工具页移除倒计时时同步停止音频引擎，避免音景定时关闭失效后继续常驻播放
        audioLab.stop();
        breakRunning = false;
        sweepRunning = false;
        noiseRunning[0] = false;
    }

    private void toggleBreak() {
        if (breakRunning) {
            if (breakTick != null) handler.removeCallbacks(breakTick);
            breakRunning = false;
            breakSec = 300;
            breakClockTv.setText(formatClock(breakSec));
            breakBtn.setText("开始 5 分钟护耳小憩");
            return;
        }
        breakRunning = true;
        breakSec = 300;
        breakBtn.setText("停止小憩");
        breakTick = new Runnable() {
            @Override public void run() {
                if (!breakRunning) return;
                breakSec--;
                if (breakSec <= 0) {
                    breakRunning = false;
                    breakSec = 300;
                    breakClockTv.setText("小憩完成 ✓");
                    breakBtn.setText("开始 5 分钟护耳小憩");
                } else {
                    breakClockTv.setText(formatClock(breakSec));
                    handler.postDelayed(this, 1000);
                }
            }
        };
        handler.postDelayed(breakTick, 1000);
    }

    private String formatClock(int sec) {
        return String.format(Locale.US, "%02d:%02d", sec / 60, sec % 60);
    }

    private String ancSummary() {
        int drop = ancOff > 0 ? Math.max(0, Math.round((ancOff - ancOn) * 100f / ancOff)) : 0;
        return "主观环境声下降 " + drop + "%（关 " + ancOff + "/10 → 开 " + ancOn + "/10）";
    }

    private interface IntCallback {
        void onValue(int value);
    }

    private void addAncBar(LinearLayout parent, String title, int init, IntCallback callback) {
        TextView tv = NativeUi.muted(activity, theme, title + "：" + init + " / 10", 12);
        SeekBar bar = new SeekBar(activity);
        bar.setMax(10);
        bar.setProgress(init);
        bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override
            public void onProgressChanged(SeekBar seekBar, int progress, boolean fromUser) {
                tv.setText(title + "：" + progress + " / 10");
                if (fromUser) callback.onValue(progress);
            }

            @Override
            public void onStartTrackingTouch(SeekBar seekBar) {}

            @Override
            public void onStopTrackingTouch(SeekBar seekBar) {}
        });
        parent.addView(tv);
        parent.addView(bar);
    }

    private void addHalf(LinearLayout row, Button btn, boolean marginLeft) {
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 42), 1f);
        if (marginLeft) lp.leftMargin = NativeUi.dp(activity, 8);
        btn.setLayoutParams(lp);
        row.addView(btn);
    }

    private String describeAudioOutput() {
        AudioOutputs out = new AudioOutputs(audioManager);
        AudioDeviceInfo hp = out.activeHeadphone();
        String dev = hp != null && hp.getProductName() != null ? hp.getProductName().toString().trim() : "扬声器 / 未识别外接耳机";
        return "本机：" + AudioOutputs.host() + "\n当前耳机路由：" + dev + "（可用输出 " + out.available.size() + " 项）";
    }
}
