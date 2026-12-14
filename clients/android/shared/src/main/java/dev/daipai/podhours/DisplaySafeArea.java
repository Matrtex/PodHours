package dev.daipai.podhours;

import android.content.Context;
import android.content.SharedPreferences;
import android.graphics.Insets;
import android.os.Build;
import android.view.DisplayCutout;
import android.view.RoundedCorner;
import android.view.WindowInsets;

/**
 * 采集系统状态栏、刘海 / 挖孔（DisplayCutout）与物理屏 R 角（RoundedCorner），
 * 并叠加用户手动四向与 R 角避让微调，供主应用与轻应用原生布局直接使用。
 */
public final class DisplaySafeArea {
    private static final String PREFS = "podhours_display_insets";

    public static final class Prefs {
        public boolean auto = true;
        public int topDp;
        public int bottomDp;
        public int sideDp;
        public int cornerDp;
    }

    public static final class InsetsPx {
        public final int top;
        public final int right;
        public final int bottom;
        public final int left;
        public final int corner;
        public final boolean cutout;

        public InsetsPx(int top, int right, int bottom, int left, int corner, boolean cutout) {
            this.top = top;
            this.right = right;
            this.bottom = bottom;
            this.left = left;
            this.corner = corner;
            this.cutout = cutout;
        }
    }

    private final Context context;
    private int sysTopPx;
    private int sysRightPx;
    private int sysBottomPx;
    private int sysLeftPx;
    private int sysCornerPx;
    private boolean hasCutout;

    public DisplaySafeArea(Context context) {
        this.context = context.getApplicationContext();
    }

    public static Prefs loadPrefs(Context context) {
        SharedPreferences sp = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        Prefs p = new Prefs();
        p.auto = sp.getBoolean("auto", true);
        p.topDp = sp.getInt("top", 0);
        p.bottomDp = sp.getInt("bottom", 0);
        p.sideDp = sp.getInt("side", 0);
        p.cornerDp = sp.getInt("corner", 0);
        return p;
    }

    public static void savePrefs(Context context, Prefs p) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putBoolean("auto", p.auto)
                .putInt("top", p.topDp)
                .putInt("bottom", p.bottomDp)
                .putInt("side", p.sideDp)
                .putInt("corner", p.cornerDp)
                .apply();
    }

    @SuppressWarnings("deprecation")
    public InsetsPx capture(WindowInsets insets) {
        int maxRadiusPx = 0;
        hasCutout = false;
        if (Build.VERSION.SDK_INT >= 30) {
            Insets safe = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
            sysTopPx = safe.top;
            sysRightPx = safe.right;
            sysBottomPx = safe.bottom;
            sysLeftPx = safe.left;
            hasCutout = insets.getDisplayCutout() != null;
            if (Build.VERSION.SDK_INT >= 31) {
                int[] posList = {
                        RoundedCorner.POSITION_TOP_LEFT, RoundedCorner.POSITION_TOP_RIGHT,
                        RoundedCorner.POSITION_BOTTOM_RIGHT, RoundedCorner.POSITION_BOTTOM_LEFT
                };
                for (int pos : posList) {
                    RoundedCorner rc = insets.getRoundedCorner(pos);
                    if (rc != null) maxRadiusPx = Math.max(maxRadiusPx, rc.getRadius());
                }
            }
        } else {
            sysLeftPx = insets.getSystemWindowInsetLeft();
            sysTopPx = insets.getSystemWindowInsetTop();
            sysRightPx = insets.getSystemWindowInsetRight();
            sysBottomPx = insets.getSystemWindowInsetBottom();
            if (Build.VERSION.SDK_INT >= 28 && insets.getDisplayCutout() != null) {
                DisplayCutout dc = insets.getDisplayCutout();
                hasCutout = true;
                sysLeftPx = Math.max(sysLeftPx, dc.getSafeInsetLeft());
                sysTopPx = Math.max(sysTopPx, dc.getSafeInsetTop());
                sysRightPx = Math.max(sysRightPx, dc.getSafeInsetRight());
                sysBottomPx = Math.max(sysBottomPx, dc.getSafeInsetBottom());
            }
        }
        // R * (1 - 1/sqrt(2)) 估算四角物理圆角安全避让补偿
        sysCornerPx = Math.round(maxRadiusPx * 0.293f);
        return resolve();
    }

    public InsetsPx resolve() {
        Prefs p = loadPrefs(context);
        float d = Math.max(1f, context.getResources().getDisplayMetrics().density);
        int extraTop = Math.round(p.topDp * d);
        int extraBottom = Math.round(p.bottomDp * d);
        int extraSide = Math.round(p.sideDp * d);
        int extraCorner = Math.round(p.cornerDp * d);

        int corner = (p.auto ? sysCornerPx : 0) + extraCorner;
        int cornerPad = Math.round(corner * 0.45f);
        int top = Math.max(0, (p.auto ? sysTopPx : Math.round(24 * d)) + extraTop);
        int bottom = Math.max(0, (p.auto ? sysBottomPx : 0) + extraBottom);
        int left = Math.max(0, (p.auto ? sysLeftPx : 0) + extraSide + cornerPad);
        int right = Math.max(0, (p.auto ? sysRightPx : 0) + extraSide + cornerPad);
        return new InsetsPx(top, right, bottom, left, corner, hasCutout);
    }

    public String describe(InsetsPx px) {
        float d = Math.max(1f, context.getResources().getDisplayMetrics().density);
        int t = Math.round(px.top / d);
        int b = Math.round(px.bottom / d);
        int s = Math.round(Math.max(px.left, px.right) / d);
        int c = Math.round(px.corner / d);
        return (px.cutout ? "已探测异形屏挖孔 · " : "Android 原生安全区 · ")
                + "上 " + t + " / 下 " + b + " / 侧 " + s + " / R角 " + c + " dp";
    }
}
