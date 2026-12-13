package dev.daipai.podhours.wear;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.icu.util.Calendar;
import android.icu.util.ChineseCalendar;
import android.icu.util.IslamicCalendar;
import android.icu.util.ULocale;
import android.view.View;
import java.util.Date;
import java.util.Map;

/**
 * Wear OS 端全球 15 大节日离线历法识别、差异化配色方案与手绘矢量装饰视图（含圣诞树）。
 */
final class WatchHolidayHelper {
    private WatchHolidayHelper() {}

    static final class HolidaySpec {
        final String id;
        final int titleRes;
        final int[] bgGradient;
        final int cardFill;
        final int cardStroke;
        final int btnFill;
        final int btnStroke;
        final int headingColor;
        final int primaryColor;
        final int secondaryColor;
        final int badgeKind;

        HolidaySpec(String id, int titleRes, int[] bgGradient, int cardFill, int cardStroke,
                    int btnFill, int btnStroke, int headingColor, int primaryColor, int secondaryColor, int badgeKind) {
            this.id = id;
            this.titleRes = titleRes;
            this.bgGradient = bgGradient;
            this.cardFill = cardFill;
            this.cardStroke = cardStroke;
            this.btnFill = btnFill;
            this.btnStroke = btnStroke;
            this.headingColor = headingColor;
            this.primaryColor = primaryColor;
            this.secondaryColor = secondaryColor;
            this.badgeKind = badgeKind;
        }
    }

    private static final int KIND_TREE = 1;
    private static final int KIND_SPARK = 2;
    private static final int KIND_LANTERN = 3;
    private static final int KIND_HEART = 4;
    private static final int KIND_LEAF = 5;
    private static final int KIND_MOON = 6;
    private static final int KIND_NOTE = 7;

