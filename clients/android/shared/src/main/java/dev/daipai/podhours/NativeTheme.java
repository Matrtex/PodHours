package dev.daipai.podhours;

import android.app.Activity;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.view.Display;
import android.view.Window;
import android.view.WindowManager;
import java.util.Calendar;

/**
 * Android 纯原生液态玻璃视觉体系：支持深浅主题、15 大全球节日自动触发与高刷新率控制。
 */
public final class NativeTheme {
    private static final String PREFS = "podhours_native_prefs";
    private static final String KEY_THEME = "theme_choice";
    private static final String KEY_AUTO_HOLIDAY = "auto_holiday";
    private static final String KEY_REFRESH_HZ = "refresh_hz";
    private static final String KEY_GLASS_TRANSPARENCY = "glass_transparency";
    public static final int DEFAULT_GLASS_TRANSPARENCY = 55;

    public static final String[][] THEME_OPTIONS = {
            { "system", "跟随系统" },
            { "dark", "石墨深黑" },
            { "light", "极光浅白" },
            { "ocean", "深海蓝" },
            { "christmas", "圣诞夜" },
            { "spring", "农历春节" },
            { "sakurafest", "樱花花见季" },
            { "midautumn", "中秋星夜" },
            { "halloween", "万圣夜" },
            { "newyear", "元旦跨年" }
    };

    public final String id;
    public final boolean dark;
    public final int background;
    public final int surface;
    public final int surfaceStrong;
    public final int stroke;
    public final int text;
    public final int muted;
    public final int accent;
    public final int accentInk;
    public final int warn;
    public final int danger;
    public final int navBar;

    private NativeTheme(String id, boolean dark, int bg, int surface, int strong, int stroke,
                        int text, int muted, int accent, int ink, int navBar) {
        this.id = id;
        this.dark = dark;
        this.background = bg;
        this.surface = surface;
        this.surfaceStrong = strong;
        this.stroke = stroke;
        this.text = text;
        this.muted = muted;
        this.accent = accent;
        this.accentInk = ink;
        this.warn = 0xFFF5C26B;
        this.danger = 0xFFFF7A7A;
        this.navBar = navBar;
    }

    public static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    public static String savedTheme(Context context) {
        return prefs(context).getString(KEY_THEME, "system");
    }

    public static void saveTheme(Context context, String id) {
        prefs(context).edit().putString(KEY_THEME, id).apply();
    }

    public static boolean autoHolidayEnabled(Context context) {
        return prefs(context).getBoolean(KEY_AUTO_HOLIDAY, true);
    }

    public static void setAutoHoliday(Context context, boolean enabled) {
        prefs(context).edit().putBoolean(KEY_AUTO_HOLIDAY, enabled).apply();
    }

    /** 高刷设置：0 表示自动匹配屏幕最高刷新率，或指定 60 / 90 / 120 Hz。 */
    public static int savedRefreshHz(Context context) {
        return prefs(context).getInt(KEY_REFRESH_HZ, 0);
    }

    public static void saveRefreshHz(Context context, int hz) {
        prefs(context).edit().putInt(KEY_REFRESH_HZ, hz).apply();
    }

    /** 液态玻璃通透度（0 = 凝实，55 = 均衡默认，100 = 晶莹通透）。 */
    public static int savedGlassTransparency(Context context) {
        int val = prefs(context).getInt(KEY_GLASS_TRANSPARENCY, DEFAULT_GLASS_TRANSPARENCY);
        return Math.max(0, Math.min(100, val));
    }

    public static void saveGlassTransparency(Context context, int pct) {
        int clamped = Math.max(0, Math.min(100, pct));
        prefs(context).edit().putInt(KEY_GLASS_TRANSPARENCY, clamped).apply();
    }

    private static int withAlpha(int argb, int alpha) {
        return (Math.max(0, Math.min(255, alpha)) << 24) | (argb & 0x00FFFFFF);
    }

    private static int blendChannel(int solidAlpha, int baseAlpha, int clearAlpha, int pct) {
        if (pct <= DEFAULT_GLASS_TRANSPARENCY) {
            float t = pct / (float) DEFAULT_GLASS_TRANSPARENCY;
            return Math.round(solidAlpha + (baseAlpha - solidAlpha) * t);
        }
        float t = (pct - DEFAULT_GLASS_TRANSPARENCY) / (float) (100 - DEFAULT_GLASS_TRANSPARENCY);
        return Math.round(baseAlpha + (clearAlpha - baseAlpha) * t);
    }

    /** 依据主底色与强调色合成柔和氛围底色，使通透玻璃卡片呈现分层光感。 */
    public static GradientDrawable ambientBackdrop(NativeTheme t) {
        int rBg = Color.red(t.background);
        int gBg = Color.green(t.background);
        int bBg = Color.blue(t.background);
        int rAc = Color.red(t.accent);
        int gAc = Color.green(t.accent);
        int bAc = Color.blue(t.accent);
        float mix = t.dark ? 0.16f : 0.12f;
        int glow = Color.rgb(
                Math.round(rBg + (rAc - rBg) * mix),
                Math.round(gBg + (gAc - gBg) * mix),
                Math.round(bBg + (bAc - bBg) * mix));
        return new GradientDrawable(GradientDrawable.Orientation.TL_BR, new int[] { glow, t.background, t.background });
    }

