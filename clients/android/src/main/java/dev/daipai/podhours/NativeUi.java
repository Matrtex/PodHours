package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.Switch;
import android.widget.TextView;

/**
 * 统一原生液态玻璃 UI 构建器：卡片、等高按钮、双列指标卡与统一风格的设置/异形屏/高刷弹窗。
 */
final class NativeUi {
    static int dp(Context ctx, int value) {
        return NativeTheme.dp(ctx, value);
    }

    static LinearLayout card(Context ctx, NativeTheme theme) {
        LinearLayout box = new LinearLayout(ctx);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setBackground(NativeTheme.cardDrawable(ctx, theme, 20));
        int p = dp(ctx, 16);
        box.setPadding(p, p, p, p);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.bottomMargin = dp(ctx, 14);
        box.setLayoutParams(lp);
        return box;
    }

    static TextView heading(Context ctx, NativeTheme theme, String text, float sp) {
        TextView tv = new TextView(ctx);
        tv.setText(text);
        tv.setTextSize(sp);
        tv.setTypeface(Typeface.DEFAULT_BOLD);
        tv.setTextColor(theme.text);
        return tv;
    }

    static TextView muted(Context ctx, NativeTheme theme, String text, float sp) {
        TextView tv = new TextView(ctx);
        tv.setText(text);
        tv.setTextSize(sp);
        tv.setTextColor(theme.muted);
        tv.setLineSpacing(dp(ctx, 3), 1f);
        return tv;
    }

    static Button pillButton(Context ctx, NativeTheme theme, String text, boolean primary, Runnable onClick) {
        Button btn = new Button(ctx);
        btn.setAllCaps(false);
        btn.setText(text);
        btn.setTextSize(14);
        btn.setTypeface(Typeface.DEFAULT_BOLD);
        btn.setTextColor(primary ? theme.accentInk : theme.text);
        btn.setBackground(NativeTheme.pillDrawable(ctx, primary ? theme.accent : theme.surfaceStrong,
                primary ? Color.TRANSPARENT : theme.stroke));
        btn.setMinHeight(dp(ctx, 44));
        btn.setMinimumHeight(dp(ctx, 44));
        btn.setPadding(dp(ctx, 16), 0, dp(ctx, 16), 0);
        btn.setOnClickListener(v -> onClick.run());
        return btn;
    }

    static LinearLayout metricGrid(Context ctx, NativeTheme theme, String[][] pairs) {
        LinearLayout wrap = new LinearLayout(ctx);
        wrap.setOrientation(LinearLayout.VERTICAL);
        for (int i = 0; i < pairs.length; i += 2) {
            LinearLayout row = new LinearLayout(ctx);
            row.setOrientation(LinearLayout.HORIZONTAL);
            LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            rlp.topMargin = dp(ctx, 8);
            row.setLayoutParams(rlp);
            for (int j = i; j < Math.min(i + 2, pairs.length); j++) {
                LinearLayout tile = new LinearLayout(ctx);
                tile.setOrientation(LinearLayout.VERTICAL);
                GradientDrawable bg = new GradientDrawable();
                bg.setColor(theme.surfaceStrong);
                bg.setCornerRadius(dp(ctx, 14));
                tile.setBackground(bg);
                int pad = dp(ctx, 12);
                tile.setPadding(pad, pad, pad, pad);
                LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
                if (j > i) tlp.leftMargin = dp(ctx, 8);
                tile.setLayoutParams(tlp);

                TextView val = heading(ctx, theme, pairs[j][0], 18);
                TextView lbl = muted(ctx, theme, pairs[j][1], 12);
                tile.addView(val);
                tile.addView(lbl);
                row.addView(tile);
            }
            wrap.addView(row);
        }
        return wrap;
    }

