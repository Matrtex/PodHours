package dev.daipai.podhours;

import android.content.Context;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;

/**
 * Android 原生「报告趣味玩法」模块（与 Web 端 report-fun.js / report-achievements.js 1:1 同步）：
 * 1) 完整 6 项聆听时光机 + 趣味金句
 * 2) 12 枚全彩成就勋章墙（全部/已解锁/待解锁筛选 + 进度条 + 点击详情）
 * 3) 双耳机对决台 PK（选双机 + ⇄ 对调 + 6 维横向胜负进度条 + 主力/护耳优等生裁决）
 */
final class ReportFunSection {
    private static final String PREFS_LAB = "podhours_lab_prefs";
    private static final String KEY_LAB_USED = "lab_used";

    private ReportFunSection() {}

    static void markLabUsed(Context ctx) {
        ctx.getApplicationContext().getSharedPreferences(PREFS_LAB, Context.MODE_PRIVATE)
                .edit().putBoolean(KEY_LAB_USED, true).apply();
    }

    static boolean isLabUsed(Context ctx) {
        return ctx.getApplicationContext().getSharedPreferences(PREFS_LAB, Context.MODE_PRIVATE)
                .getBoolean(KEY_LAB_USED, false);
    }

    /** 1. 完整 6 项聆听时光机卡片 + 趣味金句。 */
    static LinearLayout buildTimeMachineCard(Context ctx, NativeTheme theme, ListeningModels.Report report) {
        LinearLayout card = NativeUi.card(ctx, theme);
        card.addView(NativeUi.heading(ctx, theme, "聆听时光机", 16));
        TextView sub = NativeUi.muted(ctx, theme, "将累计聆听分钟数换算成直观的生活刻度", 12);
        sub.setPadding(0, NativeUi.dp(ctx, 2), 0, NativeUi.dp(ctx, 6));
        card.addView(sub);

        double totalMinutes = report.totalSeconds / 60.0;
        double hours = report.totalSeconds / 3600.0;
        long albums = Math.max(1L, Math.round(totalMinutes / 45.0));
        double flights = hours / 14.0;
        double lotr = hours / 11.4;
        long charges = Math.max(1L, Math.round(hours / 5.0));
        String kwh = String.format(Locale.US, "%.2f", charges * 0.45 / 1000.0);
        long concerts = Math.max(1L, Math.round(totalMinutes / 90.0));
        String daysStr = String.format(Locale.US, "%.1f d", hours / 24.0);

        card.addView(NativeUi.metricGrid(ctx, theme, new String[][] {
                { "💿 " + albums + " 张", "完整黑胶专辑（每张 45 分钟）" },
                { "✈️ " + String.format(Locale.US, "%.1f 趟", flights), "北京飞纽约跨洋航程（14h/趟）" },
                { "🎬 " + String.format(Locale.US, "%.1f 遍", lotr), "《指环王》三部曲加长版" },
                { "🔋 " + charges + " 轮", "AirPods 满电续航（约 " + kwh + " 度电）" },
                { "🎹 " + concerts + " 场", "标准 90 分钟现场音乐会" },
                { "🌍 " + daysStr, "昼夜不眠全天候连播天数" },
        }));

        List<Badge> badges = computeBadges(ctx, report);
        int unlocked = 0;
        for (Badge b : badges) if (b.unlocked) unlocked++;
        String quote = hours >= 100
                ? String.format(Locale.CHINA, "✦ 累计听了 %d 张专辑，相当于绕飞跨洋航线 %.1f 趟", albums, flights)
                : String.format(Locale.CHINA, "✦ 已循环约 %d 张黑胶专辑 · 解锁 %d 枚聆听勋章", albums, unlocked);
        TextView quoteTv = NativeUi.muted(ctx, theme, quote, 13);
        quoteTv.setTextColor(theme.accent);
        quoteTv.setPadding(0, NativeUi.dp(ctx, 10), 0, 0);
        card.addView(quoteTv);
        return card;
    }