    /** 刷新率与应用前窗口属性准备（须在 setContentView 前调用；绝不在 DecorView 未创建前调用 getInsetsController）。 */
    public static void prepareWindow(Activity activity) {
        if (activity == null) return;
        applyRefreshRate(activity);
        Window window = activity.getWindow();
        if (window == null) return;
        try {
            if (Build.VERSION.SDK_INT >= 30) {
                window.setDecorFitsSystemWindows(false);
                WindowManager.LayoutParams lp = window.getAttributes();
                if (lp != null) {
                    lp.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS;
                    window.setAttributes(lp);
                }
            } else if (Build.VERSION.SDK_INT >= 28) {
                WindowManager.LayoutParams lp = window.getAttributes();
                if (lp != null) {
                    lp.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
                    window.setAttributes(lp);
                }
            }
            if (Build.VERSION.SDK_INT < 35) {
                window.setStatusBarColor(Color.TRANSPARENT);
                window.setNavigationBarColor(Color.TRANSPARENT);
            }
        } catch (RuntimeException ignored) {
            // 兼容部分定制 ROM 在窗口未完成挂载前限制修改窗口属性
        }
    }

    /** 应用状态栏与导航栏亮暗外观及 Edge-to-Edge 标志（须在 setContentView 之后调用，确保 DecorView 已就绪）。 */
    @SuppressWarnings("deprecation")
    public static void applySystemBarsAppearance(Activity activity, NativeTheme theme) {
        if (activity == null || theme == null) return;
        Window window = activity.getWindow();
        if (window == null) return;
        try {
            android.view.View decor = window.getDecorView();
            if (decor == null) return;
            if (Build.VERSION.SDK_INT >= 30) {
                android.view.WindowInsetsController ctrl = decor.getWindowInsetsController();
                if (ctrl == null) ctrl = window.getInsetsController();
                if (ctrl != null) {
                    int mask = android.view.WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS
                            | android.view.WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS;
                    ctrl.setSystemBarsAppearance(theme.dark ? 0 : mask, mask);
                }
                return;
            }
            int flags = android.view.View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                    | android.view.View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                    | android.view.View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION;
            if (!theme.dark) {
                if (Build.VERSION.SDK_INT >= 23) flags |= android.view.View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
                if (Build.VERSION.SDK_INT >= 26) flags |= android.view.View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
            }
            decor.setSystemUiVisibility(flags);
        } catch (RuntimeException ignored) {
            // 部分国产 ROM 在多窗或投屏态可能限制系统栏控制器访问
        }
    }

    public static void applyRefreshRate(Activity activity) {
        if (activity == null || Build.VERSION.SDK_INT < 23) return;
        Window window = activity.getWindow();
        if (window == null) return;
        int targetHz = savedRefreshHz(activity);
        try {
            WindowManager.LayoutParams lp = window.getAttributes();
            if (lp == null) return;
            Display display = Build.VERSION.SDK_INT >= 30
                    ? activity.getDisplay()
                    : activity.getWindowManager().getDefaultDisplay();
            if (display == null) return;

            Display.Mode[] modes = display.getSupportedModes();
            Display.Mode current = display.getMode();
            if (modes == null || modes.length == 0 || current == null) return;
            Display.Mode best = current;
            float desired = targetHz > 0 ? targetHz : 240f;
            float bestDiff = Float.MAX_VALUE;
            for (Display.Mode m : modes) {
                if (m == null) continue;
                if (m.getPhysicalWidth() != current.getPhysicalWidth()
                        || m.getPhysicalHeight() != current.getPhysicalHeight()) continue;
                float rate = m.getRefreshRate();
                if (targetHz == 0) {
                    if (rate > best.getRefreshRate()) best = m;
                } else {
                    float diff = Math.abs(rate - desired);
                    if (diff < bestDiff) {
                        bestDiff = diff;
                        best = m;
                    }
                }
            }
            if (best == null) return;
            lp.preferredDisplayModeId = best.getModeId();
            lp.preferredRefreshRate = best.getRefreshRate();
            window.setAttributes(lp);
        } catch (RuntimeException ignored) {
            // 虚拟屏、折叠屏切换或未完整附着窗口时忽略刷新率提示，避免冷启动崩溃
        }
    }

    public static String detectTodayHoliday() {
        Calendar cal = Calendar.getInstance();
        int m = cal.get(Calendar.MONTH) + 1;
        int d = cal.get(Calendar.DAY_OF_MONTH);
        if (m == 12 && d >= 20 && d <= 26) return "christmas";
        if ((m == 12 && d >= 30) || (m == 1 && d <= 3)) return "newyear";
        if (m == 2 && d >= 13 && d <= 15) return "valentine";
        if (m == 3 && d >= 25 || (m == 4 && d <= 10)) return "sakurafest";
        if (m == 10 && d >= 28 && d <= 31) return "halloween";
        return null;
    }

