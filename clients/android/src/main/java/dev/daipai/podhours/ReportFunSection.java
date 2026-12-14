package dev.daipai.podhours;

import android.content.Context;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.TextView;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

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

        List<ReportBadgeCatalog.Badge> badges = ReportBadgeCatalog.compute(ctx, report);
        int unlocked = 0;
        for (ReportBadgeCatalog.Badge b : badges) if (b.unlocked) unlocked++;
        String quote = hours >= 100
                ? String.format(Locale.CHINA, "✦ 累计听了 %d 张专辑，相当于绕飞跨洋航线 %.1f 趟", albums, flights)
                : String.format(Locale.CHINA, "✦ 已循环约 %d 张黑胶专辑 · 解锁 %d 枚聆听勋章", albums, unlocked);
        TextView quoteTv = NativeUi.muted(ctx, theme, quote, 13);
        quoteTv.setTextColor(theme.accent);
        quoteTv.setPadding(0, NativeUi.dp(ctx, 10), 0, 0);
        card.addView(quoteTv);
        return card;
    }

    /** 2. 24 枚 Apple Watch 精工金属成就勋章墙（状态+系列筛选、3 列精工奖章与放大检视台）。 */
    static LinearLayout buildAchievementsCard(Context ctx, NativeTheme theme, ListeningModels.Report report) {
        final List<ReportBadgeCatalog.Badge> all = ReportBadgeCatalog.compute(ctx, report);
        int unlocked = 0;
        for (ReportBadgeCatalog.Badge b : all) if (b.unlocked) unlocked++;

        LinearLayout card = NativeUi.card(ctx, theme);
        card.addView(NativeUi.heading(ctx, theme, "聆听成就勋章（" + unlocked + " / " + all.size() + "）", 16));

        LinearLayout filterRow = new LinearLayout(ctx);
        filterRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams flp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        flp.topMargin = NativeUi.dp(ctx, 10);
        filterRow.setLayoutParams(flp);

        HorizontalScrollView catScroll = new HorizontalScrollView(ctx);
        catScroll.setHorizontalScrollBarEnabled(false);
        LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        clp.topMargin = NativeUi.dp(ctx, 8);
        catScroll.setLayoutParams(clp);
        LinearLayout catRow = new LinearLayout(ctx);
        catRow.setOrientation(LinearLayout.HORIZONTAL);
        catScroll.addView(catRow);

        LinearLayout showcaseBox = new LinearLayout(ctx);
        showcaseBox.setOrientation(LinearLayout.HORIZONTAL);
        showcaseBox.setGravity(Gravity.CENTER_VERTICAL);
        int sp = NativeUi.dp(ctx, 12);
        showcaseBox.setPadding(sp, sp, sp, sp);
        showcaseBox.setVisibility(View.GONE);
        LinearLayout.LayoutParams dlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        dlp.topMargin = NativeUi.dp(ctx, 10);
        showcaseBox.setLayoutParams(dlp);

        LinearLayout gridHost = new LinearLayout(ctx);
        gridHost.setOrientation(LinearLayout.VERTICAL);

        final String[] mode = { "all" };
        final String[] catKey = { "all" };
        final String[] selectedId = { null };
        final Button[] filterBtns = new Button[3];
        final Button[] catBtns = new Button[ReportBadgeCatalog.CATEGORIES.length];
        final String[][] tabs = { { "all", "全部徽章" }, { "unlocked", "已解锁" }, { "locked", "待解锁" } };

        final Runnable[] renderGrid = new Runnable[1];
        renderGrid[0] = () -> {
            gridHost.removeAllViews();
            List<ReportBadgeCatalog.Badge> visible = new ArrayList<>();
            ReportBadgeCatalog.Badge selectedBadge = null;
            for (ReportBadgeCatalog.Badge b : all) {
                if (b.id.equals(selectedId[0])) selectedBadge = b;
                if ("unlocked".equals(mode[0]) && !b.unlocked) continue;
                if ("locked".equals(mode[0]) && b.unlocked) continue;
                if (!"all".equals(catKey[0]) && !catKey[0].equals(b.category)) continue;
                visible.add(b);
            }

            if (selectedBadge != null) {
                showcaseBox.removeAllViews();
                int accent = BadgeMedalView.accentForPalette(selectedBadge.palette);
                GradientDrawable sbg = new GradientDrawable();
                sbg.setCornerRadius(NativeUi.dp(ctx, 18));
                sbg.setColor(theme.surfaceStrong);
                sbg.setStroke(NativeUi.dp(ctx, 1), accent);
                showcaseBox.setBackground(sbg);

                BadgeMedalView bigMedal = new BadgeMedalView(ctx, selectedBadge.shapeKind, selectedBadge.palette,
                        selectedBadge.glyph, selectedBadge.stamp, selectedBadge.progress, selectedBadge.unlocked);
                int bigSide = NativeUi.dp(ctx, 84);
                LinearLayout.LayoutParams mlp = new LinearLayout.LayoutParams(bigSide, bigSide);
                mlp.rightMargin = NativeUi.dp(ctx, 12);
                bigMedal.setLayoutParams(mlp);
                showcaseBox.addView(bigMedal);

                LinearLayout info = new LinearLayout(ctx);
                info.setOrientation(LinearLayout.VERTICAL);
                info.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
                String statusTag = BadgeMedalView.finishTitleForPalette(selectedBadge.palette)
                        + " · " + (selectedBadge.unlocked ? "已解锁" : "待解锁");
                TextView tagTv = NativeUi.muted(ctx, theme, statusTag, 11);
                tagTv.setTextColor(accent);
                TextView nameTv = NativeUi.heading(ctx, theme, selectedBadge.name, 15);
                TextView descTv = NativeUi.muted(ctx, theme, selectedBadge.desc + "（" + selectedBadge.detail + "）", 12);
                descTv.setPadding(0, NativeUi.dp(ctx, 3), 0, NativeUi.dp(ctx, 6));
                info.addView(tagTv);
                info.addView(nameTv);
                info.addView(descTv);
                info.addView(progressBar(ctx, theme, selectedBadge.progress, accent));
                showcaseBox.addView(info);
                showcaseBox.setVisibility(View.VISIBLE);
            } else {
                showcaseBox.setVisibility(View.GONE);
            }

            if (visible.isEmpty()) {
                TextView empty = NativeUi.muted(ctx, theme, "当前筛选下没有徽章。", 13);
                empty.setPadding(0, NativeUi.dp(ctx, 12), 0, NativeUi.dp(ctx, 4));
                gridHost.addView(empty);
                return;
            }
            int cols = 3;
            for (int i = 0; i < visible.size(); i += cols) {
                LinearLayout row = new LinearLayout(ctx);
                row.setOrientation(LinearLayout.HORIZONTAL);
                LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
                rlp.topMargin = NativeUi.dp(ctx, 8);
                row.setLayoutParams(rlp);
                for (int j = i; j < i + cols; j++) {
                    if (j >= visible.size()) {
                        View spacer = new View(ctx);
                        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(0, 1, 1f);
                        slp.leftMargin = NativeUi.dp(ctx, 7);
                        spacer.setLayoutParams(slp);
                        row.addView(spacer);
                        continue;
                    }
                    ReportBadgeCatalog.Badge b = visible.get(j);
                    boolean sel = b.id.equals(selectedId[0]);
                    int accent = BadgeMedalView.accentForPalette(b.palette);
                    LinearLayout tile = new LinearLayout(ctx);
                    tile.setOrientation(LinearLayout.VERTICAL);
                    tile.setGravity(Gravity.CENTER_HORIZONTAL);
                    GradientDrawable bg = new GradientDrawable();
                    bg.setCornerRadius(NativeUi.dp(ctx, 16));
                    bg.setColor(b.unlocked ? theme.surfaceStrong : theme.surface);
                    bg.setStroke(NativeUi.dp(ctx, sel ? 2 : 1), sel ? accent : (b.unlocked ? ((accent & 0x00FFFFFF) | 0x66000000) : theme.stroke));
                    tile.setBackground(bg);
                    int p = NativeUi.dp(ctx, 9);
                    tile.setPadding(p, p, p, p);
                    LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
                    if (j > i) tlp.leftMargin = NativeUi.dp(ctx, 7);
                    tile.setLayoutParams(tlp);

                    BadgeMedalView medal = new BadgeMedalView(ctx, b.shapeKind, b.palette, b.glyph, b.stamp, b.progress, b.unlocked);
                    int mSide = NativeUi.dp(ctx, 56);
                    medal.setLayoutParams(new LinearLayout.LayoutParams(mSide, mSide));
                    TextView title = NativeUi.heading(ctx, theme, b.name, 11);
                    title.setGravity(Gravity.CENTER);
                    title.setSingleLine(true);
                    title.setTextColor(b.unlocked ? theme.text : theme.muted);
                    title.setPadding(0, NativeUi.dp(ctx, 5), 0, NativeUi.dp(ctx, 1));
                    TextView det = NativeUi.muted(ctx, theme, b.detail, 10);
                    det.setGravity(Gravity.CENTER);
                    det.setSingleLine(true);
                    tile.addView(medal);
                    tile.addView(title);
                    tile.addView(det);
                    tile.setOnClickListener(v -> {
                        selectedId[0] = b.id.equals(selectedId[0]) ? null : b.id;
                        renderGrid[0].run();
                    });
                    row.addView(tile);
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

        for (int i = 0; i < ReportBadgeCatalog.CATEGORIES.length; i++) {
            final int idx = i;
            final String key = ReportBadgeCatalog.CATEGORIES[i][0];
            Button cBtn = NativeUi.pillButton(ctx, theme, ReportBadgeCatalog.CATEGORIES[i][1], key.equals(catKey[0]), () -> {
                catKey[0] = key;
                for (int k = 0; k < catBtns.length; k++) {
                    boolean active = k == idx;
                    catBtns[k].setTextColor(active ? theme.accentInk : theme.text);
                    catBtns[k].setBackground(NativeTheme.pillDrawable(ctx,
                            active ? theme.accent : theme.surface,
                            active ? Color.TRANSPARENT : theme.stroke));
                }
                renderGrid[0].run();
            });
            cBtn.setTextSize(11);
            int padH = NativeUi.dp(ctx, 11);
            cBtn.setPadding(padH, 0, padH, 0);
            LinearLayout.LayoutParams cl = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(ctx, 30));
            if (i > 0) cl.leftMargin = NativeUi.dp(ctx, 6);
            cBtn.setLayoutParams(cl);
            catBtns[i] = cBtn;
            catRow.addView(cBtn);
        }

        card.addView(filterRow);
        card.addView(catScroll);
        card.addView(showcaseBox);
        card.addView(gridHost);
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

    private static final class DeviceMetrics {
        double minutes, avgDb, longestMin;
        int highPct, activeDays, nightPct;
    }

    private static DeviceMetrics computeDeviceMetrics(List<ListeningModels.Session> sessions, String deviceName) {
        DeviceMetrics m = new DeviceMetrics();
        double energy = 0, highMin = 0, nightMin = 0;
        long lastDay = Long.MIN_VALUE;
        int activeDays = 0;
        TimeZone tz = TimeZone.getDefault();
        boolean hasDst = tz.useDaylightTime();
        int rawOff = tz.getRawOffset();
        for (int i = 0; i < sessions.size(); i++) {
            ListeningModels.Session s = sessions.get(i);
            if (!deviceName.equals(s.device)) continue;
            double min = (s.endMs - s.startMs) / 60000.0;
            if (min <= 0.0) continue;
            m.minutes += min;
            energy += min * Math.pow(10.0, s.db / 10.0);
            if (s.db >= 80.0) highMin += min;
            if (min > m.longestMin) m.longestMin = min;
            long localMs = FastDateMath.toLocalMillis(s.startMs, tz, hasDst, rawOff);
            long day = FastDateMath.floorDiv(localMs, FastDateMath.DAY_MS);
            if (day != lastDay) {
                activeDays++;
                lastDay = day;
            }
            int h = (int) ((localMs - day * FastDateMath.DAY_MS) / 3_600_000L);
            if (h >= 22 || h <= 5) nightMin += min;
        }
        m.activeDays = activeDays;
        m.avgDb = m.minutes > 0 ? Math.round((10.0 * Math.log10(energy / m.minutes)) * 10.0) / 10.0 : 0.0;
        m.highPct = m.minutes > 0 ? (int) Math.round((highMin / m.minutes) * 100.0) : 0;
        m.nightPct = m.minutes > 0 ? (int) Math.round((nightMin / m.minutes) * 100.0) : 0;
        return m;
    }
}
