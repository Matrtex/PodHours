package dev.daipai.podhours;

import android.app.Activity;
import android.graphics.Color;
import android.os.Handler;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.SeekBar;
import android.widget.TextView;
import java.util.Locale;
import java.util.Random;

/**
 * Android 原生听音实验室趣味玩法模块（与 Web 端 listening-lab.js / soundscape-mixer.js 1:1 同步）：
 * 1) 360° 空间声场盲测雷达（8 方位九宫格按钮盘 + 5 轮计分与实时反馈）
 * 2) 5 轨冬日音景混音器（雪夜风 / 窗外雨 / 壁炉 / 深夜列车 / 粉噪 + 3 场景预设 + 定时渐弱）
 * 3) 高频听力极限听觉年龄评估辅助
 */
final class ToolsFunLabSection {
    private static final String[][] GRID_DIRS = {
            { "nw", "左前", "315" }, { "n", "正前", "0" }, { "ne", "右前", "45" },
            { "w", "正左", "270" }, { "", "🎧", "-1" }, { "e", "正右", "90" },
            { "sw", "左后", "225" }, { "s", "正后", "180" }, { "se", "右后", "135" }
    };
    private static final String[] TRACK_NAMES = { "雪夜寒风", "窗外细雨", "温暖壁炉", "深夜列车", "护耳粉噪" };

    private ToolsFunLabSection() {}

    static String evaluateHearingAge(int freqHz) {
        String tier;
        if (freqHz >= 17500) tier = "约 18–24 岁敏捷听觉（高频保留极佳）";
        else if (freqHz >= 15500) tier = "约 25–34 岁均衡听觉（日常频段充沛）";
        else if (freqHz >= 13000) tier = "约 35–49 岁沉稳听觉（高频温和衰减）";
        else tier = "约 50+ 岁或受耳机频响上限影响（可换用有线/高解析耳机复测）";
        return String.format(Locale.US, "定格极限：%,d Hz · %s", freqHz, tier);
    }

