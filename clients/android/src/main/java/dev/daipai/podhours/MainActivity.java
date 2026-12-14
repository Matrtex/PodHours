package dev.daipai.podhours;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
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
import android.widget.TextView;
import android.widget.Toast;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * PodHours Android 纯原生主入口（100% 零 WebView）：
 * 原生 120Hz 高刷渲染、5 大标签页（工作台 / 报告 / 设备目录 / 工具 / 排行榜）、
 * 异形屏刘海挖孔与物理 R 角自动+手调、Health Connect、本机佩戴追踪、Wear OS 同步与应用锁。
 */
public final class MainActivity extends Activity {
    private static final int OPEN_HEALTH_FILE = 40;
    private static final String[] TAB_NAMES = { "工作台", "报告", "设备", "工具", "榜单" };

    private final ExecutorService ioPool = Executors.newSingleThreadExecutor();
    private AudioManager audioManager;
    private DisplaySafeArea safeArea;
    private PlaybackMeter playbackMeter;
    private HealthConnectBridge healthBridge;
    private LocalAiBridge aiBridge;
    private WearReportSync wearSync;
    private ReportFileSaver fileSaver;
    private CatalogRepository catalogRepo;
    private NativeAudioLab audioLab;
    private MainActivityDialogs dialogs;
    private WorkspaceLock workspaceLock;

    private NativeTheme theme;
    private FrameLayout rootOverlay;
    private LinearLayout shell;
    private LinearLayout topBar;
    private FrameLayout contentHost;
    private LinearLayout bottomNav;
    private View previewFrame;
    private boolean previewVisible;

    private int activeTab;
    private ListeningModels.Report currentReport;
    private HealthConnectBridge.Summary healthSummary;
    private WorkbenchTab workbenchTab;
    private CatalogTab catalogTab;
    private ToolsTab toolsTab;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        audioManager = getSystemService(AudioManager.class);
        safeArea = new DisplaySafeArea(this);
        playbackMeter = new PlaybackMeter(this, audioManager);
        healthBridge = new HealthConnectBridge(this);
        healthSummary = healthBridge.initialStatus();
        aiBridge = new LocalAiBridge(this);
        wearSync = new WearReportSync(this);
        fileSaver = new ReportFileSaver(this);
        catalogRepo = new CatalogRepository(this);
        audioLab = new NativeAudioLab();
        dialogs = new MainActivityDialogs(this);

        configureWindow();
        buildShell();
        workspaceLock = new WorkspaceLock(this, rootOverlay, R.string.audio_outputs,
                this::showPublicOutputs, () -> {
                    playbackMeter.stop();
                    audioLab.stop();
                });
        workspaceLock.configureTabs(TAB_NAMES, () -> {
            if (contentHost != null) switchTab(activeTab);
        });
        setContentView(workspaceLock.view());

        rootOverlay.setOnApplyWindowInsetsListener((view, insets) -> {
            applySafeArea(safeArea.capture(insets));
            return insets;
        });
        rootOverlay.requestApplyInsets();