    /** 2. 12 枚完整成就勋章墙（支持全部/已解锁/待解锁筛选 + 进度条 + 点击详情）。 */
    static LinearLayout buildAchievementsCard(Context ctx, NativeTheme theme, ListeningModels.Report report) {
        final List<Badge> all = computeBadges(ctx, report);
        int unlocked = 0;
        for (Badge b : all) if (b.unlocked) unlocked++;

        LinearLayout card = NativeUi.card(ctx, theme);
        card.addView(NativeUi.heading(ctx, theme, "聆听成就勋章（" + unlocked + " / " + all.size() + "）", 16));

        LinearLayout filterRow = new LinearLayout(ctx);
        filterRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams flp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        flp.topMargin = NativeUi.dp(ctx, 10);
        filterRow.setLayoutParams(flp);

        LinearLayout gridHost = new LinearLayout(ctx);
        gridHost.setOrientation(LinearLayout.VERTICAL);

        TextView detailTv = NativeUi.muted(ctx, theme, "", 13);
        detailTv.setTextColor(theme.accent);
        detailTv.setPadding(NativeUi.dp(ctx, 12), NativeUi.dp(ctx, 10), NativeUi.dp(ctx, 12), NativeUi.dp(ctx, 10));
        detailTv.setBackground(NativeTheme.pillDrawable(ctx, theme.surfaceStrong, theme.stroke));
        detailTv.setVisibility(View.GONE);
        LinearLayout.LayoutParams dlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        dlp.topMargin = NativeUi.dp(ctx, 10);
        detailTv.setLayoutParams(dlp);

        final String[] mode = { "all" };
        final String[] selectedId = { null };
        final Button[] filterBtns = new Button[3];
        final String[][] tabs = { { "all", "全部徽章" }, { "unlocked", "已解锁" }, { "locked", "待解锁" } };

        final Runnable[] renderGrid = new Runnable[1];
        renderGrid[0] = () -> {
            gridHost.removeAllViews();
            List<Badge> visible = new ArrayList<>();
            for (Badge b : all) {
                if ("unlocked".equals(mode[0]) && !b.unlocked) continue;
                if ("locked".equals(mode[0]) && b.unlocked) continue;
                visible.add(b);
            }
            if (visible.isEmpty()) {
                TextView empty = NativeUi.muted(ctx, theme, "当前筛选下没有徽章。", 13);
                empty.setPadding(0, NativeUi.dp(ctx, 12), 0, NativeUi.dp(ctx, 4));
                gridHost.addView(empty);
                detailTv.setVisibility(View.GONE);
                return;
            }
            for (int i = 0; i < visible.size(); i += 2) {
                LinearLayout row = new LinearLayout(ctx);
                row.setOrientation(LinearLayout.HORIZONTAL);
                LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
                rlp.topMargin = NativeUi.dp(ctx, 8);
                row.setLayoutParams(rlp);
                for (int j = i; j < Math.min(i + 2, visible.size()); j++) {
                    Badge b = visible.get(j);
                    boolean sel = b.id.equals(selectedId[0]);
                    LinearLayout tile = new LinearLayout(ctx);
                    tile.setOrientation(LinearLayout.VERTICAL);
                    GradientDrawable bg = new GradientDrawable();
                    bg.setCornerRadius(NativeUi.dp(ctx, 14));
                    bg.setColor(b.unlocked ? theme.surfaceStrong : theme.surface);
                    bg.setStroke(NativeUi.dp(ctx, sel ? 2 : 1), sel ? theme.accent : (b.unlocked ? theme.accent : theme.stroke));
                    tile.setBackground(bg);
                    int p = NativeUi.dp(ctx, 11);
                    tile.setPadding(p, p, p, p);
                    LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
                    if (j > i) tlp.leftMargin = NativeUi.dp(ctx, 8);
                    tile.setLayoutParams(tlp);

                    TextView title = NativeUi.heading(ctx, theme, b.icon + " " + b.name, 13);
                    title.setTextColor(b.unlocked ? theme.text : theme.muted);
                    TextView det = NativeUi.muted(ctx, theme, b.detail, 11);
                    det.setPadding(0, NativeUi.dp(ctx, 2), 0, NativeUi.dp(ctx, 6));
                    tile.addView(title);
                    tile.addView(det);
                    tile.addView(progressBar(ctx, theme, b.progress, b.unlocked ? theme.accent : theme.muted));
                    tile.setOnClickListener(v -> {
                        if (b.id.equals(selectedId[0])) {
                            selectedId[0] = null;
                            detailTv.setVisibility(View.GONE);
                        } else {
                            selectedId[0] = b.id;
                            detailTv.setText(b.icon + " " + b.name + " · " + b.desc + "（" + b.detail + "）");
                            detailTv.setVisibility(View.VISIBLE);
                        }
                        renderGrid[0].run();
                    });
                    row.addView(tile);
                }
                if (i + 1 == visible.size()) {
                    View spacer = new View(ctx);
                    spacer.setLayoutParams(new LinearLayout.LayoutParams(0, 1, 1f));
                    row.addView(spacer);
                }
                gridHost.addView(row);
            }
        };

        for (int i = 0; i < tabs.length; i++) {
            final int idx = i;
            final String key = tabs[i][0];
            Button btn = NativeUi.pillButton(ctx, theme, tabs[i][1], key.equals(mode[0]), () -> {
                mode[0] = key;
                for (int k = 0; k < filterBtns.length; k++) {
                    boolean active = k == idx;
                    filterBtns[k].setTextColor(active ? theme.accentInk : theme.text);
                    filterBtns[k].setBackground(NativeTheme.pillDrawable(ctx,
                            active ? theme.accent : theme.surfaceStrong,
                            active ? Color.TRANSPARENT : theme.stroke));
                }
                renderGrid[0].run();
            });
            LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(0, NativeUi.dp(ctx, 36), 1f);
            if (i > 0) blp.leftMargin = NativeUi.dp(ctx, 6);
            btn.setLayoutParams(blp);
            filterBtns[i] = btn;
            filterRow.addView(btn);
        }

        card.addView(filterRow);
        card.addView(gridHost);
        card.addView(detailTv);
        renderGrid[0].run();
        return card;
    }