    static final Map<String, HolidaySpec> SPECS = Map.ofEntries(
            Map.entry("christmas", new HolidaySpec(
                    "christmas", R.string.watch_holiday_christmas,
                    new int[]{0xFF071A10, 0xFF0B1812, 0xFF280910},
                    0xD60F281C, 0x77F7C96E, 0xDC142D20, 0x66EF4B57,
                    0xFFEF4B57, 0xFFF7C96E, 0xFF4ADE80, KIND_TREE)),
            Map.entry("newyear", new HolidaySpec(
                    "newyear", R.string.watch_holiday_newyear,
                    new int[]{0xFF0A0D1C, 0xFF141229, 0xFF221432},
                    0xCC161830, 0x66F7C96E, 0xD81D203C, 0x55A5B4FC,
                    0xFFF7C96E, 0xFFFDE047, 0xFFA5B4FC, KIND_SPARK)),
            Map.entry("orthodox", new HolidaySpec(
                    "orthodox", R.string.watch_holiday_orthodox,
                    new int[]{0xFF091628, 0xFF0D1E34, 0xFF10182E},
                    0xCC112339, 0x667DD3FC, 0xD8172E49, 0x55F4C86C,
                    0xFF7DD3FC, 0xFFF4C86C, 0xFFBAE6FD, KIND_SPARK)),
            Map.entry("spring", new HolidaySpec(
                    "spring", R.string.watch_holiday_spring,
                    new int[]{0xFF1E0407, 0xFF28070B, 0xFF1A0904},
                    0xD62A0B0F, 0x77F7C96E, 0xDC350E13, 0x66F87171,
                    0xFFF87171, 0xFFF7C96E, 0xFFFB923C, KIND_LANTERN)),
            Map.entry("valentine", new HolidaySpec(
                    "valentine", R.string.watch_holiday_valentine,
                    new int[]{0xFF1D0714, 0xFF240919, 0xFF160714},
                    0xCC290D1D, 0x66F9A8D4, 0xD8341225, 0x55F472B6,
                    0xFFF472B6, 0xFFFBCFE8, 0xFFF9A8D4, KIND_HEART)),
            Map.entry("lantern", new HolidaySpec(
                    "lantern", R.string.watch_holiday_lantern,
                    new int[]{0xFF1E0A05, 0xFF261009, 0xFF1C060C},
                    0xCC2A130C, 0x66FDBA74, 0xD8351911, 0x55FB7185,
                    0xFFFDBA74, 0xFFFDE047, 0xFFFB7185, KIND_LANTERN)),
            Map.entry("stpatrick", new HolidaySpec(
                    "stpatrick", R.string.watch_holiday_stpatrick,
                    new int[]{0xFF04190E, 0xFF082414, 0xFF061B12},
                    0xCC0D2C1B, 0x6634D399, 0xD8123923, 0x55FACC15,
                    0xFF34D399, 0xFFFDE047, 0xFF6EE7B7, KIND_LEAF)),
            Map.entry("sakurafest", new HolidaySpec(
                    "sakurafest", R.string.watch_holiday_sakurafest,
                    new int[]{0xFF1B0E18, 0xFF251221, 0xFF170B16},
                    0xCC2A1525, 0x66FBCFE8, 0xD8351B2E, 0x55F472B6,
                    0xFFFBCFE8, 0xFFF9A8D4, 0xFFF472B6, KIND_LEAF)),
            Map.entry("easter", new HolidaySpec(
                    "easter", R.string.watch_holiday_easter,
                    new int[]{0xFF131124, 0xFF181830, 0xFF0E1D22},
                    0xCC1C1B33, 0x666EE7B7, 0xD8242442, 0x55A78BFA,
                    0xFFA78BFA, 0xFF6EE7B7, 0xFF38BDF8, KIND_LEAF)),
            Map.entry("musicday", new HolidaySpec(
                    "musicday", R.string.watch_holiday_musicday,
                    new int[]{0xFF090E26, 0xFF150E2E, 0xFF1F0A28},
                    0xCC141A3B, 0x6660A5FA, 0xD81C214A, 0x55E879F9,
                    0xFF60A5FA, 0xFFE879F9, 0xFF38BDF8, KIND_NOTE)),
            Map.entry("duanwu", new HolidaySpec(
                    "duanwu", R.string.watch_holiday_duanwu,
                    new int[]{0xFF041717, 0xFF08211E, 0xFF051815},
                    0xCC0B2725, 0x662DD4BF, 0xD810332F, 0x5586EFAC,
                    0xFF2DD4BF, 0xFFA7F3D0, 0xFF86EFAC, KIND_LEAF)),
            Map.entry("midautumn", new HolidaySpec(
                    "midautumn", R.string.watch_holiday_midautumn,
                    new int[]{0xFF071024, 0xFF0E1730, 0xFF14142E},
                    0xCC121B36, 0x66FCD34D, 0xD8192445, 0x55BAE6FD,
                    0xFFFCD34D, 0xFFFDE68A, 0xFFBAE6FD, KIND_MOON)),
            Map.entry("halloween", new HolidaySpec(
                    "halloween", R.string.watch_holiday_halloween,
                    new int[]{0xFF14091A, 0xFF1E0B1A, 0xFF240E05},
                    0xCC211126, 0x66FB923C, 0xD82B162C, 0x55C084FC,
                    0xFFFB923C, 0xFFFDBA74, 0xFFC084FC, KIND_MOON)),
            Map.entry("thanksgiving", new HolidaySpec(
                    "thanksgiving", R.string.watch_holiday_thanksgiving,
                    new int[]{0xFF1C0E06, 0xFF261308, 0xFF1B1005},
                    0xCC2B160B, 0x66FBBF24, 0xD8361C0E, 0x55FB923C,
                    0xFFFBBF24, 0xFFFB923C, 0xFFFDE68A, KIND_LEAF)),
            Map.entry("eid", new HolidaySpec(
                    "eid", R.string.watch_holiday_eid,
                    new int[]{0xFF041913, 0xFF08241A, 0xFF0B1F1B},
                    0xCC0D291F, 0x66FDE047, 0xD8123629, 0x556EE7B7,
                    0xFFFDE047, 0xFF6EE7B7, 0xFFFACC15, KIND_MOON))
    );

    static HolidaySpec resolve(String mode, Date date) {
        if ("default".equals(mode)) return null;
        if (mode != null && !"auto".equals(mode) && !"follow".equals(mode)) {
            HolidaySpec forced = SPECS.get(mode);
            if (forced != null) return forced;
        }
        String detected = detectHolidayId(date);
        return detected != null ? SPECS.get(detected) : null;
    }