    /** 统一等高设置弹窗：主题配色、自动节日、高刷帧率（60/90/120Hz/自动）、异形屏四向与 R 角手调。 */
    static void showSettingsDialog(Activity activity, NativeTheme theme, DisplaySafeArea safeArea,
                                   Runnable onThemeOrRefreshChanged, Runnable onInsetsChanged,
                                   Runnable onTogglePreview, Runnable onOpenLock,
                                   Runnable onCheckUpdates,
                                   Runnable onOpenChangelog, Runnable onOpenFeedback) {
        ScrollView scroll = new ScrollView(activity);
        LinearLayout body = new LinearLayout(activity);
        body.setOrientation(LinearLayout.VERTICAL);
        int pad = dp(activity, 18);
        body.setPadding(pad, pad, pad, pad);
        body.setBackgroundColor(theme.background);

        // 1. 主题与节日
        body.addView(heading(activity, theme, "外观主题与全球节日", 15));
        String curTheme = NativeTheme.savedTheme(activity);
        LinearLayout themeRow = new LinearLayout(activity);
        themeRow.setOrientation(LinearLayout.VERTICAL);
        for (int i = 0; i < NativeTheme.THEME_OPTIONS.length; i += 2) {
            LinearLayout pair = new LinearLayout(activity);
            pair.setOrientation(LinearLayout.HORIZONTAL);
            LinearLayout.LayoutParams plp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            plp.topMargin = dp(activity, 8);
            pair.setLayoutParams(plp);
            for (int j = i; j < Math.min(i + 2, NativeTheme.THEME_OPTIONS.length); j++) {
                String id = NativeTheme.THEME_OPTIONS[j][0];
                String label = NativeTheme.THEME_OPTIONS[j][1];
                Button b = pillButton(activity, theme, label, id.equals(curTheme), () -> {
                    NativeTheme.saveTheme(activity, id);
                    onThemeOrRefreshChanged.run();
                });
                LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(0, dp(activity, 40), 1f);
                if (j > i) blp.leftMargin = dp(activity, 8);
                b.setLayoutParams(blp);
                pair.addView(b);
            }
            themeRow.addView(pair);
        }
        body.addView(themeRow);

        Switch holidaySw = settingSwitch(activity, theme, "按特殊节日日期自动切换主题", NativeTheme.autoHolidayEnabled(activity));
        holidaySw.setOnCheckedChangeListener((v, checked) -> {
            NativeTheme.setAutoHoliday(activity, checked);
            onThemeOrRefreshChanged.run();
        });
        body.addView(holidaySw);

        // 2. 高刷新率帧率选择
        TextView hzTitle = heading(activity, theme, "高刷新率设置", 15);
        hzTitle.setPadding(0, dp(activity, 16), 0, dp(activity, 6));
        body.addView(hzTitle);
        int curHz = NativeTheme.savedRefreshHz(activity);
        int[] hzOptions = { 0, 60, 90, 120 };
        String[] hzLabels = { "自动最高", "60 Hz", "90 Hz", "120 Hz" };
        LinearLayout hzRow = new LinearLayout(activity);
        hzRow.setOrientation(LinearLayout.HORIZONTAL);
        for (int i = 0; i < hzOptions.length; i++) {
            int hz = hzOptions[i];
            Button b = pillButton(activity, theme, hzLabels[i], hz == curHz, () -> {
                NativeTheme.saveRefreshHz(activity, hz);
                NativeTheme.applyRefreshRate(activity);
                onThemeOrRefreshChanged.run();
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(activity, 40), 1f);
            if (i > 0) lp.leftMargin = dp(activity, 6);
            b.setLayoutParams(lp);
            hzRow.addView(b);
        }
        body.addView(hzRow);

        // 2b. 液态玻璃通透度设置
        TextView glassTitle = heading(activity, theme, "液态玻璃通透度", 15);
        glassTitle.setPadding(0, dp(activity, 16), 0, dp(activity, 6));
        body.addView(glassTitle);
        int curGlass = NativeTheme.savedGlassTransparency(activity);
        int[] glassPresets = { 15, 55, 88 };
        String[] glassLabels = { "凝实 15%", "均衡 55%", "通透 88%" };
        LinearLayout glassRow = new LinearLayout(activity);
        glassRow.setOrientation(LinearLayout.HORIZONTAL);
        for (int i = 0; i < glassPresets.length; i++) {
            int val = glassPresets[i];
            Button b = pillButton(activity, theme, glassLabels[i], Math.abs(curGlass - val) <= 4, () -> {
                NativeTheme.saveGlassTransparency(activity, val);
                onThemeOrRefreshChanged.run();
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(activity, 40), 1f);
            if (i > 0) lp.leftMargin = dp(activity, 6);
            b.setLayoutParams(lp);
            glassRow.addView(b);
        }
        body.addView(glassRow);
        TextView glassReadout = muted(activity, theme, "当前通透度：" + curGlass + "%", 12);
        glassReadout.setPadding(0, dp(activity, 8), 0, 0);
        SeekBar glassBar = new SeekBar(activity);
        glassBar.setMax(100);
        glassBar.setProgress(curGlass);
        glassBar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar seekBar, int progress, boolean fromUser) {
                glassReadout.setText("当前通透度：" + progress + "%");
                if (fromUser) NativeTheme.saveGlassTransparency(activity, progress);
            }
            @Override public void onStartTrackingTouch(SeekBar seekBar) { }
            @Override public void onStopTrackingTouch(SeekBar seekBar) {
                onThemeOrRefreshChanged.run();
            }
        });
        body.addView(glassReadout);
        body.addView(glassBar);