    /** 3. 双耳机对决台 PK 卡片（>=2 副耳机时显示：选双机 + ⇄ 对调 + 6 维胜负条 + 裁决语）。 */
    static LinearLayout buildDevicePkCard(Context ctx, NativeTheme theme, ListeningModels.Report report) {
        LinearLayout card = NativeUi.card(ctx, theme);
        card.addView(NativeUi.heading(ctx, theme, "双耳机对决台 PK", 16));
        if (report.devices.size() < 2) {
            TextView tip = NativeUi.muted(ctx, theme, "当前报告仅有单副耳机记录，加载「180 天示例数据」或使用两副以上耳机即可开启双机对决！", 13);
            tip.setPadding(0, NativeUi.dp(ctx, 6), 0, 0);
            card.addView(tip);
            return card;
        }

        final int count = report.devices.size();
        final int[] idxA = { 0 };
        final int[] idxB = { 1 };

        LinearLayout selRow = new LinearLayout(ctx);
        selRow.setOrientation(LinearLayout.HORIZONTAL);
        selRow.setGravity(Gravity.CENTER_VERTICAL);
        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        slp.topMargin = NativeUi.dp(ctx, 10);
        selRow.setLayoutParams(slp);

        Button btnA = NativeUi.pillButton(ctx, theme, report.devices.get(0).name, false, () -> {});
        Button swapBtn = NativeUi.pillButton(ctx, theme, "⇄", true, () -> {});
        Button btnB = NativeUi.pillButton(ctx, theme, report.devices.get(1).name, false, () -> {});

        LinearLayout.LayoutParams lpA = new LinearLayout.LayoutParams(0, NativeUi.dp(ctx, 38), 1f);
        LinearLayout.LayoutParams lpSwap = new LinearLayout.LayoutParams(NativeUi.dp(ctx, 44), NativeUi.dp(ctx, 38));
        lpSwap.leftMargin = NativeUi.dp(ctx, 6);
        lpSwap.rightMargin = NativeUi.dp(ctx, 6);
        LinearLayout.LayoutParams lpB = new LinearLayout.LayoutParams(0, NativeUi.dp(ctx, 38), 1f);
        btnA.setLayoutParams(lpA);
        swapBtn.setLayoutParams(lpSwap);
        btnB.setLayoutParams(lpB);
        btnA.setSingleLine(true);
        btnB.setSingleLine(true);
        selRow.addView(btnA);
        selRow.addView(swapBtn);
        selRow.addView(btnB);
        card.addView(selRow);

        LinearLayout rowsHost = new LinearLayout(ctx);
        rowsHost.setOrientation(LinearLayout.VERTICAL);
        card.addView(rowsHost);

        TextView verdictTv = NativeUi.muted(ctx, theme, "", 13);
        verdictTv.setTextColor(theme.accent);
        verdictTv.setPadding(0, NativeUi.dp(ctx, 10), 0, 0);
        card.addView(verdictTv);

        Runnable renderPk = () -> {
            String nameA = report.devices.get(idxA[0]).name;
            String nameB = report.devices.get(idxB[0]).name;
            btnA.setText(nameA);
            btnB.setText(nameB);
            DeviceMetrics a = computeDeviceMetrics(report.rawSessions, nameA);
            DeviceMetrics b = computeDeviceMetrics(report.rawSessions, nameB);

            rowsHost.removeAllViews();
            addPkRow(ctx, theme, rowsHost, "累计时长", a.minutes, b.minutes,
                    ListeningModels.formatMinutes(a.minutes), ListeningModels.formatMinutes(b.minutes), true);
            addPkRow(ctx, theme, rowsHost, "平均音量", a.avgDb, b.avgDb,
                    String.format(Locale.US, "%.1f dB", a.avgDb), String.format(Locale.US, "%.1f dB", b.avgDb), false);
            addPkRow(ctx, theme, rowsHost, "高音量占比 (≥80 dB)", a.highPct, b.highPct,
                    a.highPct + "%", b.highPct + "%", false);
            addPkRow(ctx, theme, rowsHost, "活跃天数", a.activeDays, b.activeDays,
                    a.activeDays + " 天", b.activeDays + " 天", true);
            addPkRow(ctx, theme, rowsHost, "单次最长", a.longestMin, b.longestMin,
                    ListeningModels.formatMinutes(a.longestMin), ListeningModels.formatMinutes(b.longestMin), true);
            addPkRow(ctx, theme, rowsHost, "深夜偏好", a.nightPct, b.nightPct,
                    a.nightPct + "%", b.nightPct + "%", true);

            String mainWinner = a.minutes >= b.minutes ? nameA : nameB;
            String safeWinner = a.avgDb <= b.avgDb ? nameA : nameB;
            verdictTv.setText(safeWinner.equals(mainWinner)
                    ? "✦ 综合主力优胜：" + mainWinner
                    : "✦ 主力担当：" + mainWinner + " · 护耳优等生：" + safeWinner);
        };

        btnA.setOnClickListener(v -> {
            int next = (idxA[0] + 1) % count;
            if (next == idxB[0]) next = (next + 1) % count;
            idxA[0] = next;
            renderPk.run();
        });
        btnB.setOnClickListener(v -> {
            int next = (idxB[0] + 1) % count;
            if (next == idxA[0]) next = (next + 1) % count;
            idxB[0] = next;
            renderPk.run();
        });
        swapBtn.setOnClickListener(v -> {
            int tmp = idxA[0];
            idxA[0] = idxB[0];
            idxB[0] = tmp;
            renderPk.run();
        });
        renderPk.run();
        return card;
    }

