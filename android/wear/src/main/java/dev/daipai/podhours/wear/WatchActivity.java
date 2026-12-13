package dev.daipai.podhours.wear;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Bundle;
import dev.daipai.podhours.WearSummary;
import dev.daipai.podhours.WorkspaceLock;
import java.text.NumberFormat;
import java.util.Date;

public final class WatchActivity extends Activity {
    private static final String THEME_MODE_KEY = "watch_theme_mode";
    private static final String LEGACY_CHRISTMAS_KEY = "watch_christmas_theme";
    private final SharedPreferences.OnSharedPreferenceChangeListener summaryChanged = (store, key) -> render();
    private SharedPreferences store;
    private WatchPage page;
    private WorkspaceLock workspaceLock;
    private AlertDialog clearDialog;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        store = WatchSummaryService.store(this);
        page = new WatchPage(this);
        workspaceLock = new WorkspaceLock(this, page, R.string.tools, this::openTools, this::dismissClearDialog);
        setContentView(workspaceLock.view());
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

    private void render() {
        String mode = activeThemeMode();
        WatchHolidayHelper.HolidaySpec holiday = WatchHolidayHelper.resolve(mode, new Date());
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
        page.button(R.string.lock_settings, workspaceLock::settings);
        if (summary != null) page.button(R.string.watch_clear, this::confirmClear);
        page.button(R.string.watch_changelog_btn, this::showChangelogInfo);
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
        return "3.1.0";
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
