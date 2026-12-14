package dev.daipai.podhours.wear;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Bundle;
import android.widget.Toast;
import dev.daipai.podhours.PrivacyPolicyContent;
import dev.daipai.podhours.ReleaseHistoryClient;
import dev.daipai.podhours.WearSummary;
import dev.daipai.podhours.WorkspaceLock;
import java.text.NumberFormat;
import java.util.Date;
import java.util.Locale;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class WatchActivity extends Activity {
    private static final String THEME_MODE_KEY = "watch_theme_mode";
    private static final String GLASS_MODE_KEY = "watch_glass_mode";
    private static final String LEGACY_CHRISTMAS_KEY = "watch_christmas_theme";
    private final SharedPreferences.OnSharedPreferenceChangeListener summaryChanged = (store, key) -> render();
    private SharedPreferences store;
    private WatchPage page;
    private WorkspaceLock workspaceLock;
    private AlertDialog clearDialog;
    private final ExecutorService updateWorker = Executors.newSingleThreadExecutor();
    private boolean checkingUpdates;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        store = WatchSummaryService.store(this);
        page = new WatchPage(this);
        workspaceLock = new WorkspaceLock(this, page, R.string.tools, this::openTools, this::dismissClearDialog);
        setContentView(workspaceLock.view());
        if (ReleaseHistoryClient.autoCheckEnabled(this)) {
            checkUpdates(false);
        }
    }

    @Override
    protected void onStart() {
        super.onStart();
        store.registerOnSharedPreferenceChangeListener(summaryChanged);
        render();
    }

    @Override
    protected void onStop() {
        workspaceLock.background();
        dismissClearDialog();
        store.unregisterOnSharedPreferenceChangeListener(summaryChanged);
        super.onStop();
    }

    @Override protected void onResume() {
        super.onResume();
        workspaceLock.foreground();
    }

    @Override protected void onDestroy() {
        updateWorker.shutdownNow();
        workspaceLock.close();
        super.onDestroy();
    }

    @Override protected void onActivityResult(int request, int result, Intent data) {
        super.onActivityResult(request, result, data);
        workspaceLock.receiveCredential(request, result);
    }

    private void openTools() {
        startActivity(new Intent(this, HeadphoneToolsActivity.class));
    }

    private void dismissClearDialog() {
        if (clearDialog != null) {
            clearDialog.dismiss();
            clearDialog = null;
        }
    }

    private String activeThemeMode() {
        String mode = store.getString(THEME_MODE_KEY, null);
        if (mode == null) {
            mode = store.getBoolean(LEGACY_CHRISTMAS_KEY, false) ? "christmas" : "auto";
        }
        return mode;
    }

    private String activeGlassMode() {
        return store.getString(GLASS_MODE_KEY, "balanced");
    }

    private int activeGlassPct(String glassMode) {
        if ("frosted".equals(glassMode)) return 15;
        if ("clear".equals(glassMode)) return 88;
        return 55;
    }

    private String glassLabel(String glassMode) {
        if ("frosted".equals(glassMode)) return "玻璃通透：凝实";
        if ("clear".equals(glassMode)) return "玻璃通透：通透";
        return "玻璃通透：均衡";
    }

    private void cycleGlassMode() {
        String cur = activeGlassMode();
        String next = "balanced".equals(cur) ? "clear" : ("clear".equals(cur) ? "frosted" : "balanced");
        store.edit().putString(GLASS_MODE_KEY, next).apply();
        render();
    }

    private void render() {
        String mode = activeThemeMode();
        String glassMode = activeGlassMode();
        WatchHolidayHelper.HolidaySpec holiday = WatchHolidayHelper.resolve(mode, new Date());
        page.setGlassOpacity(activeGlassPct(glassMode));
        page.setHoliday(holiday);
        page.content.removeAllViews();
        page.heading(getString(R.string.app_name), 14, holiday != null ? holiday.headingColor : 0xFF79DDC5, 4);
        if (holiday != null) {
            page.ornamentBanner(holiday);
        }
        WearSummary summary = WearSummary.read(store.getString(WatchSummaryService.SUMMARY_KEY, null));
        if (summary == null) {
            page.line(getString(R.string.watch_empty), 16, Color.WHITE, 6);
        } else {
            renderSummary(summary, holiday);
        }
        page.button(R.string.tools, this::openTools);
        int themeBtnLabel = "christmas".equals(mode)
                ? R.string.watch_theme_christmas
                : ("default".equals(mode) ? R.string.watch_theme_default : R.string.watch_theme_auto);
        page.button(themeBtnLabel, this::cycleTheme);
        page.button(glassLabel(glassMode), this::cycleGlassMode);
        page.button(R.string.lock_settings, workspaceLock::settings);
        if (summary != null) page.button(R.string.watch_clear, this::confirmClear);
        page.button(R.string.watch_changelog_btn, this::showChangelogInfo);
        page.button(checkingUpdates ? "正在检查更新…" : "检查更新 (v" + installedVersion() + ")", () -> checkUpdates(true));
        boolean autoUpd = ReleaseHistoryClient.autoCheckEnabled(this);
        page.button(autoUpd ? "进入自动检查更新：开" : "进入自动检查更新：关", () -> {
            ReleaseHistoryClient.setAutoCheckEnabled(this, !autoUpd);
            render();
        });
        page.button("隐私声明", () -> {
            dismissClearDialog();
            clearDialog = PrivacyPolicyContent.showDialog(this, true);
        });
        page.button(R.string.watch_feedback_btn, this::showFeedbackInfo);
    }

    private void cycleTheme() {
        String current = activeThemeMode();
        String next = "auto".equals(current) ? "christmas" : ("christmas".equals(current) ? "default" : "auto");
        store.edit().putString(THEME_MODE_KEY, next).apply();
        render();
    }

    private void renderSummary(WearSummary summary, WatchHolidayHelper.HolidaySpec holiday) {
        var box = page.card();
        NumberFormat number = NumberFormat.getIntegerInstance();
        long minutes = summary.seconds / 60;
        page.line(box, minutes == 0 ? getString(R.string.watch_short_duration)
                        : getString(R.string.watch_duration, number.format(minutes / 60), number.format(minutes % 60)),
                21, holiday != null ? holiday.primaryColor : 0xFF7CE8D3, 4);
        page.line(box, summary.start.equals(summary.end) ? summary.start : getString(R.string.watch_range, summary.start, summary.end),
                12, 0xFF9AA7B8, 8);
        page.line(box, getString(R.string.watch_active_days, number.format(summary.activeDays)), 14, Color.WHITE, 3);
        page.line(box, getString(R.string.watch_sessions, number.format(summary.sessions)), 14, Color.WHITE, 3);
        if (summary.averageDb != null) {
            page.line(box, getString(R.string.watch_average_level, number.format(summary.averageDb)), 14, Color.WHITE, 0);
        }
    }

    private String installedVersion() {
        try {
            String pkgVer = getPackageManager().getPackageInfo(getPackageName(), 0).versionName;
            if (pkgVer != null && !pkgVer.isEmpty()) return pkgVer;
        } catch (Exception ignored) {
            // 忽略版本读取异常。
        }
        return "3.2.0";
    }

    private void checkUpdates(boolean userInitiated) {
        if (checkingUpdates) return;
        checkingUpdates = true;
        if (userInitiated) render();
        String installed = installedVersion();
        boolean prefersZh = Locale.getDefault().getLanguage().startsWith("zh");
        updateWorker.execute(() -> {
            ReleaseHistoryClient.UpdateCheck res = ReleaseHistoryClient.checkForUpdates(installed, prefersZh, userInitiated);
            runOnUiThread(() -> {
                checkingUpdates = false;
                if (isFinishing()) return;
                if (userInitiated) render();
                if (res.status == ReleaseHistoryClient.UpdateCheck.STATUS_AVAILABLE && res.latest != null) {
                    if (!userInitiated && ReleaseHistoryClient.isVersionDismissed(this, res.latest.version)) return;
                    dismissClearDialog();
                    AlertDialog.Builder dlg = new AlertDialog.Builder(this)
                            .setTitle("发现新版本 v" + res.latest.version)
                            .setMessage("当前 v" + installed + " → 最新 v" + res.latest.version
                                    + "\n请在手机端或 GitHub Releases 更新。\n\n" + res.latest.bullets)
                            .setPositiveButton(android.R.string.ok, null);
                    if (!userInitiated) {
                        dlg.setNegativeButton("忽略此版本", (d, w) -> ReleaseHistoryClient.dismissVersion(this, res.latest.version));
                    }
                    clearDialog = dlg.show();
                } else if (userInitiated) {
                    Toast.makeText(this,
                            res.status == ReleaseHistoryClient.UpdateCheck.STATUS_UP_TO_DATE
                                    ? "当前 v" + installed + " 已是最新版本"
                                    : "未能联网检查更新，请稍后重试",
                            Toast.LENGTH_SHORT).show();
                }
            });
        });
    }

    private void showChangelogInfo() {
        dismissClearDialog();
        clearDialog = new AlertDialog.Builder(this)
                .setTitle(R.string.watch_changelog_btn)
                .setMessage(getString(R.string.watch_changelog_body, installedVersion()))
                .setPositiveButton(android.R.string.ok, null)
                .show();
    }

    private void showFeedbackInfo() {
        dismissClearDialog();
        clearDialog = new AlertDialog.Builder(this)
                .setTitle(R.string.watch_feedback_btn)
                .setMessage(getString(R.string.watch_feedback_body, installedVersion()))
                .setPositiveButton(android.R.string.ok, null)
                .show();
    }

    private void confirmClear() {
        dismissClearDialog();
        clearDialog = new AlertDialog.Builder(this)
                .setMessage(R.string.watch_clear_confirm)
                .setPositiveButton(R.string.watch_clear, (dialog, button) -> store.edit()
                        .remove(WatchSummaryService.SUMMARY_KEY).apply())
                .setNegativeButton(android.R.string.cancel, null)
                .show();
    }
}