    static String detectHolidayId(Date date) {
        java.util.Calendar cal = java.util.Calendar.getInstance();
        cal.setTime(date);
        int year = cal.get(java.util.Calendar.YEAR);
        int month = cal.get(java.util.Calendar.MONTH) + 1;
        int day = cal.get(java.util.Calendar.DAY_OF_MONTH);

        if (month == 12 && day >= 24 && day <= 26) return "christmas";
        if ((month == 12 && day == 31) || (month == 1 && day <= 2)) return "newyear";
        if (month == 1 && (day == 6 || day == 7)) return "orthodox";
        if (month == 2 && day == 14) return "valentine";
        if (month == 3 && day == 17) return "stpatrick";
        if ((month == 3 && day >= 25) || (month == 4 && day <= 8)) return "sakurafest";
        if (month == 6 && day == 21) return "musicday";
        if (month == 10 && day == 31) return "halloween";
        if (month == 11 && cal.get(java.util.Calendar.DAY_OF_WEEK) == java.util.Calendar.THURSDAY
                && cal.get(java.util.Calendar.DAY_OF_WEEK_IN_MONTH) == 4) {
            return "thanksgiving";
        }

        // Meeus 格里历复活节推算（前后 1 天点亮）
        int a = year % 19, b = year / 100, c = year % 100;
        int d = b / 4, e = b % 4, f = (b + 8) / 25, g = (b - f + 1) / 3;
        int h = (19 * a + b - d - g + 15) % 30;
        int i = c / 4, k = c % 4;
        int l = (32 + 2 * e + 2 * i - h - k) % 7;
        int m = (a + 11 * h + 22 * l) / 451;
        int eMonth = (h + l - 7 * m + 114) / 31;
        int eDay = ((h + l - 7 * m + 114) % 31) + 1;
        if (month == eMonth && Math.abs(day - eDay) <= 1) return "easter";

        // 农历节日（Android ICU ChineseCalendar）
        try {
            ChineseCalendar cn = new ChineseCalendar();
            cn.setTime(date);
            int cnMonth = cn.get(Calendar.MONTH) + 1;
            int cnDay = cn.get(Calendar.DAY_OF_MONTH);
            boolean isLeap = cn.get(ChineseCalendar.IS_LEAP_MONTH) == 1;

            ChineseCalendar tomorrow = new ChineseCalendar();
            tomorrow.setTimeInMillis(date.getTime() + 86_400_000L);
            if (tomorrow.get(Calendar.MONTH) + 1 == 1 && tomorrow.get(Calendar.DAY_OF_MONTH) == 1
                    && tomorrow.get(ChineseCalendar.IS_LEAP_MONTH) == 0) {
                return "spring";
            }
            if (!isLeap) {
                if (cnMonth == 1 && cnDay >= 1 && cnDay <= 7) return "spring";
                if (cnMonth == 1 && cnDay == 15) return "lantern";
                if (cnMonth == 5 && cnDay == 5) return "duanwu";
                if (cnMonth == 8 && cnDay == 15) return "midautumn";
            }
        } catch (Throwable ignored) {
            // 极端系统异常时跳过农历判断。
        }

        // 伊斯兰乌姆库拉历（开斋节 10/1-3，古尔邦节 12/10-12）
        try {
            IslamicCalendar isl = new IslamicCalendar(new ULocale("en@calendar=islamic-umalqura"));
            isl.setTime(date);
            int iMonth = isl.get(Calendar.MONTH) + 1;
            int iDay = isl.get(Calendar.DAY_OF_MONTH);
            if ((iMonth == 10 && iDay >= 1 && iDay <= 3) || (iMonth == 12 && iDay >= 10 && iDay <= 12)) {
                return "eid";
            }
        } catch (Throwable ignored) {
            // 设备缺少 ICU 日历数据时平滑忽略。
        }
        return null;
    }

    /** 立体多层覆雪圣诞树与各节日定制徽标自定义画布组件。 */
    static View createOrnamentView(Context context, HolidaySpec spec, int sizeDp) {
        return new OrnamentView(context, spec, Math.round(sizeDp * context.getResources().getDisplayMetrics().density));
    }

    private static final class OrnamentView extends View {
        private final HolidaySpec spec;
        private final int sizePx;
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Path path = new Path();
        private final RectF rect = new RectF();

        OrnamentView(Context context, HolidaySpec spec, int sizePx) {
            super(context);
            this.spec = spec;
            this.sizePx = sizePx;
            setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_NO);
        }

        @Override
        protected void onMeasure(int widthMeasureSpec, int heightMeasureSpec) {
            setMeasuredDimension(sizePx, sizePx);
        }

