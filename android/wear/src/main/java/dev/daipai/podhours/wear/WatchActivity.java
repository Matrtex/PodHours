package dev.daipai.podhours.wear;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.os.Build;
import android.os.Bundle;
import android.view.Gravity;
import android.view.WindowInsets;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import dev.daipai.podhours.WearSummary;
import java.text.NumberFormat;

public final class WatchActivity extends Activity {
    private final SharedPreferences.OnSharedPreferenceChangeListener summaryChanged = (store, key) -> render();
    private SharedPreferences store;
    private LinearLayout content;

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        store = WatchSummaryService.store(this);
        ScrollView scroll = new ScrollView(this);
        scroll.setFillViewport(true);
        content = new LinearLayout(this);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setGravity(Gravity.CENTER_HORIZONTAL | Gravity.CENTER_VERTICAL);
        content.setBackgroundColor(Color.BLACK);
        boolean round = getResources().getConfiguration().isScreenRound();
        int sidePadding = round ? Math.max(dp(16), Math.round(getResources().getDisplayMetrics().widthPixels * 0.14f)) : dp(16);
        int verticalPadding = dp(round ? 32 : 12);
        content.setPadding(sidePadding, verticalPadding, sidePadding, verticalPadding);
        scroll.addView(content);
        if (Build.VERSION.SDK_INT >= 30) {
            scroll.setOnApplyWindowInsetsListener((view, insets) -> {
                var bars = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                content.setPadding(Math.max(sidePadding, bars.left), Math.max(verticalPadding, bars.top),
                        Math.max(sidePadding, bars.right), Math.max(verticalPadding, bars.bottom));
                return insets;
            });
        }
        setContentView(scroll);
    }

    @Override
    protected void onStart() {
        super.onStart();
        store.registerOnSharedPreferenceChangeListener(summaryChanged);
        render();
    }

    @Override
    protected void onStop() {
        store.unregisterOnSharedPreferenceChangeListener(summaryChanged);
        super.onStop();
    }

    private void render() {
        content.removeAllViews();
        line(getString(R.string.app_name), 14, 0xFF79DDC5, 4);
        WearSummary summary = WearSummary.read(store.getString(WatchSummaryService.SUMMARY_KEY, null));
        if (summary == null) {
            line(getString(R.string.watch_empty), 16, Color.WHITE, 0);
            return;
        }
        NumberFormat number = NumberFormat.getIntegerInstance();
        long minutes = summary.seconds / 60;
        line(minutes == 0 ? getString(R.string.watch_short_duration)
                        : getString(R.string.watch_duration, number.format(minutes / 60), number.format(minutes % 60)),
                21, Color.WHITE, 6);
        line(summary.start.equals(summary.end) ? summary.start : getString(R.string.watch_range, summary.start, summary.end),
                12, 0xFFC6D1CC, 8);
        line(getString(R.string.watch_active_days, number.format(summary.activeDays)), 14, Color.WHITE, 3);
        line(getString(R.string.watch_sessions, number.format(summary.sessions)), 14, Color.WHITE, 3);
        if (summary.averageDb != null) {
            line(getString(R.string.watch_average_level, number.format(summary.averageDb)), 14, Color.WHITE, 3);
        }
        Button clear = new Button(this);
        clear.setAllCaps(false);
        clear.setText(R.string.watch_clear);
        clear.setOnClickListener(view -> new AlertDialog.Builder(this)
                .setMessage(R.string.watch_clear_confirm)
                .setPositiveButton(R.string.watch_clear, (dialog, button) -> store.edit()
                        .remove(WatchSummaryService.SUMMARY_KEY).apply())
                .setNegativeButton(android.R.string.cancel, null)
                .show());
        content.addView(clear);
    }

    private void line(String value, int size, int color, int bottom) {
        TextView view = new TextView(this);
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        view.setGravity(Gravity.CENTER);
        view.setPadding(0, 0, 0, dp(bottom));
        content.addView(view);
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