    /** 360° 空间声场盲测雷达卡片。 */
    static LinearLayout buildSpatialRadarCard(Activity activity, NativeTheme theme,
                                              NativeAudioLab audioLab, Handler handler) {
        LinearLayout card = NativeUi.card(activity, theme);
        card.addView(NativeUi.heading(activity, theme, "360° 空间声场盲测雷达", 16));
        TextView statusTv = NativeUi.muted(activity, theme, "戴好双耳耳机并关闭单声道音频，点击「开始盲测」挑战 5 轮听声辨位。", 12);
        statusTv.setPadding(0, NativeUi.dp(activity, 4), 0, NativeUi.dp(activity, 8));
        card.addView(statusTv);

        final int[] round = { 0 };
        final int[] hits = { 0 };
        final int[] targetIdx = { -1 };
        final boolean[] awaiting = { false };
        final Button[] dirBtns = new Button[9];
        final Random rng = new Random();
        final int[] validSlots = { 0, 1, 2, 3, 5, 6, 7, 8 };

        TextView scoreTv = NativeUi.muted(activity, theme, "", 13);
        scoreTv.setTextColor(theme.accent);
        scoreTv.setPadding(0, NativeUi.dp(activity, 8), 0, 0);
        scoreTv.setVisibility(View.GONE);

        final Button[] replayHolder = new Button[1];
        final Button[] startHolder = new Button[1];
        final Runnable[] nextRoundRef = new Runnable[1];

        Runnable resetBtnColors = () -> {
            for (int idx : validSlots) {
                if (dirBtns[idx] != null) {
                    dirBtns[idx].setTextColor(theme.text);
                    dirBtns[idx].setBackground(NativeTheme.pillDrawable(activity, theme.surfaceStrong, theme.stroke));
                }
            }
        };

        nextRoundRef[0] = () -> {
            resetBtnColors.run();
            round[0]++;
            if (round[0] > 5) {
                awaiting[0] = false;
                targetIdx[0] = -1;
                if (replayHolder[0] != null) replayHolder[0].setEnabled(false);
                int pct = Math.round(hits[0] * 100f / 5f);
                scoreTv.setText("5 轮定位完成：命中 " + hits[0] + "/5（准确率 " + pct + "%）");
                scoreTv.setVisibility(View.VISIBLE);
                statusTv.setText(hits[0] >= 4 ? "空间声场定位表现优异！" : "提示：若总是左右不分，请检查单声道开关或耳塞佩戴。");
                if (startHolder[0] != null) startHolder[0].setText("再来一局");
                return;
            }
            targetIdx[0] = validSlots[rng.nextInt(validSlots.length)];
            awaiting[0] = true;
            if (replayHolder[0] != null) replayHolder[0].setEnabled(true);
            statusTv.setText("第 " + round[0] + "/5 轮：请聆听铃音并点击对应方位");
            double angle = Double.parseDouble(GRID_DIRS[targetIdx[0]][2]);
            ReportFunSection.markLabUsed(activity);
            audioLab.playSpatialCue(angle, null);
        };

        // 3×3 空间方位按钮盘
        for (int r = 0; r < 3; r++) {
            LinearLayout row = new LinearLayout(activity);
            row.setOrientation(LinearLayout.HORIZONTAL);
            LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            if (r > 0) rlp.topMargin = NativeUi.dp(activity, 6);
            row.setLayoutParams(rlp);
            for (int c = 0; c < 3; c++) {
                final int slot = r * 3 + c;
                String label = GRID_DIRS[slot][1];
                Button b = NativeUi.pillButton(activity, theme, label, slot == 4, () -> {
                    if (slot == 4 || !awaiting[0] || targetIdx[0] < 0) return;
                    awaiting[0] = false;
                    boolean hit = slot == targetIdx[0];
                    if (hit) {
                        hits[0]++;
                        dirBtns[slot].setBackground(NativeTheme.pillDrawable(activity, theme.accent, Color.TRANSPARENT));
                        dirBtns[slot].setTextColor(theme.accentInk);
                        statusTv.setText("精准命中：" + GRID_DIRS[targetIdx[0]][1] + "！");
                    } else {
                        dirBtns[slot].setBackground(NativeTheme.pillDrawable(activity, theme.danger, Color.TRANSPARENT));
                        dirBtns[slot].setTextColor(Color.WHITE);
                        dirBtns[targetIdx[0]].setBackground(NativeTheme.pillDrawable(activity, theme.accent, Color.TRANSPARENT));
                        dirBtns[targetIdx[0]].setTextColor(theme.accentInk);
                        statusTv.setText("实际方向是：" + GRID_DIRS[targetIdx[0]][1]);
                    }
                    handler.postDelayed(() -> {
                        if (!activity.isFinishing()) nextRoundRef[0].run();
                    }, 950L);
                });
                if (slot == 4) b.setEnabled(false);
                LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 40), 1f);
                if (c > 0) blp.leftMargin = NativeUi.dp(activity, 6);
                b.setLayoutParams(blp);
                dirBtns[slot] = b;
                row.addView(b);
            }
            card.addView(row);
        }

        LinearLayout ctrlRow = new LinearLayout(activity);
        ctrlRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        clp.topMargin = NativeUi.dp(activity, 10);
        ctrlRow.setLayoutParams(clp);

        Button startBtn = NativeUi.pillButton(activity, theme, "开始盲测", true, () -> {
            round[0] = 0;
            hits[0] = 0;
            scoreTv.setVisibility(View.GONE);
            nextRoundRef[0].run();
        });
        Button replayBtn = NativeUi.pillButton(activity, theme, "重听方位音", false, () -> {
            if (!awaiting[0] || targetIdx[0] < 0) return;
            audioLab.playSpatialCue(Double.parseDouble(GRID_DIRS[targetIdx[0]][2]), null);
        });
        replayBtn.setEnabled(false);
        startHolder[0] = startBtn;
        replayHolder[0] = replayBtn;

        LinearLayout.LayoutParams lp1 = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 40), 1f);
        LinearLayout.LayoutParams lp2 = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 40), 1f);
        lp2.leftMargin = NativeUi.dp(activity, 8);
        startBtn.setLayoutParams(lp1);
        replayBtn.setLayoutParams(lp2);
        ctrlRow.addView(startBtn);
        ctrlRow.addView(replayBtn);

        card.addView(ctrlRow);
        card.addView(scoreTv);
        return card;
    }

    /** 5 轨冬日音景混音器卡片（3 场景预设 + 5 独立滑块 + 定时渐弱倒计时）。 */
    static LinearLayout buildSoundscapeMixerCard(Activity activity, NativeTheme theme,
                                                 NativeAudioLab audioLab, Handler handler,
                                                 boolean[] noiseRunningFlag) {
        LinearLayout card = NativeUi.card(activity, theme);
        card.addView(NativeUi.heading(activity, theme, "冬日音景 5 轨混音器", 16));
        TextView nSub = NativeUi.muted(activity, theme, "纯原生 AudioTrack 实时合成 5 轨环境声，零体积占用，适合佩戴耳机专注或助眠。", 12);
        nSub.setPadding(0, NativeUi.dp(activity, 4), 0, NativeUi.dp(activity, 8));
        card.addView(nSub);

        final int[] initPct = { 35, 45, 25, 0, 15 };
        final SeekBar[] bars = new SeekBar[5];
        final TextView[] labels = new TextView[5];
        final int[] timerMin = { 0 };
        final int[] remainSec = { 0 };
        final Runnable[] timerTick = new Runnable[1];

        TextView countdownTv = NativeUi.muted(activity, theme, "定时关闭：不限时长", 12);
        countdownTv.setTextColor(theme.accent);
        countdownTv.setPadding(0, NativeUi.dp(activity, 6), 0, NativeUi.dp(activity, 6));

        final Button[] playBtnRef = new Button[1];
        Runnable stopMixer = () -> {
            if (timerTick[0] != null) handler.removeCallbacks(timerTick[0]);
            audioLab.stop();
            noiseRunningFlag[0] = false;
            remainSec[0] = 0;
            if (playBtnRef[0] != null) playBtnRef[0].setText("播放冬日音景");
            countdownTv.setText(timerMin[0] > 0 ? "定时关闭：" + timerMin[0] + " 分钟" : "定时关闭：不限时长");
        };

        Runnable startMixer = () -> {
            ReportFunSection.markLabUsed(activity);
            audioLab.startWhiteNoise();
            noiseRunningFlag[0] = true;
            if (playBtnRef[0] != null) playBtnRef[0].setText("停止音景播放");
            if (timerTick[0] != null) handler.removeCallbacks(timerTick[0]);
            if (timerMin[0] > 0) {
                remainSec[0] = timerMin[0] * 60;
                timerTick[0] = new Runnable() {
                    @Override public void run() {
                        if (!noiseRunningFlag[0] || activity.isFinishing()) return;
                        remainSec[0]--;
                        if (remainSec[0] <= 0) {
                            stopMixer.run();
                            countdownTv.setText("专注倒计时结束，音景已柔和淡出");
                            return;
                        }
                        if (remainSec[0] <= 6) audioLab.setMasterFade(remainSec[0] / 6.0f);
                        countdownTv.setText(String.format(Locale.US, "剩余专注倒计时：%02d:%02d", remainSec[0] / 60, remainSec[0] % 60));
                        handler.postDelayed(this, 1000L);
                    }
                };
                countdownTv.setText(String.format(Locale.US, "剩余专注倒计时：%02d:%02d", remainSec[0] / 60, remainSec[0] % 60));
                handler.postDelayed(timerTick[0], 1000L);
            }
        };

        // 3 套场景一键预设
        LinearLayout presetRow = new LinearLayout(activity);
        presetRow.setOrientation(LinearLayout.HORIZONTAL);
        String[] presetTitles = { "炉火雪夜", "窗外细雨", "深夜列车" };
        float[][] presetVals = {
                { 0.40f, 0.10f, 0.55f, 0.00f, 0.12f },
                { 0.18f, 0.68f, 0.00f, 0.00f, 0.20f },
                { 0.10f, 0.15f, 0.00f, 0.65f, 0.18f }
        };
        for (int i = 0; i < presetTitles.length; i++) {
            final float[] vals = presetVals[i];
            Button pb = NativeUi.pillButton(activity, theme, presetTitles[i], false, () -> {
                audioLab.setAllTrackLevels(vals[0], vals[1], vals[2], vals[3], vals[4]);
                for (int k = 0; k < 5; k++) {
                    int pct = Math.round(vals[k] * 100);
                    bars[k].setProgress(pct);
                    labels[k].setText(TRACK_NAMES[k] + "：" + pct + "%");
                }
                if (!noiseRunningFlag[0]) startMixer.run();
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 34), 1f);
            if (i > 0) lp.leftMargin = NativeUi.dp(activity, 6);
            pb.setLayoutParams(lp);
            presetRow.addView(pb);
        }
        card.addView(presetRow);

        // 5 轨独立滑块
        for (int i = 0; i < 5; i++) {
            final int trackIdx = i;
            TextView tv = NativeUi.muted(activity, theme, TRACK_NAMES[i] + "：" + initPct[i] + "%", 12);
            tv.setPadding(0, NativeUi.dp(activity, 8), 0, 0);
            SeekBar sb = new SeekBar(activity);
            sb.setMax(100);
            sb.setProgress(initPct[i]);
            sb.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
                @Override public void onProgressChanged(SeekBar s, int p, boolean user) {
                    tv.setText(TRACK_NAMES[trackIdx] + "：" + p + "%");
                    if (user) audioLab.setTrackLevel(trackIdx, p / 100f);
                }
                @Override public void onStartTrackingTouch(SeekBar s) {}
                @Override public void onStopTrackingTouch(SeekBar s) {}
            });
            labels[i] = tv;
            bars[i] = sb;
            card.addView(tv);
            card.addView(sb);
        }

        // 定时关闭档位按钮
        int[] mins = { 0, 15, 30, 60 };
        String[] minLabels = { "不限", "15 分", "30 分", "60 分" };
        LinearLayout timerRow = new LinearLayout(activity);
        timerRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        tlp.topMargin = NativeUi.dp(activity, 10);
        timerRow.setLayoutParams(tlp);
        final Button[] tBtns = new Button[4];
        for (int i = 0; i < mins.length; i++) {
            final int idx = i;
            final int m = mins[i];
            Button tb = NativeUi.pillButton(activity, theme, minLabels[i], m == 0, () -> {
                timerMin[0] = m;
                for (int k = 0; k < tBtns.length; k++) {
                    boolean active = k == idx;
                    tBtns[k].setTextColor(active ? theme.accentInk : theme.text);
                    tBtns[k].setBackground(NativeTheme.pillDrawable(activity,
                            active ? theme.accent : theme.surfaceStrong, active ? Color.TRANSPARENT : theme.stroke));
                }
                countdownTv.setText(m > 0 ? "定时关闭：" + m + " 分钟" : "定时关闭：不限时长");
                if (noiseRunningFlag[0]) startMixer.run();
            });
            LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 34), 1f);
            if (i > 0) blp.leftMargin = NativeUi.dp(activity, 6);
            tb.setLayoutParams(blp);
            tBtns[i] = tb;
            timerRow.addView(tb);
        }
        card.addView(timerRow);
        card.addView(countdownTv);

        Button playBtn = NativeUi.pillButton(activity, theme, noiseRunningFlag[0] ? "停止音景播放" : "播放冬日音景", true, () -> {
            if (noiseRunningFlag[0]) stopMixer.run();
            else startMixer.run();
        });
        playBtnRef[0] = playBtn;
        card.addView(playBtn);
        return card;
    }
}