        @Override
        protected void onDraw(Canvas canvas) {
            float w = getWidth();
            float h = getHeight();
            float cx = w * 0.5f;
            if (spec.badgeKind == KIND_TREE) {
                // 暖光背景光晕
                paint.setStyle(Paint.Style.FILL);
                paint.setColor(0x38F7C96E);
                canvas.drawCircle(cx, h * 0.54f, w * 0.44f, paint);

                // 树干
                paint.setColor(0xFF6B3E26);
                rect.set(cx - w * 0.08f, h * 0.78f, cx + w * 0.08f, h * 0.93f);
                canvas.drawRoundRect(rect, 3f, 3f, paint);

                // 四层雪覆松冠
                float[][] tierCoords = {
                        {0.16f, 0.38f, 0.19f},
                        {0.31f, 0.54f, 0.28f},
                        {0.46f, 0.69f, 0.36f},
                        {0.60f, 0.82f, 0.44f}
                };
                int[] tierColors = {0xFF228E58, 0xFF1C7E4C, 0xFF166D40, 0xFF105B35};
                for (int idx = 0; idx < tierCoords.length; idx++) {
                    float[] t = tierCoords[idx];
                    path.reset();
                    path.moveTo(cx, h * t[0]);
                    path.lineTo(cx + w * t[2], h * t[1]);
                    path.lineTo(cx - w * t[2], h * t[1]);
                    path.close();
                    paint.setColor(tierColors[idx]);
                    canvas.drawPath(path, paint);
                    paint.setStyle(Paint.Style.STROKE);
                    paint.setStrokeWidth(1.8f);
                    paint.setColor(0xAAE6F6FF);
                    canvas.drawPath(path, paint);
                    paint.setStyle(Paint.Style.FILL);
                }

                // 树顶金色星星
                paint.setColor(0xFFFDE047);
                canvas.drawCircle(cx, h * 0.12f, w * 0.09f, paint);

                // 圣诞彩灯球
                int[] bulbColors = {0xFFEF4B57, 0xFFFDE047, 0xFF38BDF8, 0xFFEF4B57};
                float[][] bulbs = {{0.42f, 0.45f}, {0.58f, 0.56f}, {0.36f, 0.67f}, {0.63f, 0.75f}};
                for (int i = 0; i < bulbs.length; i++) {
                    paint.setColor(bulbColors[i]);
                    canvas.drawCircle(w * bulbs[i][0], h * bulbs[i][1], w * 0.048f, paint);
                }
            } else {
                // 非圣诞节日专属徽标底盘 + 多样化核心符号轮廓
                paint.setStyle(Paint.Style.FILL);
                paint.setColor(spec.cardFill);
                canvas.drawCircle(cx, h * 0.5f, w * 0.42f, paint);
                paint.setStyle(Paint.Style.STROKE);
                paint.setStrokeWidth(2.4f);
                paint.setColor(spec.primaryColor);
                canvas.drawCircle(cx, h * 0.5f, w * 0.41f, paint);

                paint.setStyle(Paint.Style.FILL);
                if (spec.badgeKind == KIND_MOON) {
                    paint.setColor(spec.primaryColor);
                    canvas.drawCircle(cx - w * 0.04f, h * 0.5f, w * 0.21f, paint);
                    paint.setColor(spec.cardFill);
                    canvas.drawCircle(cx + w * 0.08f, h * 0.45f, w * 0.17f, paint);
                    paint.setColor(spec.secondaryColor);
                    canvas.drawCircle(cx + w * 0.18f, h * 0.36f, w * 0.055f, paint);
                } else if (spec.badgeKind == KIND_HEART) {
                    paint.setColor(spec.headingColor);
                    canvas.drawCircle(cx - w * 0.11f, h * 0.44f, w * 0.13f, paint);
                    canvas.drawCircle(cx + w * 0.11f, h * 0.44f, w * 0.13f, paint);
                    path.reset();
                    path.moveTo(cx - w * 0.23f, h * 0.49f);
                    path.lineTo(cx, h * 0.74f);
                    path.lineTo(cx + w * 0.23f, h * 0.49f);
                    path.close();
                    canvas.drawPath(path, paint);
                } else if (spec.badgeKind == KIND_LANTERN) {
                    paint.setColor(spec.headingColor);
                    rect.set(cx - w * 0.17f, h * 0.30f, cx + w * 0.17f, h * 0.68f);
                    canvas.drawRoundRect(rect, w * 0.12f, w * 0.12f, paint);
                    paint.setColor(spec.primaryColor);
                    canvas.drawRect(cx - w * 0.11f, h * 0.24f, cx + w * 0.11f, h * 0.30f, paint);
                    canvas.drawRect(cx - w * 0.025f, h * 0.68f, cx + w * 0.025f, h * 0.80f, paint);
                } else if (spec.badgeKind == KIND_NOTE) {
                    paint.setColor(spec.primaryColor);
                    canvas.drawCircle(cx - w * 0.10f, h * 0.65f, w * 0.09f, paint);
                    canvas.drawCircle(cx + w * 0.12f, h * 0.60f, w * 0.09f, paint);
                    canvas.drawRect(cx - w * 0.03f, h * 0.30f, cx + w * 0.02f, h * 0.65f, paint);
                    canvas.drawRect(cx + w * 0.18f, h * 0.26f, cx + w * 0.23f, h * 0.60f, paint);
                    canvas.drawRect(cx - w * 0.03f, h * 0.26f, cx + w * 0.23f, h * 0.33f, paint);
                } else {
                    // 四叶/八芒光芒/冬星轮廓
                    paint.setColor(spec.primaryColor);
                    canvas.drawCircle(cx - w * 0.10f, h * 0.44f, w * 0.11f, paint);
                    canvas.drawCircle(cx + w * 0.10f, h * 0.44f, w * 0.11f, paint);
                    canvas.drawCircle(cx, h * 0.62f, w * 0.11f, paint);
                    paint.setColor(spec.secondaryColor);
                    canvas.drawCircle(cx, h * 0.50f, w * 0.07f, paint);
                }
            }
        }
    }
}
