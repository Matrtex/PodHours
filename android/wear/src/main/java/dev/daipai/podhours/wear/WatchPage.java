package dev.daipai.podhours.wear;

import android.content.Context;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.view.Gravity;
import android.view.WindowInsets;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

/** 摘要和耳机工具共用圆屏边距，提供统一圆角玻璃视觉容器。 */
final class WatchPage extends ScrollView {
    final LinearLayout content;

    WatchPage(Context context) {
        super(context);
        setFillViewport(true);
        content = new LinearLayout(context);
        content.setOrientation(LinearLayout.VERTICAL);
        content.setGravity(Gravity.CENTER_HORIZONTAL);
        content.setBackgroundColor(0xFF0B0F14);
        // 圆屏四侧按内接正方形留白，确保首尾按钮滚到边缘时也能完整显示。
        int roundInset = getResources().getConfiguration().isScreenRound()
                ? (int) Math.ceil(getResources().getDisplayMetrics().widthPixels * (1 - Math.sqrt(0.5)) / 2)
                : 0;
        int sidePadding = Math.max(dp(16), roundInset);
        int verticalPadding = Math.max(dp(14), roundInset);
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

    LinearLayout card() {
        LinearLayout box = new LinearLayout(getContext());
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER_HORIZONTAL);
        box.setPadding(dp(12), dp(12), dp(12), dp(12));
        box.setBackground(glassSurface(0xCC18222C, 0x2EFFFFFF, 18));
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-1, -2);
        params.bottomMargin = dp(8);
        content.addView(box, params);
        return box;
    }

    TextView line(String value, int size, int color, int bottom) {
        return line(content, value, size, color, bottom);
    }

    TextView line(LinearLayout parent, String value, int size, int color, int bottom) {
        TextView view = new TextView(getContext());
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        view.setGravity(Gravity.CENTER);
        view.setPadding(0, 0, 0, dp(bottom));
        parent.addView(view);
        return view;
    }

    Button button(int text, Runnable action) {
        // 按压状态直接驱动缩放回弹，兼顾触摸与无障碍操作且避免触摸拦截警告。
        Button button = new Button(getContext()) {
            @Override
            public void setPressed(boolean pressed) {
                super.setPressed(pressed);
                float scale = pressed ? 0.95f : 1f;
                animate().scaleX(scale).scaleY(scale).setDuration(pressed ? 90 : 140).start();
            }
        };
        button.setAllCaps(false);
        button.setSingleLine(false);
        button.setEllipsize(null);
        button.setText(text);
        button.setTextSize(14);
        button.setTextColor(Color.WHITE);
        button.setPadding(dp(14), dp(10), dp(14), dp(10));
        button.setMinimumHeight(dp(42));
        button.setBackground(glassSurface(0xD8202C38, 0x38FFFFFF, 22));
        button.setOnClickListener(view -> action.run());
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-1, -2);
        params.topMargin = dp(5);
        content.addView(button, params);
        return button;
    }

    private GradientDrawable glassSurface(int fill, int stroke, int radiusDp) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(fill);
        drawable.setCornerRadius(dp(radiusDp));
        drawable.setStroke(dp(1), stroke);
        return drawable;
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