        playbackMeter.setListener(status -> runOnUiThread(() -> {
            if (workbenchTab != null) workbenchTab.bindMeter(status);
        }));
        switchTab(0);
        if (ReleaseHistoryClient.autoCheckEnabled(this)) {
            dialogs.checkForUpdates(theme.id, theme.dark ? "dark" : "light", false);
        }
    }

    @SuppressWarnings("deprecation")
    private void configureWindow() {
        theme = NativeTheme.resolve(this);
        NativeTheme.applyRefreshRate(this);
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

        shell = new LinearLayout(this);
        shell.setOrientation(LinearLayout.VERTICAL);

        // 顶部液态玻璃栏
        topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setGravity(Gravity.CENTER_VERTICAL);
        topBar.setBackgroundColor(theme.navBar);
        TextView brand = NativeUi.heading(this, theme, "PodHours", 20);
        brand.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        Button settingsBtn = NativeUi.pillButton(this, theme, "外观 / 适配", false, this::openSettings);
        settingsBtn.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(this, 36)));
        topBar.addView(brand);
        topBar.addView(settingsBtn);

        contentHost = new FrameLayout(this);
        contentHost.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));

        // 底部原生 5 Tab 导航栏
        bottomNav = new LinearLayout(this);
        bottomNav.setOrientation(LinearLayout.HORIZONTAL);
        bottomNav.setBackgroundColor(theme.navBar);
        for (int i = 0; i < TAB_NAMES.length; i++) {
            final int idx = i;
            Button tabBtn = new Button(this);
            tabBtn.setAllCaps(false);
            tabBtn.setText(TAB_NAMES[i]);
            tabBtn.setTextSize(13);
            tabBtn.setBackground(null);
            tabBtn.setMinHeight(NativeUi.dp(this, 46));
            tabBtn.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            tabBtn.setOnClickListener(v -> switchTab(idx));
            bottomNav.addView(tabBtn);
        }

        shell.addView(topBar);
        shell.addView(contentHost);
        shell.addView(bottomNav);
        rootOverlay.addView(shell, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        // 异形屏安全区可视化虚线预览框
        previewFrame = new View(this);
        previewFrame.setVisibility(View.GONE);
        rootOverlay.addView(previewFrame);
    }

    private void applySafeArea(DisplaySafeArea.InsetsPx ins) {
        int hPad = NativeUi.dp(this, 16);
        topBar.setPadding(ins.left + hPad, ins.top + NativeUi.dp(this, 10), ins.right + hPad, NativeUi.dp(this, 10));
        contentHost.setPadding(ins.left, 0, ins.right, 0);
        bottomNav.setPadding(ins.left + NativeUi.dp(this, 8), NativeUi.dp(this, 6), ins.right + NativeUi.dp(this, 8), ins.bottom + NativeUi.dp(this, 6));

        FrameLayout.LayoutParams plp = new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT);
        plp.setMargins(ins.left, ins.top, ins.right, ins.bottom);
        previewFrame.setLayoutParams(plp);
        GradientDrawable border = new GradientDrawable();
        border.setColor((theme.accent & 0x00FFFFFF) | 0x14000000);
        border.setStroke(NativeUi.dp(this, 2), theme.accent, NativeUi.dp(this, 6), NativeUi.dp(this, 4));
        border.setCornerRadius(Math.max(NativeUi.dp(this, 12), ins.corner));
        previewFrame.setBackground(border);
        previewFrame.setVisibility(previewVisible ? View.VISIBLE : View.GONE);
    }

    private void switchTab(int index) {
        activeTab = index;
        if (toolsTab != null && index != 3) toolsTab.release();
        if (catalogTab != null && index != 2) { catalogTab.release(); catalogTab = null; }
        contentHost.removeAllViews();

        for (int i = 0; i < bottomNav.getChildCount(); i++) {
            Button b = (Button) bottomNav.getChildAt(i);
            boolean active = i == index;
            b.setTextColor(active ? theme.accentInk : theme.muted);
            b.setBackground(active ? NativeTheme.pillDrawable(this, theme.accent, Color.TRANSPARENT) : null);
        }

        if (workspaceLock != null && workspaceLock.isTabLocked(index)) {
            contentHost.addView(workspaceLock.createTabLockView(TAB_NAMES[index]));
            return;
        }

        if (index == 0) {
            workbenchTab = new WorkbenchTab(this, theme, new WorkbenchTab.Host() {
                @Override public void pickHealthFile() { openFilePicker(); }
                @Override public void loadSampleReport() { loadSample(); }
                @Override public void importLocalRecordedSessions() { importRecorded(); }
                @Override public void openReportTab() { switchTab(1); }
                @Override public void togglePlaybackMeter() {
                    if (playbackMeter.isRunning()) playbackMeter.stop();
                    else playbackMeter.start();
                }
                @Override public void clearPlaybackMeter() {
                    playbackMeter.clearAll();
                    Toast.makeText(MainActivity.this, "已清空本机耳机记录", Toast.LENGTH_SHORT).show();
                }
                @Override public void readHealthConnect() {
                    healthBridge.readSummary(s -> {
                        healthSummary = s;
                        if (workbenchTab != null) workbenchTab.bindHealth(s);
                    });
                }
                @Override public void openVendorHealthApp() { healthBridge.openInstalledVendorHealth(); }
            });
            contentHost.addView(workbenchTab.build(currentReport, playbackMeter.currentStatus(), healthSummary));
        } else if (index == 1) {
            ReportTab rep = new ReportTab(this, theme, aiBridge, new ReportTab.Host() {
                @Override public void openWorkbenchTab() { switchTab(0); }
                @Override public void syncToWearOs(ListeningModels.Report r) { wearSync.chooseWatch(r.toWearSummary()); }
                @Override public void exportCsv(ListeningModels.Report r) {
                    fileSaver.saveBytes("podhours-report.csv", "text/csv", r.toCsv().getBytes(StandardCharsets.UTF_8));
                }
                @Override public void exportPosterPng(ListeningModels.Report r) {
                    byte[] png = NativeChartsView.renderPosterPng(r, theme);
                    PosterShareSheet.show(MainActivity.this, theme, r, png, () ->
                            fileSaver.saveBytes("podhours-persona.png", "image/png", png)
                    );
                }
                @Override public void clearReport() {
                    currentReport = null;
                    switchTab(0);
                }
            });
            contentHost.addView(rep.build(currentReport));
        } else if (index == 2) {
            catalogTab = new CatalogTab(this, theme, catalogRepo);
            contentHost.addView(catalogTab.build());
        } else if (index == 3) {
            toolsTab = new ToolsTab(this, theme, audioManager, audioLab);
            contentHost.addView(toolsTab.build());
        } else {
            contentHost.addView(new LeaderboardTab(this, theme).build(currentReport));
        }
    }

    private void openSettings() {
        NativeUi.showSettingsDialog(this, theme, safeArea,
                this::recreate,
                () -> applySafeArea(safeArea.resolve()),
                () -> {
                    previewVisible = !previewVisible;
                    applySafeArea(safeArea.resolve());
                },
                () -> workspaceLock.settings(),
                () -> dialogs.checkForUpdates(theme.id, theme.dark ? "dark" : "light", true),
                () -> dialogs.showChangelog(theme.id, theme.dark ? "dark" : "light"),
                () -> dialogs.openGitHubFeedback());
    }

    private void openFilePicker() {
        try {
            Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .setType("*/*")
                    .putExtra(Intent.EXTRA_MIME_TYPES, new String[] {
                            "application/zip", "text/xml", "application/xml", "application/json", "text/csv", "text/plain"
                    });
            startActivityForResult(intent, OPEN_HEALTH_FILE);
        } catch (ActivityNotFoundException e) {
            Toast.makeText(this, "当前设备未找到文件选择器", Toast.LENGTH_SHORT).show();
        }
    }

    private void loadSample() {
        ioPool.execute(() -> {
            ListeningModels.Report r = ListeningModels.buildReport(ListeningModels.generateSample(), "180 天示例数据", true);
            runOnUiThread(() -> {
                currentReport = r;
                switchTab(1);
            });
        });
    }

    private void importRecorded() {
        List<ListeningModels.Session> sessions = playbackMeter.exportSessions();
        if (sessions.isEmpty()) {
            Toast.makeText(this, "本机尚未保存耳机佩戴片段（单段需满 15 秒）", Toast.LENGTH_SHORT).show();
            return;
        }
        currentReport = ListeningModels.buildReport(sessions, "Android 本机佩戴记录", false);
        maybeAutoSyncLeaderboard(currentReport);
        switchTab(1);
    }

    private void maybeAutoSyncLeaderboard(ListeningModels.Report r) {
        if (r == null || r.isSample || !LeaderboardClient.autoSyncEnabled(this)) return;
        String nick = LeaderboardClient.savedNickname(this);
        if (nick.isEmpty()) return;
        ioPool.execute(() -> {
            try {
                LeaderboardClient.submitEntry(this, nick, r.weekMinutes, r.monthMinutes, r.yearMinutes);
            } catch (Exception ignored) { }
        });
    }

    private void showPublicOutputs() {
        AudioOutputs outputs = new AudioOutputs(audioManager);
        String msg = AudioOutputs.host() + "\n可用音频输出：" + outputs.available.size() + " 项";
        dialogs.showPublicOutputs(msg, theme.id, theme.dark ? "dark" : "light");
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        if (workspaceLock.receiveCredential(requestCode, resultCode)) return;
        if (requestCode == ReportFileSaver.REQUEST) {
            fileSaver.onActivityResult(resultCode, data);
            return;
        }
        if (requestCode == OPEN_HEALTH_FILE && resultCode == RESULT_OK && data != null && data.getData() != null) {
            Uri uri = data.getData();
            Toast.makeText(this, "正在流式解析健康文件…", Toast.LENGTH_SHORT).show();
            ioPool.execute(() -> {
                try {
                    String name = HealthFileParser.queryDisplayName(getContentResolver(), uri);
                    List<ListeningModels.Session> rows = HealthFileParser.parseUri(getContentResolver(), uri, name);
                    if (rows.isEmpty()) {
                        runOnUiThread(() -> Toast.makeText(this, "文件中未找到耳机音频暴露记录", Toast.LENGTH_LONG).show());
                        return;
                    }
                    ListeningModels.Report rep = ListeningModels.buildReport(rows, name, false);
                    maybeAutoSyncLeaderboard(rep);
                    runOnUiThread(() -> {
                        currentReport = rep;
                        switchTab(1);
                    });
                } catch (Exception err) {
                    runOnUiThread(() -> Toast.makeText(this, "解析失败：" + err.getMessage(), Toast.LENGTH_LONG).show());
                }
            });
            return;
        }
        super.onActivityResult(requestCode, resultCode, data);
    }

    @Override protected void onResume() { super.onResume(); workspaceLock.foreground(); }
    @Override protected void onPause() { super.onPause(); workspaceLock.background(); }
    @Override protected void onDestroy() {
        super.onDestroy();
        playbackMeter.stop();
        audioLab.stop();
        if (toolsTab != null) toolsTab.release();
        if (catalogTab != null) catalogTab.release();
        ioPool.shutdownNow();
        dialogs.dismissAll();
        wearSync.close();
        workspaceLock.close();
    }
}
