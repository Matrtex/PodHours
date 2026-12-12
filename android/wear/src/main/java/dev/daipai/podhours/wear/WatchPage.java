package dev.daipai.podhours.wear;

import android.content.Context;
import android.graphics.Color;
import android.os.Build;
import android.view.Gravity;
import android.view.WindowInsets;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

/** 摘要和耳机工具共用圆屏边距，保留大字号下的纵向滚动空间。 */
final class WatchPage extends ScrollView {
    final LinearLayout content;

    WatchPage(Context context) {
        super(context);
        setFillViewport(true);
        content = new LinearLayout(context);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setGravity(Gravity.CENTER);
        content.setBackgroundColor(Color.BLACK);
        // 圆屏四侧按内接正方形留白，确保首尾按钮滚到边缘时也能完整显示。
        int roundInset = getResources().getConfiguration().isScreenRound()
                ? (int) Math.ceil(getResources().getDisplayMetrics().widthPixels * (1 - Math.sqrt(0.5)) / 2)
                : 0;
        int sidePadding = Math.max(dp(16), roundInset);
        int verticalPadding = Math.max(dp(12), roundInset);
        content.setPadding(sidePadding, verticalPadding, sidePadding, verticalPadding);
        addView(content);
        if (Build.VERSION.SDK_INT >= 30) {
            setOnApplyWindowInsetsListener((view, insets) -> {
                var bars = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                content.setPadding(Math.max(sidePadding, bars.left), Math.max(verticalPadding, bars.top),
                        Math.max(sidePadding, bars.right), Math.max(verticalPadding, bars.bottom));
                return insets;
            });
        }
    }

    TextView line(String value, int size, int color, int bottom) {
        TextView view = new TextView(getContext());
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        view.setGravity(Gravity.CENTER);
        view.setPadding(0, 0, 0, dp(bottom));
        content.addView(view);
        return view;
    }

    Button button(int text, Runnable action) {
        Button button = new Button(getContext());
        button.setAllCaps(false);
        button.setSingleLine(false);
        button.setEllipsize(null);
        button.setText(text);
        button.setOnClickListener(view -> action.run());
        content.addView(button, new LinearLayout.LayoutParams(-1, -2));
        return button;
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
