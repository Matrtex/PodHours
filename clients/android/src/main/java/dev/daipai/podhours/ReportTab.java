package dev.daipai.podhours;

import android.content.Context;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.util.Locale;
import java.util.concurrent.Executors;

/**
 * 原生「报告」标签页：6 项核心指标、WHO 负荷条、硬件加速 Canvas 14 天趋势与 24h 雷达图、
 * 常用耳机排行、本机端侧 AI 护耳解读、10 枚成就徽章、同步手表、导出 CSV 与生成 PNG 海报。
 */
final class ReportTab {
    interface Host {
        void openWorkbenchTab();
        void syncToWearOs(ListeningModels.Report report);
        void exportCsv(ListeningModels.Report report);
        void exportPosterPng(ListeningModels.Report report);
        void clearReport();
    }

    private final Context ctx;
    private final NativeTheme theme;
    private final LocalAiBridge aiBridge;
    private final Host host;

    ReportTab(Context ctx, NativeTheme theme, LocalAiBridge aiBridge, Host host) {
        this.ctx = ctx;
        this.theme = theme;
        this.aiBridge = aiBridge;
        this.host = host;
    }

    View build(ListeningModels.Report report) {
        ScrollView scroll = new ScrollView(ctx);
        LinearLayout root = new LinearLayout(ctx);
        root.setOrientation(LinearLayout.VERTICAL);
        int pad = NativeUi.dp(ctx, 16);
        root.setPadding(pad, NativeUi.dp(ctx, 12), pad, NativeUi.dp(ctx, 28));

        if (report == null) {
            LinearLayout empty = NativeUi.card(ctx, theme);
            empty.addView(NativeUi.heading(ctx, theme, "还没有聆听报告", 18));
            TextView tip = NativeUi.muted(ctx, theme, "请先在工作台选择健康导出包（ZIP / XML / JSON / CSV），或加载 180 天示例数据。", 13);
            tip.setPadding(0, NativeUi.dp(ctx, 6), 0, NativeUi.dp(ctx, 14));
            empty.addView(tip);
            empty.addView(NativeUi.pillButton(ctx, theme, "前往工作台导入", true, host::openWorkbenchTab));
            root.addView(empty);
            scroll.addView(root);
            return scroll;
        }

        // 1. 头部概要与核心指标
        LinearLayout headCard = NativeUi.card(ctx, theme);
        headCard.addView(NativeUi.heading(ctx, theme, report.personaTitle, 22));
        TextView rangeTv = NativeUi.muted(ctx, theme, report.sourceLabel + " · " + report.startDay + " ~ " + report.endDay, 12);
        rangeTv.setPadding(0, NativeUi.dp(ctx, 4), 0, NativeUi.dp(ctx, 8));
        headCard.addView(rangeTv);

        double totalMin = report.totalSeconds / 60.0;
        double dailyMin = report.activeDays > 0 ? totalMin / report.activeDays : 0;
        boolean hasDb = report.avgDb > 0.0;
        headCard.addView(NativeUi.metricGrid(ctx, theme, new String[][] {
                { ListeningModels.formatMinutes(totalMin), "累计聆听时长" },
                { ListeningModels.formatMinutes(dailyMin), "活跃日均时长" },
                { hasDb ? String.format(Locale.US, "%.1f dB", report.avgDb) : "—",
                        hasDb ? ("平均声级 · 峰值 " + report.peakDb + " dB") : "无实测分贝（仅统计时长）" },
                { report.activeDays + " 天", "连续 " + report.currentStreak + " 天 · 最长 " + report.bestStreak + " 天" },
                { String.valueOf(report.sessionCount), "聆听会话片段" },
                { hasDb ? (report.highDbPct + "%") : "—", "高音量占比（≥80 dB）" }
        }));

        LinearLayout actionRow = new LinearLayout(ctx);
        actionRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams alp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        alp.topMargin = NativeUi.dp(ctx, 12);
        actionRow.setLayoutParams(alp);
        Button posterBtn = NativeUi.pillButton(ctx, theme, "分享海报", true, () -> host.exportPosterPng(report));
        Button csvBtn = NativeUi.pillButton(ctx, theme, "导出 CSV", false, () -> host.exportCsv(report));
        Button watchBtn = NativeUi.pillButton(ctx, theme, "同步手表", false, () -> host.syncToWearOs(report));
        addRowBtn(actionRow, posterBtn, false);
        addRowBtn(actionRow, csvBtn, true);
        addRowBtn(actionRow, watchBtn, true);
        headCard.addView(actionRow);
        root.addView(headCard);

        // 2. 近 7 天 WHO 声级负荷
        LinearLayout whoCard = NativeUi.card(ctx, theme);
        whoCard.addView(NativeUi.heading(ctx, theme, "近 7 天 WHO 声级负荷", 16));
        int whoColor = !hasDb ? theme.muted : (report.whoPct < 60 ? theme.accent : (report.whoPct < 100 ? theme.warn : theme.danger));
        TextView whoVal = NativeUi.heading(ctx, theme, hasDb ? (report.whoPct + "%") : "暂无实测声级", 28);
        whoVal.setTextColor(whoColor);
        whoVal.setPadding(0, NativeUi.dp(ctx, 6), 0, NativeUi.dp(ctx, 6));
        whoCard.addView(whoVal);

        LinearLayout track = new LinearLayout(ctx);
        GradientDrawable trackBg = new GradientDrawable();
        trackBg.setColor(theme.surfaceStrong);
        trackBg.setCornerRadius(NativeUi.dp(ctx, 5));
        track.setBackground(trackBg);
        track.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, NativeUi.dp(ctx, 8)));
        View fill = new View(ctx);
        GradientDrawable fillBg = new GradientDrawable();
        fillBg.setColor(whoColor);
        fillBg.setCornerRadius(NativeUi.dp(ctx, 5));
        fill.setBackground(fillBg);
        float weight = Math.max(0.03f, Math.min(1f, report.whoPct / 100f));
        fill.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, weight));
        View rest = new View(ctx);
        rest.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, Math.max(0f, 1f - weight)));
        track.addView(fill);
        track.addView(rest);
        whoCard.addView(track);
        TextView whoTip = NativeUi.muted(ctx, theme, "依据 WHO 80 dB 每周 40 小时标准（每升 3 dB 允许时长减半）实时折算", 12);
        whoTip.setPadding(0, NativeUi.dp(ctx, 8), 0, 0);
        whoCard.addView(whoTip);
        root.addView(whoCard);

        // 3. 本机 AI 端侧解读 + 自定义云端 AI 智能分析与多轮对话式分析
        CloudAiClient cloudClient = new CloudAiClient(ctx);
        CloudAiClient.Config cloudCfg = cloudClient.loadConfig();
        LocalAiBridge.Insight ai = aiBridge.analyze(report);
        LinearLayout aiCard = NativeUi.card(ctx, theme);
        aiCard.addView(NativeUi.heading(ctx, theme, "AI 智能与对话式分析", 16));
        TextView badge = NativeUi.muted(
                ctx,
                theme,
                cloudCfg.isReady()
                        ? ai.accelerator + " · 云端已就绪 (" + cloudCfg.model + ")"
                        : ai.accelerator,
                12
        );
        badge.setTextColor(theme.accent);
        badge.setPadding(0, NativeUi.dp(ctx, 3), 0, NativeUi.dp(ctx, 6));
        aiCard.addView(badge);
        aiCard.addView(NativeUi.metricGrid(ctx, theme, new String[][] {
                { ai.healthScore + " 分", "护耳健康指数" },
                { ai.rhythmScore + " 分", "节律稳定度" }
        }));
        TextView aiText = NativeUi.muted(ctx, theme, ai.summary, 13);
        aiText.setTextColor(theme.text);
        aiText.setPadding(0, NativeUi.dp(ctx, 10), 0, 0);
        aiCard.addView(aiText);

        LinearLayout aiBtnRow = new LinearLayout(ctx);
        aiBtnRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams aip = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        aip.topMargin = NativeUi.dp(ctx, 12);
        aiBtnRow.setLayoutParams(aip);

        Button cfgCloudBtn = NativeUi.pillButton(ctx, theme, "配置云端 AI", false, () ->
                ReportAiDialogs.showConfigDialog(ctx, theme, cloudClient, () -> {
                    CloudAiClient.Config updated = cloudClient.loadConfig();
                    badge.setText(updated.isReady()
                            ? ai.accelerator + " · 云端已就绪 (" + updated.model + ")"
                            : ai.accelerator);
                })
        );
        Button runCloudBtn = NativeUi.pillButton(ctx, theme, "云端深度解读", true, () -> {
            CloudAiClient.Config liveCfg = cloudClient.loadConfig();
            if (!liveCfg.isReady()) {
                ReportAiDialogs.showConfigDialog(ctx, theme, cloudClient, null);
                return;
            }
            aiText.setText("正在连接自定义云端 AI（" + liveCfg.model + "）生成深度分析…");
            Executors.newSingleThreadExecutor().execute(() -> {
                Handler main = new Handler(Looper.getMainLooper());
                try {
                    CloudAiClient.Reply reply = cloudClient.generateInsight(liveCfg, report);
                    main.post(() -> {
                        badge.setText("云端 AI · " + liveCfg.protocol.label + " · " + reply.model + " · " + reply.elapsedMs + " ms");
                        aiText.setText(reply.text);
                    });
                } catch (Exception e) {
                    main.post(() -> aiText.setText("云端分析失败：" + e.getMessage() + "\n\n" + ai.summary));
                }
            });
        });
        Button chatBtn = NativeUi.pillButton(ctx, theme, "对话式分析", false, () ->
                ReportAiDialogs.showChatDialog(ctx, theme, cloudClient, aiBridge, report)
        );
        addRowBtn(aiBtnRow, cfgCloudBtn, false);
        addRowBtn(aiBtnRow, runCloudBtn, true);
        addRowBtn(aiBtnRow, chatBtn, true);
        aiCard.addView(aiBtnRow);
        root.addView(aiCard);

        // 4. 硬件加速原生 14 天趋势图 & 24 小时极坐标雷达图
        LinearLayout trendCard = NativeUi.card(ctx, theme);
        trendCard.addView(NativeUi.heading(ctx, theme, "近 14 天聆听趋势", 16));
        trendCard.addView(new NativeChartsView.TrendView(ctx, theme, report.trend14));
        root.addView(trendCard);

        LinearLayout radarCard = NativeUi.card(ctx, theme);
        radarCard.addView(NativeUi.heading(ctx, theme, "24 小时聆听时段雷达", 16));
        radarCard.addView(new NativeChartsView.HourRadarView(ctx, theme, report.hourMinutes));
        root.addView(radarCard);

        // 5. 常用耳机排行
        LinearLayout devCard = NativeUi.card(ctx, theme);
        devCard.addView(NativeUi.heading(ctx, theme, "常用耳机分布", 16));
        int shown = Math.min(6, report.devices.size());
        for (int i = 0; i < shown; i++) {
            ListeningModels.DeviceStat d = report.devices.get(i);
            LinearLayout row = new LinearLayout(ctx);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setPadding(0, NativeUi.dp(ctx, 10), 0, NativeUi.dp(ctx, 4));
            TextView nameTv = NativeUi.heading(ctx, theme, d.name, 14);
            nameTv.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            TextView valTv = NativeUi.muted(ctx, theme, ListeningModels.formatMinutes(d.minutes) + " (" + d.percent + "%)", 13);
            valTv.setTextColor(theme.accent);
            row.addView(nameTv);
            row.addView(valTv);
            devCard.addView(row);
        }
        root.addView(devCard);

        // 6. 聆听时光机、12 枚全彩成就勋章墙与双耳机对决台 PK（与 Web 端趣味玩法对齐）
        root.addView(ReportFunSection.buildTimeMachineCard(ctx, theme, report));
        root.addView(ReportFunSection.buildAchievementsCard(ctx, theme, report));
        root.addView(ReportFunSection.buildDevicePkCard(ctx, theme, report));

        root.addView(NativeUi.pillButton(ctx, theme, "清除当前导入报告", false, host::clearReport));
        scroll.addView(root);
        return scroll;
    }

    private void addRowBtn(LinearLayout row, Button btn, boolean marginLeft) {
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, NativeUi.dp(ctx, 42), 1f);
        if (marginLeft) lp.leftMargin = NativeUi.dp(ctx, 8);
        btn.setLayoutParams(lp);
        row.addView(btn);
    }
}