    public static NativeTheme resolve(Context context) {
        String choice = savedTheme(context);
        if ("system".equals(choice) && autoHolidayEnabled(context)) {
            String holiday = detectTodayHoliday();
            if (holiday != null) choice = holiday;
        }
        boolean sysDark = (context.getResources().getConfiguration().uiMode
                & Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES;
        NativeTheme base = resolveBase(choice, sysDark);
        int pct = savedGlassTransparency(context);
        if (pct == DEFAULT_GLASS_TRANSPARENCY) return base;
        int surfaceA = blendChannel(base.dark ? 0xF8 : 0xFC, Color.alpha(base.surface), base.dark ? 0x90 : 0xB0, pct);
        int strongA = blendChannel(base.dark ? 0xFA : 0xFE, Color.alpha(base.surfaceStrong), base.dark ? 0xA6 : 0xC4, pct);
        int navA = blendChannel(base.dark ? 0xFA : 0xFD, Color.alpha(base.navBar), base.dark ? 0xC4 : 0xD6, pct);
        int strokeA = blendChannel(Color.alpha(base.stroke), Color.alpha(base.stroke), Math.min(255, Color.alpha(base.stroke) + 34), pct);
        return new NativeTheme(base.id, base.dark, base.background,
                withAlpha(base.surface, surfaceA),
                withAlpha(base.surfaceStrong, strongA),
                withAlpha(base.stroke, strokeA),
                base.text, base.muted, base.accent, base.accentInk,
                withAlpha(base.navBar, navA));
    }

    private static NativeTheme resolveBase(String choice, boolean sysDark) {

        if ("light".equals(choice) || ("system".equals(choice) && !sysDark)) {
            return new NativeTheme("light", false,
                    0xFFEEF3F6, 0xE8FFFFFF, 0xFFF5F8FA, 0x220E282A,
                    0xFF101F22, 0xFF52666E, 0xFF0A8A76, 0xFFFFFFFF, 0xF0F7FAFC);
        }
        if ("christmas".equals(choice)) {
            return new NativeTheme(choice, true,
                    0xFF091610, 0xE00E2419, 0xEC163626, 0x55F7C96E,
                    0xFFFAF9F5, 0xFF9DB5A9, 0xFFF7C96E, 0xFF1F1400, 0xF00B1C14);
        }
        if ("spring".equals(choice)) {
            return new NativeTheme(choice, true,
                    0xFF1B0709, 0xE02A0C10, 0xEC3B1217, 0x55F7C96E,
                    0xFFFAF6F0, 0xFFCBA6A9, 0xFFF7C96E, 0xFF28080A, 0xF022090C);
        }
        if ("sakurafest".equals(choice)) {
            return new NativeTheme(choice, true,
                    0xFF1A0F18, 0xE0271724, 0xEC362032, 0x55FBCFE8,
                    0xFFFDF2F8, 0xFFC5A3BA, 0xFFF9A8D4, 0xFF2A0C1E, 0xF021121E);
        }
        if ("ocean".equals(choice)) {
            return new NativeTheme(choice, true,
                    0xFF07131E, 0xE00F2233, 0xEC163047, 0x337DD3FC,
                    0xFFEFF6FF, 0xFF8CA9C4, 0xFF38BDF8, 0xFF042235, 0xF00B1A28);
        }
        if ("halloween".equals(choice)) {
            return new NativeTheme(choice, true,
                    0xFF140B19, 0xE0211229, 0xEC2E1938, 0x55FB923C,
                    0xFFFAF5FF, 0xFFB8A3C7, 0xFFFB923C, 0xFF271100, 0xF0190E20);
        }
        if ("midautumn".equals(choice) || "newyear".equals(choice)) {
            return new NativeTheme(choice, true,
                    0xFF0B1120, 0xE0141D33, 0xEC1D2947, 0x55FDE047,
                    0xFFF8FAFC, 0xFF94A3B8, 0xFFFCD34D, 0xFF1F1600, 0xF00E1529);
        }
        return new NativeTheme("dark", true,
                0xFF0B0F14, 0xE0151B23, 0xEC1E2631, 0x24FFFFFF,
                0xFFEEF2F6, 0xFF8B95A5, 0xFF7CE8D3, 0xFF062A24, 0xF210151C);
    }

    public static int dp(Context context, int value) {
        return Math.round(value * context.getResources().getDisplayMetrics().density);
    }

    public static GradientDrawable cardDrawable(Context context, NativeTheme t, int radiusDp) {
        GradientDrawable d = new GradientDrawable();
        d.setColor(t.surface);
        d.setCornerRadius(dp(context, radiusDp));
        d.setStroke(dp(context, 1), t.stroke);
        return d;
    }

    public static GradientDrawable pillDrawable(Context context, int fill, int stroke) {
        GradientDrawable d = new GradientDrawable();
        d.setColor(fill);
        d.setCornerRadius(dp(context, 999));
        if (stroke != Color.TRANSPARENT) d.setStroke(dp(context, 1), stroke);
        return d;
    }
}