        // 3. 异形屏与屏幕边缘手动调整
        TextView insTitle = heading(activity, theme, "异形屏与屏幕 R 角避让", 15);
        insTitle.setPadding(0, dp(activity, 16), 0, dp(activity, 4));
        body.addView(insTitle);
        TextView probeTv = muted(activity, theme, safeArea.describe(safeArea.resolve()), 12);
        body.addView(probeTv);

        DisplaySafeArea.Prefs prefs = DisplaySafeArea.loadPrefs(activity);
        Switch autoSw = settingSwitch(activity, theme, "自动适配刘海 / 挖孔 / 物理 R 角", prefs.auto);
        autoSw.setOnCheckedChangeListener((v, checked) -> {
            prefs.auto = checked;
            DisplaySafeArea.savePrefs(activity, prefs);
            probeTv.setText(safeArea.describe(safeArea.resolve()));
            onInsetsChanged.run();
        });
        body.addView(autoSw);

        addInsetSlider(activity, theme, body, "顶部避让 (dp)", prefs.topDp, 48, val -> {
            prefs.topDp = val; DisplaySafeArea.savePrefs(activity, prefs);
            probeTv.setText(safeArea.describe(safeArea.resolve())); onInsetsChanged.run();
        });
        addInsetSlider(activity, theme, body, "底部避让 (dp)", prefs.bottomDp, 48, val -> {
            prefs.bottomDp = val; DisplaySafeArea.savePrefs(activity, prefs);
            probeTv.setText(safeArea.describe(safeArea.resolve())); onInsetsChanged.run();
        });
        addInsetSlider(activity, theme, body, "左右避让 / 曲面 (dp)", prefs.sideDp, 48, val -> {
            prefs.sideDp = val; DisplaySafeArea.savePrefs(activity, prefs);
            probeTv.setText(safeArea.describe(safeArea.resolve())); onInsetsChanged.run();
        });
        addInsetSlider(activity, theme, body, "四角 R 角弧度 (dp)", prefs.cornerDp, 36, val -> {
            prefs.cornerDp = val; DisplaySafeArea.savePrefs(activity, prefs);
            probeTv.setText(safeArea.describe(safeArea.resolve())); onInsetsChanged.run();
        });