    private static void addPkRow(Context ctx, NativeTheme theme, LinearLayout host, String title,
                                 double aVal, double bVal, String aText, String bText, boolean preferHigher) {
        LinearLayout box = new LinearLayout(ctx);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(0, NativeUi.dp(ctx, 10), 0, NativeUi.dp(ctx, 2));

        boolean aWin = preferHigher ? aVal > bVal : aVal < bVal;
        boolean bWin = preferHigher ? bVal > aVal : bVal < aVal;

        LinearLayout head = new LinearLayout(ctx);
        head.setOrientation(LinearLayout.HORIZONTAL);
        TextView left = NativeUi.muted(ctx, theme, aText, 12);
        left.setTextColor(aWin ? theme.accent : theme.text);
        TextView mid = NativeUi.muted(ctx, theme, title, 12);
        mid.setGravity(Gravity.CENTER);
        mid.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        TextView right = NativeUi.muted(ctx, theme, bText, 12);
        right.setTextColor(bWin ? theme.warn : theme.text);
        head.addView(left);
        head.addView(mid);
        head.addView(right);
        box.addView(head);

        double maxVal = Math.max(Math.max(aVal, bVal), 0.001);
        LinearLayout bars = new LinearLayout(ctx);
        bars.setOrientation(LinearLayout.HORIZONTAL);
        bars.setPadding(0, NativeUi.dp(ctx, 4), 0, 0);
        View barA = progressBar(ctx, theme, (float) (aVal / maxVal), theme.accent);
        View barB = progressBar(ctx, theme, (float) (bVal / maxVal), theme.warn);
        LinearLayout.LayoutParams blpA = new LinearLayout.LayoutParams(0, NativeUi.dp(ctx, 6), 1f);
        LinearLayout.LayoutParams blpB = new LinearLayout.LayoutParams(0, NativeUi.dp(ctx, 6), 1f);
        blpB.leftMargin = NativeUi.dp(ctx, 6);
        barA.setLayoutParams(blpA);
        barB.setLayoutParams(blpB);
        bars.addView(barA);
        bars.addView(barB);
        box.addView(bars);
        host.addView(box);
    }

