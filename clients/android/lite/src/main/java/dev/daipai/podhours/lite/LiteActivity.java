package dev.daipai.podhours.lite;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.view.WindowInsetsController;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.SeekBar;
import android.widget.Switch;
import android.widget.TextView;
import android.widget.Toast;
import dev.daipai.podhours.AudioOutputs;
import dev.daipai.podhours.DisplaySafeArea;
import dev.daipai.podhours.HealthFileParser;
import dev.daipai.podhours.LeaderboardClient;
import dev.daipai.podhours.ListeningModels;
import dev.daipai.podhours.NativeTheme;
import dev.daipai.podhours.PrivacyPolicyContent;
import dev.daipai.podhours.ReleaseHistoryClient;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * PodHours Android 极简纯原生轻应用（100% 零 WebView、零三方依赖）：
 * 内置流式健康包解析、180 天示例报告、WHO 护耳预算、公开榜单及异形屏/高刷适配，体积轻量。
 */
public final class LiteActivity extends Activity {
    private static final int FILE_PICK = 101;
    private static final String[] TABS = { "轻工作台", "排行榜", "显示适配" };

    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private AudioManager audioManager;
    private DisplaySafeArea safeArea;
    private NativeTheme theme;

    private FrameLayout rootOverlay;
    private LinearLayout topBar;
    private FrameLayout host;
    private LinearLayout bottomNav;
    private View previewFrame;
    private boolean previewVisible;
    private int activeTab;
    private String boardPeriod = "month";
    private ListeningModels.Report report;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        audioManager = getSystemService(AudioManager.class);
        safeArea = new DisplaySafeArea(this);
        theme = NativeTheme.resolve(this);
        NativeTheme.applyRefreshRate(this);
        configureWindow();
        buildShell();
        setContentView(rootOverlay);