        LinearLayout insetActions = new LinearLayout(activity);
        insetActions.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams ialp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        ialp.topMargin = dp(activity, 10);
        insetActions.setLayoutParams(ialp);
        Button previewBtn = pillButton(activity, theme, "切换安全框预览", false, onTogglePreview);
        Button resetBtn = pillButton(activity, theme, "恢复默认边距", false, () -> {
            DisplaySafeArea.savePrefs(activity, new DisplaySafeArea.Prefs());
            probeTv.setText(safeArea.describe(safeArea.resolve()));
            onInsetsChanged.run();
        });
        LinearLayout.LayoutParams half1 = new LinearLayout.LayoutParams(0, dp(activity, 42), 1f);
        LinearLayout.LayoutParams half2 = new LinearLayout.LayoutParams(0, dp(activity, 42), 1f);
        half2.leftMargin = dp(activity, 8);
        previewBtn.setLayoutParams(half1);
        resetBtn.setLayoutParams(half2);
        insetActions.addView(previewBtn);
        insetActions.addView(resetBtn);
        body.addView(insetActions);

        // 4. 应用锁、检查更新、更新日志与意见反馈（等高统一交互）
        TextView sysTitle = heading(activity, theme, "隐私安全、更新与支持", 15);
        sysTitle.setPadding(0, dp(activity, 18), 0, dp(activity, 8));
        body.addView(sysTitle);
        Switch autoUpdateSw = settingSwitch(activity, theme, "进入 App 自动检查更新",
                ReleaseHistoryClient.autoCheckEnabled(activity));
        autoUpdateSw.setOnCheckedChangeListener((v, checked) -> ReleaseHistoryClient.setAutoCheckEnabled(activity, checked));
        body.addView(autoUpdateSw);
        body.addView(actionRow(activity, theme, "检查更新", onCheckUpdates));
        body.addView(actionRow(activity, theme, "应用锁设置（指纹 / PIN）", onOpenLock));
        body.addView(actionRow(activity, theme, "查看更新日志", onOpenChangelog));
        body.addView(actionRow(activity, theme, "隐私声明", () -> PrivacyPolicyContent.showDialog(activity, false)));
        body.addView(actionRow(activity, theme, "前往 GitHub 提交意见反馈", onOpenFeedback));

        scroll.addView(body);
        WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                .setTitle("外观、高刷与异形屏设置")
                .setView(scroll)
                .setPositiveButton("完成", null)
                .show());
    }

    private static Switch settingSwitch(Context ctx, NativeTheme theme, String label, boolean checked) {
        Switch sw = new Switch(ctx);
        sw.setText(label);
        sw.setTextColor(theme.text);
        sw.setTextSize(14);
        sw.setChecked(checked);
        sw.setMinHeight(dp(ctx, 48));
        return sw;
    }

    private static Button actionRow(Context ctx, NativeTheme theme, String label, Runnable action) {
        Button b = pillButton(ctx, theme, label, false, action);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(ctx, 44));
        lp.bottomMargin = dp(ctx, 8);
        b.setLayoutParams(lp);
        b.setGravity(Gravity.CENTER_VERTICAL | Gravity.START);
        return b;
    }

    private interface IntConsumer { void accept(int value); }

    private static void addInsetSlider(Context ctx, NativeTheme theme, LinearLayout parent,
                                       String label, int initial, int max, IntConsumer onChange) {
        TextView tv = muted(ctx, theme, label + "：" + initial + " dp", 12);
        tv.setPadding(0, dp(ctx, 6), 0, 0);
        SeekBar bar = new SeekBar(ctx);
        bar.setMax(max);
        bar.setProgress(Math.max(0, Math.min(max, initial)));
        bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar seekBar, int progress, boolean fromUser) {
                tv.setText(label + "：" + progress + " dp");
                if (fromUser) onChange.accept(progress);
            }
            @Override public void onStartTrackingTouch(SeekBar seekBar) { }
            @Override public void onStopTrackingTouch(SeekBar seekBar) { }
        });
        parent.addView(tv);
        parent.addView(bar);
    }
}
