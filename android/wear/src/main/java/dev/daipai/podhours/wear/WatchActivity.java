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

public final class WatchActivity extends Activity {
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

    private void render() {
        page.content.removeAllViews();
        page.line(getString(R.string.app_name), 14, 0xFF79DDC5, 4);
        WearSummary summary = WearSummary.read(store.getString(WatchSummaryService.SUMMARY_KEY, null));
        if (summary == null) {
            page.line(getString(R.string.watch_empty), 16, Color.WHITE, 6);
        } else {
            renderSummary(summary);
        }
        page.button(R.string.tools, this::openTools);
        page.button(R.string.lock_settings, workspaceLock::settings);
        if (summary != null) page.button(R.string.watch_clear, this::confirmClear);
    }

    private void renderSummary(WearSummary summary) {
        var box = page.card();
        NumberFormat number = NumberFormat.getIntegerInstance();
        long minutes = summary.seconds / 60;
        page.line(box, minutes == 0 ? getString(R.string.watch_short_duration)
                        : getString(R.string.watch_duration, number.format(minutes / 60), number.format(minutes % 60)),
                21, 0xFF7CE8D3, 4);
        page.line(box, summary.start.equals(summary.end) ? summary.start : getString(R.string.watch_range, summary.start, summary.end),
                12, 0xFF9AA7B8, 8);
        page.line(box, getString(R.string.watch_active_days, number.format(summary.activeDays)), 14, Color.WHITE, 3);
        page.line(box, getString(R.string.watch_sessions, number.format(summary.sessions)), 14, Color.WHITE, 3);
        if (summary.averageDb != null) {
            page.line(box, getString(R.string.watch_average_level, number.format(summary.averageDb)), 14, Color.WHITE, 0);
        }
    }

    private void confirmClear() {
        clearDialog = new AlertDialog.Builder(this)
                .setMessage(R.string.watch_clear_confirm)
                .setPositiveButton(R.string.watch_clear, (dialog, button) -> store.edit()
                        .remove(WatchSummaryService.SUMMARY_KEY).apply())
                .setNegativeButton(android.R.string.cancel, null)
                .show();
    }
}