    private static View progressBar(Context ctx, NativeTheme theme, float fraction, int color) {
        LinearLayout track = new LinearLayout(ctx);
        GradientDrawable tBg = new GradientDrawable();
        tBg.setColor(theme.surface);
        tBg.setCornerRadius(NativeUi.dp(ctx, 3));
        track.setBackground(tBg);
        track.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, NativeUi.dp(ctx, 6)));

        float w = Math.max(0.04f, Math.min(1f, fraction));
        View fill = new View(ctx);
        GradientDrawable fBg = new GradientDrawable();
        fBg.setColor(color);
        fBg.setCornerRadius(NativeUi.dp(ctx, 3));
        fill.setBackground(fBg);
        fill.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, w));

        View rest = new View(ctx);
        rest.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, Math.max(0f, 1f - w)));
        track.addView(fill);
        track.addView(rest);
        return track;
    }

    private static final class Badge {
        final String id, icon, name, desc, detail;
        final float progress;
        final boolean unlocked;
        Badge(String id, String icon, String name, String desc, float progress, String detail, boolean unlocked) {
            this.id = id; this.icon = icon; this.name = name; this.desc = desc;
            this.progress = progress; this.detail = detail; this.unlocked = unlocked;
        }
    }

    private static List<Badge> computeBadges(Context ctx, ListeningModels.Report report) {
        double totalHours = report.totalSeconds / 3600.0;
        double nightHours = (report.hourMinutes[22] + report.hourMinutes[23] + report.hourMinutes[0]
                + report.hourMinutes[1] + report.hourMinutes[2] + report.hourMinutes[3]
                + report.hourMinutes[4] + report.hourMinutes[5]) / 60.0;
        double morningHours = (report.hourMinutes[6] + report.hourMinutes[7]
                + report.hourMinutes[8] + report.hourMinutes[9]) / 60.0;

        double longestMin = 0, weekendMin = 0, totalMin = 0, loudMin = 0;
        Calendar c = Calendar.getInstance();
        for (ListeningModels.Session s : report.rawSessions) {
            double min = Math.max(0.0, (s.endMs - s.startMs) / 60000.0);
            totalMin += min;
            if (min > longestMin) longestMin = min;
            if (s.db >= 80.0) loudMin += min;
            c.setTimeInMillis(s.startMs);
            int dow = c.get(Calendar.DAY_OF_WEEK);
            if (dow == Calendar.SATURDAY || dow == Calendar.SUNDAY) weekendMin += min;
        }
        double weekdayMin = Math.max(1.0, totalMin - weekendMin);
        boolean weekendBoost = (weekendMin / 2.0) > (weekdayMin / 5.0) * 1.15 && report.activeDays >= 7;
        double longestHours = longestMin / 60.0;
        double loudHours = loudMin / 60.0;
        int devCount = report.devices.size();
        boolean quietGuard = report.avgDb > 0 && report.avgDb < 72.0 && report.highDbPct < 5 && totalHours >= 5.0;
        boolean hasLab = isLabUsed(ctx);
        boolean hasWinter = NativeTheme.autoHolidayEnabled(ctx) || "christmas".equals(NativeTheme.savedTheme(ctx));

        List<Badge> out = new ArrayList<>(12);
        out.add(new Badge("night-owl", "🌙", "深夜电台主", "在 22:00 至凌晨 05:00 累计聆听达到 10 小时",
                (float) Math.min(1.0, nightHours / 10.0), String.format(Locale.US, "%.1f / 10 h", nightHours), nightHours >= 10));
        out.add(new Badge("ear-guardian", "🛡️", "护耳卫士", "平均音量低于 72 dB 且 ≥80 dB 高音量占比不到 5%",
                quietGuard ? 1f : (float) Math.min(0.92, totalHours / 5.0 * 0.5 + (report.avgDb < 75 ? 0.42 : 0.1)),
                String.format(Locale.US, "%.1f dB", report.avgDb), quietGuard));
        out.add(new Badge("multi-rig", "🎧", "多修玩家", "报告中至少累计使用 3 款不同的耳机或音频设备",
                (float) Math.min(1.0, devCount / 3.0), devCount + " / 3", devCount >= 3));
        out.add(new Badge("streak-14", "📆", "全勤听友", "最长连续打卡聆听达到 14 天及以上",
                (float) Math.min(1.0, report.bestStreak / 14.0), report.bestStreak + " / 14", report.bestStreak >= 14));
        out.add(new Badge("club-100", "🏔️", "百小时俱乐部", "累计有效聆听时长突破 100 小时",
                (float) Math.min(1.0, totalHours / 100.0), Math.round(totalHours) + " / 100 h", totalHours >= 100));
        out.add(new Badge("hall-1000", "👑", "千小时殿堂", "累计有效聆听时长突破 1,000 小时",
                (float) Math.min(1.0, totalHours / 1000.0), Math.round(totalHours) + " / 1,000 h", totalHours >= 1000));
        out.add(new Badge("marathon", "⚡", "马拉松听众", "单次连续佩戴聆听最长达到 3 小时",
                (float) Math.min(1.0, longestHours / 3.0), String.format(Locale.US, "%.1f / 3 h", longestHours), longestHours >= 3));
        out.add(new Badge("weekend-hifi", "☕", "周末发烧友", "周末日均聆听时长比工作日高出 15% 以上",
                weekendBoost ? 1f : 0.45f, weekendBoost ? "已达成" : "差一点", weekendBoost));
        out.add(new Badge("early-bird", "🎵", "清晨醒耳派", "在早间 06:00 至 09:00 累计聆听达到 5 小时",
                (float) Math.min(1.0, morningHours / 5.0), String.format(Locale.US, "%.1f / 5 h", morningHours), morningHours >= 5));
        out.add(new Badge("bass-thunder", "🔥", "澎湃声浪", "累计 ≥80 dB 高音量播放达到 5 小时（记得适时降音量哦）",
                (float) Math.min(1.0, loudHours / 5.0), String.format(Locale.US, "%.1f / 5 h", loudHours), loudHours >= 5));
        out.add(new Badge("care-master", "✨", "设备管家", "在耳机工具体验一次听音实验或除尘扫频",
                hasLab ? 1f : 0f, hasLab ? "已完成" : "待体验", hasLab));
        out.add(new Badge("winter-warm", "❄️", "冬夜暖耳", "开启节日或冬日氛围主题细读聆听报告",
                hasWinter ? 1f : 0f, hasWinter ? "氛围满格" : "去外观开启", hasWinter));
        return out;
    }

    private static final class DeviceMetrics {
        double minutes, avgDb, longestMin;
        int highPct, activeDays, nightPct;
    }

    private static DeviceMetrics computeDeviceMetrics(List<ListeningModels.Session> sessions, String deviceName) {
        DeviceMetrics m = new DeviceMetrics();
        double energy = 0, highMin = 0, nightMin = 0;
        Set<String> days = new HashSet<>();
        SimpleDateFormat fmt = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
        Calendar cal = Calendar.getInstance();
        for (ListeningModels.Session s : sessions) {
            if (!deviceName.equals(s.device)) continue;
            double min = Math.max(0.0, (s.endMs - s.startMs) / 60000.0);
            if (min <= 0) continue;
            m.minutes += min;
            energy += min * Math.pow(10.0, s.db / 10.0);
            if (s.db >= 80.0) highMin += min;
            if (min > m.longestMin) m.longestMin = min;
            days.add(fmt.format(new Date(s.startMs)));
            cal.setTimeInMillis(s.startMs);
            int h = cal.get(Calendar.HOUR_OF_DAY);
            if (h >= 22 || h <= 5) nightMin += min;
        }
        m.activeDays = days.size();
        m.avgDb = m.minutes > 0 ? Math.round((10.0 * Math.log10(energy / m.minutes)) * 10.0) / 10.0 : 0.0;
        m.highPct = m.minutes > 0 ? (int) Math.round((highMin / m.minutes) * 100.0) : 0;
        m.nightPct = m.minutes > 0 ? (int) Math.round((nightMin / m.minutes) * 100.0) : 0;
        return m;
    }
}