        rootOverlay.setOnApplyWindowInsetsListener((view, insets) -> {
            applySafeArea(safeArea.capture(insets));
            return insets;
        });
        rootOverlay.requestApplyInsets();
        switchTab(0);
        if (ReleaseHistoryClient.autoCheckEnabled(this)) {
            checkLiteUpdates(false);
        }
    }

    @SuppressWarnings("deprecation")
    private void configureWindow() {
        Window window = getWindow();
        if (Build.VERSION.SDK_INT >= 30) {
            window.setDecorFitsSystemWindows(false);
            WindowManager.LayoutParams lp = window.getAttributes();
            lp.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS;
            window.setAttributes(lp);
            WindowInsetsController ctrl = window.getInsetsController();
            if (ctrl != null) {
                int mask = WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS | WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS;
                ctrl.setSystemBarsAppearance(theme.dark ? 0 : mask, mask);
            }
        } else {
            if (Build.VERSION.SDK_INT >= 28) {
                WindowManager.LayoutParams lp = window.getAttributes();
                lp.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
                window.setAttributes(lp);
            }
            window.getDecorView().setSystemUiVisibility(
                    View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
        }
        window.setStatusBarColor(Color.TRANSPARENT);
        window.setNavigationBarColor(Color.TRANSPARENT);
    }

    private void buildShell() {
        rootOverlay = new FrameLayout(this);
        rootOverlay.setBackground(NativeTheme.ambientBackdrop(theme));

        LinearLayout shell = new LinearLayout(this);
        shell.setOrientation(LinearLayout.VERTICAL);

        topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setBackgroundColor(theme.navBar);
        TextView brand = titleTv("PodHours 轻应用", 19);
        brand.setTextColor(theme.accent);
        topBar.addView(brand);

        host = new FrameLayout(this);
        host.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));

        bottomNav = new LinearLayout(this);
        bottomNav.setOrientation(LinearLayout.HORIZONTAL);
        bottomNav.setBackgroundColor(theme.navBar);
        for (int i = 0; i < TABS.length; i++) {
            final int idx = i;
            Button b = new Button(this);
            b.setAllCaps(false);
            b.setText(TABS[i]);
            b.setTextSize(13);
            b.setMinHeight(dp(44));
            b.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            b.setOnClickListener(v -> switchTab(idx));
            bottomNav.addView(b);
        }

        shell.addView(topBar);
        shell.addView(host);
        shell.addView(bottomNav);
        rootOverlay.addView(shell, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        previewFrame = new View(this);
        previewFrame.setVisibility(View.GONE);
        rootOverlay.addView(previewFrame);
    }

    private void applySafeArea(DisplaySafeArea.InsetsPx ins) {
        int h = dp(16);
        topBar.setPadding(ins.left + h, ins.top + dp(10), ins.right + h, dp(10));
        host.setPadding(ins.left, 0, ins.right, 0);
        bottomNav.setPadding(ins.left + dp(8), dp(6), ins.right + dp(8), ins.bottom + dp(6));

        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT);
        lp.setMargins(ins.left, ins.top, ins.right, ins.bottom);
        previewFrame.setLayoutParams(lp);
        GradientDrawable d = new GradientDrawable();
        d.setColor((theme.accent & 0x00FFFFFF) | 0x14000000);
        d.setStroke(dp(2), theme.accent, dp(6), dp(4));
        d.setCornerRadius(Math.max(dp(12), ins.corner));
        previewFrame.setBackground(d);
        previewFrame.setVisibility(previewVisible ? View.VISIBLE : View.GONE);
    }

    private void switchTab(int idx) {
        activeTab = idx;
        host.removeAllViews();
        for (int i = 0; i < bottomNav.getChildCount(); i++) {
            Button b = (Button) bottomNav.getChildAt(i);
            boolean active = i == idx;
            b.setTextColor(active ? theme.accentInk : theme.muted);
            b.setBackground(active ? NativeTheme.pillDrawable(this, theme.accent, Color.TRANSPARENT) : null);
        }
        if (idx == 0) host.addView(buildLiteWorkbench());
        else if (idx == 1) host.addView(buildBoardView());
        else host.addView(buildDisplayView());
    }

    private View buildLiteWorkbench() {
        ScrollView scroll = new ScrollView(this);
        LinearLayout root = col(dp(16));

        LinearLayout hero = card();
        hero.addView(titleTv("纯原生轻听工作台", 21));
        hero.addView(subTv("零 WebView、极小安装包：本地解析 ZIP / XML / JSON / CSV，原始数据绝不上传。"));
        Button pickBtn = pillBtn("导入健康文件（ZIP / XML / JSON / CSV）", true, this::pickFile);
        Button sampleBtn = pillBtn("加载 180 天示例报告", false, () -> worker.execute(() -> {
            report = ListeningModels.buildReport(ListeningModels.generateSample(), "180 天示例", true);
            runOnUiThread(() -> switchTab(0));
        }));
        addSpaceBtn(hero, pickBtn, 12);
        addSpaceBtn(hero, sampleBtn, 8);
        root.addView(hero);

        if (report != null) {
            LinearLayout repCard = card();
            repCard.addView(titleTv(report.personaTitle + " · " + report.sourceLabel, 17));
            repCard.addView(subTv(String.format(Locale.CHINA,
                    "累计 %s · 活跃 %d 天 · 平均 %.1f dB（峰值 %.1f dB）\n近 7 天 WHO 声级负荷：%d%% · 最长连续 %d 天\n主力耳机：%s",
                    ListeningModels.formatMinutes(report.totalSeconds / 60.0), report.activeDays,
                    report.avgDb, report.peakDb, report.whoPct, report.bestStreak,
                    report.devices.isEmpty() ? "—" : report.devices.get(0).name)));
            root.addView(repCard);
        }

        LinearLayout who = card();
        who.addView(titleTv("WHO 护耳安全预算", 16));
        TextView readout = titleTv("75 dB · 约 127 小时 / 周", 19);
        readout.setTextColor(theme.accent);
        readout.setPadding(0, dp(6), 0, dp(4));
        SeekBar bar = new SeekBar(this);
        bar.setMax(50);
        bar.setProgress(20);
        bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar s, int p, boolean u) {
                int db = 55 + p;
                double h = ListeningModels.whoAllowedHours(db);
                readout.setText(db + " dB · 约 " + (h >= 100 ? Math.round(h) : String.format(Locale.US, "%.1f", h)) + " 小时 / 周");
            }
            @Override public void onStartTrackingTouch(SeekBar s) { }
            @Override public void onStopTrackingTouch(SeekBar s) { }
        });
        who.addView(readout);
        who.addView(bar);
        AudioDeviceInfo hp = new AudioOutputs(audioManager).listeningDevice();
        who.addView(subTv("当前耳机输出：" + (hp != null && hp.getProductName() != null ? hp.getProductName() : "未连接外接耳机")));
        root.addView(who);

        scroll.addView(root);
        return scroll;
    }

    private View buildBoardView() {
        ScrollView scroll = new ScrollView(this);
        LinearLayout root = col(dp(16));

        LinearLayout card = card();
        card.addView(titleTv("聆听排行榜", 18));
        LinearLayout seg = new LinearLayout(this);
        seg.setOrientation(LinearLayout.HORIZONTAL);
        seg.setPadding(0, dp(10), 0, dp(10));
        String[][] tabs = { { "week", "本周" }, { "month", "本月" }, { "year", "本年" } };
        TextView status = subTv("正在加载榜单…");
        LinearLayout rows = new LinearLayout(this);
        rows.setOrientation(LinearLayout.VERTICAL);

        Runnable reload = () -> {
            status.setText("正在加载榜单…");
            rows.removeAllViews();
            worker.execute(() -> {
                try {
                    LeaderboardClient.BoardResult res = LeaderboardClient.fetchBoard(boardPeriod);
                    runOnUiThread(() -> {
                        status.setText("参与人数：" + res.participants + " · 群体平均："
                                + (res.avgMinutes > 0 ? ListeningModels.formatMinutes(res.avgMinutes) : "—"));
                        for (LeaderboardClient.Entry e : res.entries) {
                            TextView line = subTv(e.rank + ". " + e.nickname + " — " + ListeningModels.formatMinutes(e.minutes));
                            line.setTextColor(e.rank <= 3 ? theme.accent : theme.text);
                            line.setPadding(0, dp(6), 0, dp(6));
                            rows.addView(line);
                        }
                    });
                } catch (Exception err) {
                    runOnUiThread(() -> status.setText("当前离线或无法连接榜单服务。"));
                }
            });
        };

        for (int i = 0; i < tabs.length; i++) {
            String key = tabs[i][0];
            Button b = pillBtn(tabs[i][1], key.equals(boardPeriod), () -> {
                boardPeriod = key;
                switchTab(1);
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(36), 1f);
            if (i > 0) lp.leftMargin = dp(8);
            b.setLayoutParams(lp);
            seg.addView(b);
        }
        card.addView(seg);
        card.addView(status);
        card.addView(rows);
        root.addView(card);
        reload.run();

        scroll.addView(root);
        return scroll;
    }

    private View buildDisplayView() {
        ScrollView scroll = new ScrollView(this);
        LinearLayout root = col(dp(16));

        LinearLayout insCard = card();
        insCard.addView(titleTv("异形屏与 R 角安全区适配", 17));
        TextView probe = subTv(safeArea.describe(safeArea.resolve()));
        insCard.addView(probe);
        DisplaySafeArea.Prefs p = DisplaySafeArea.loadPrefs(this);
        Switch sw = new Switch(this);
        sw.setText("自动适配刘海 / 挖孔 / 物理 R 角");
        sw.setTextColor(theme.text);
        sw.setChecked(p.auto);
        sw.setMinHeight(dp(46));
        sw.setOnCheckedChangeListener((v, c) -> {
            p.auto = c; DisplaySafeArea.savePrefs(this, p);
            probe.setText(safeArea.describe(safeArea.resolve()));
            applySafeArea(safeArea.resolve());
        });
        insCard.addView(sw);
        addSlider(insCard, "顶部避让 (dp)", p.topDp, 48, v -> { p.topDp = v; saveAndApply(p, probe); });
        addSlider(insCard, "底部避让 (dp)", p.bottomDp, 48, v -> { p.bottomDp = v; saveAndApply(p, probe); });
        addSlider(insCard, "左右 / 曲面避让 (dp)", p.sideDp, 48, v -> { p.sideDp = v; saveAndApply(p, probe); });
        addSlider(insCard, "四角 R 角弧度 (dp)", p.cornerDp, 36, v -> { p.cornerDp = v; saveAndApply(p, probe); });
        addSpaceBtn(insCard, pillBtn(previewVisible ? "关闭安全框预览" : "预览安全区边界框", false, () -> {
            previewVisible = !previewVisible;
            applySafeArea(safeArea.resolve());
            switchTab(2);
        }), 10);
        addSpaceBtn(insCard, pillBtn("恢复默认边距", false, () -> {
            DisplaySafeArea.savePrefs(this, new DisplaySafeArea.Prefs());
            previewVisible = false;
            applySafeArea(safeArea.resolve());
            switchTab(2);
        }), 8);
        root.addView(insCard);

        LinearLayout hzCard = card();
        hzCard.addView(titleTv("高刷新率与主题", 17));
        int curHz = NativeTheme.savedRefreshHz(this);
        LinearLayout hzRow = new LinearLayout(this);
        hzRow.setOrientation(LinearLayout.HORIZONTAL);
        hzRow.setPadding(0, dp(10), 0, dp(6));
        int[] hzVals = { 0, 60, 90, 120 };
        String[] hzNames = { "自动最高", "60Hz", "90Hz", "120Hz" };
        for (int i = 0; i < hzVals.length; i++) {
            int val = hzVals[i];
            Button b = pillBtn(hzNames[i], val == curHz, () -> {
                NativeTheme.saveRefreshHz(this, val);
                NativeTheme.applyRefreshRate(this);
                switchTab(2);
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(38), 1f);
            if (i > 0) lp.leftMargin = dp(6);
            b.setLayoutParams(lp);
            hzRow.addView(b);
        }
        hzCard.addView(hzRow);
        addSpaceBtn(hzCard, pillBtn("切换深色 / 浅色外观", false, () -> {
            NativeTheme.saveTheme(this, theme.dark ? "light" : "dark");
            recreate();
        }), 8);
        int curGlass = NativeTheme.savedGlassTransparency(this);
        TextView glassTv = subTv("液态玻璃通透度：" + curGlass + "%");
        glassTv.setPadding(0, dp(12), 0, dp(6));
        hzCard.addView(glassTv);
        LinearLayout glassRow = new LinearLayout(this);
        glassRow.setOrientation(LinearLayout.HORIZONTAL);
        int[] glassVals = { 15, 55, 88 };
        String[] glassNames = { "凝实", "均衡", "通透" };
        for (int i = 0; i < glassVals.length; i++) {
            int val = glassVals[i];
            Button b = pillBtn(glassNames[i], Math.abs(curGlass - val) <= 4, () -> {
                NativeTheme.saveGlassTransparency(this, val);
                recreate();
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(36), 1f);
            if (i > 0) lp.leftMargin = dp(6);
            b.setLayoutParams(lp);
            glassRow.addView(b);
        }
        hzCard.addView(glassRow);
        SeekBar glassBar = new SeekBar(this);
        glassBar.setMax(100);
        glassBar.setProgress(curGlass);
        glassBar.setPadding(0, dp(8), 0, dp(4));
        glassBar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar s, int p, boolean u) {
                glassTv.setText("液态玻璃通透度：" + p + "%");
                if (u) NativeTheme.saveGlassTransparency(LiteActivity.this, p);
            }
            @Override public void onStartTrackingTouch(SeekBar s) { }
            @Override public void onStopTrackingTouch(SeekBar s) { recreate(); }
        });
        hzCard.addView(glassBar);
        root.addView(hzCard);

        LinearLayout updCard = card();
        updCard.addView(titleTv("应用更新", 17));
        Switch autoUpd = new Switch(this);
        autoUpd.setText("进入 App 自动检查更新");
        autoUpd.setTextColor(theme.text);
        autoUpd.setChecked(ReleaseHistoryClient.autoCheckEnabled(this));
        autoUpd.setMinHeight(dp(46));
        autoUpd.setOnCheckedChangeListener((v, c) -> ReleaseHistoryClient.setAutoCheckEnabled(this, c));
        updCard.addView(autoUpd);
        addSpaceBtn(updCard, pillBtn("立即检查更新", true, () -> checkLiteUpdates(true)), 6);
        addSpaceBtn(updCard, pillBtn("隐私声明", false, () -> PrivacyPolicyContent.showDialog(this, false)), 8);
        root.addView(updCard);

        scroll.addView(root);
        return scroll;
    }

    private String liteVersionName() {
        try {
            String v = getPackageManager().getPackageInfo(getPackageName(), 0).versionName;
            if (v != null && !v.isEmpty()) return v;
        } catch (Exception ignored) { }
        return "3.2.0";
    }

    private void checkLiteUpdates(boolean userInitiated) {
        if (userInitiated) Toast.makeText(this, "正在检查更新…", Toast.LENGTH_SHORT).show();
        String installed = liteVersionName();
        boolean prefersZh = Locale.getDefault().getLanguage().startsWith("zh");
        worker.execute(() -> {
            ReleaseHistoryClient.UpdateCheck res = ReleaseHistoryClient.checkForUpdates(installed, prefersZh, userInitiated);
            runOnUiThread(() -> {
                if (isFinishing()) return;
                if (res.status == ReleaseHistoryClient.UpdateCheck.STATUS_AVAILABLE && res.latest != null) {
                    if (!userInitiated && ReleaseHistoryClient.isVersionDismissed(this, res.latest.version)) return;
                    AlertDialog.Builder dlg = new AlertDialog.Builder(this)
                            .setTitle("发现新版本 v" + res.latest.version)
                            .setMessage("当前 v" + installed + " → 最新 v" + res.latest.version + "\n\n" + res.latest.bullets)
                            .setPositiveButton("前往下载", (d, w) ->
                                    ReleaseHistoryClient.downloadOrOpenRelease(this, worker, res.latest, true));
                    if (!userInitiated) {
                        dlg.setNegativeButton("忽略此版本", (d, w) -> ReleaseHistoryClient.dismissVersion(this, res.latest.version));
                    } else {
                        dlg.setNegativeButton("稍后", null);
                    }
                    dlg.show();
                } else if (userInitiated) {
                    Toast.makeText(this,
                            res.status == ReleaseHistoryClient.UpdateCheck.STATUS_UP_TO_DATE
                                    ? "当前 v" + installed + " 已是最新版本"
                                    : "未能联网检查更新，请稍后重试",
                            Toast.LENGTH_LONG).show();
                }
            });
        });
    }

    private void saveAndApply(DisplaySafeArea.Prefs p, TextView probe) {
        DisplaySafeArea.savePrefs(this, p);
        DisplaySafeArea.InsetsPx ins = safeArea.resolve();
        probe.setText(safeArea.describe(ins));
        applySafeArea(ins);
    }

    private void pickFile() {
        try {
            startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"), FILE_PICK);
        } catch (ActivityNotFoundException e) {
            Toast.makeText(this, "未找到文件选择器", Toast.LENGTH_SHORT).show();
        }
    }

    @Override
    protected void onActivityResult(int req, int res, Intent data) {
        if (req == FILE_PICK && res == RESULT_OK && data != null && data.getData() != null) {
            Uri uri = data.getData();
            Toast.makeText(this, "正在流式解析…", Toast.LENGTH_SHORT).show();
            worker.execute(() -> {
                try {
                    String name = HealthFileParser.queryDisplayName(getContentResolver(), uri);
                    List<ListeningModels.Session> rows = HealthFileParser.parseUri(getContentResolver(), uri, name);
                    if (rows.isEmpty()) {
                        runOnUiThread(() -> Toast.makeText(this, "文件中没有耳机音频暴露记录", Toast.LENGTH_LONG).show());
                        return;
                    }
                    report = ListeningModels.buildReport(rows, name, false);
                    runOnUiThread(() -> switchTab(0));
                } catch (Exception err) {
                    runOnUiThread(() -> Toast.makeText(this, "解析失败：" + err.getMessage(), Toast.LENGTH_LONG).show());
                }
            });
            return;
        }
        super.onActivityResult(req, res, data);
    }

    @Override
    protected void onDestroy() {
        super.onDestroy();
        worker.shutdownNow();
    }

    private int dp(int v) { return NativeTheme.dp(this, v); }
    private LinearLayout col(int pad) {
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);
        l.setPadding(pad, dp(12), pad, dp(24));
        return l;
    }
    private LinearLayout card() {
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);
        l.setBackground(NativeTheme.cardDrawable(this, theme, 20));
        int p = dp(16);
        l.setPadding(p, p, p, p);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.bottomMargin = dp(14);
        l.setLayoutParams(lp);
        return l;
    }
    private TextView titleTv(String s, float sp) {
        TextView t = new TextView(this);
        t.setText(s); t.setTextSize(sp); t.setTypeface(Typeface.DEFAULT_BOLD); t.setTextColor(theme.text);
        return t;
    }
    private TextView subTv(String s) {
        TextView t = new TextView(this);
        t.setText(s); t.setTextSize(13); t.setTextColor(theme.muted); t.setLineSpacing(dp(3), 1f);
        return t;
    }
    private Button pillBtn(String s, boolean primary, Runnable click) {
        Button b = new Button(this);
        b.setAllCaps(false); b.setText(s); b.setTextSize(13); b.setTypeface(Typeface.DEFAULT_BOLD);
        b.setTextColor(primary ? theme.accentInk : theme.text);
        b.setBackground(NativeTheme.pillDrawable(this, primary ? theme.accent : theme.surfaceStrong, primary ? Color.TRANSPARENT : theme.stroke));
        b.setMinHeight(dp(42)); b.setOnClickListener(v -> click.run());
        return b;
    }
    private void addSpaceBtn(LinearLayout parent, Button b, int topDp) {
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.topMargin = dp(topDp);
        b.setLayoutParams(lp);
        parent.addView(b);
    }
    private interface IntCb { void set(int v); }
    private void addSlider(LinearLayout p, String label, int init, int max, IntCb cb) {
        TextView tv = subTv(label + "：" + init + " dp");
        tv.setPadding(0, dp(6), 0, 0);
        SeekBar bar = new SeekBar(this);
        bar.setMax(max); bar.setProgress(Math.max(0, Math.min(max, init)));
        bar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar s, int v, boolean u) {
                tv.setText(label + "：" + v + " dp");
                if (u) cb.set(v);
            }
            @Override public void onStartTrackingTouch(SeekBar s) { }
            @Override public void onStopTrackingTouch(SeekBar s) { }
        });
        p.addView(tv); p.addView(bar);
    }
}
