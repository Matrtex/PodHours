package dev.daipai.podhours;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RectF;
import android.graphics.Shader;
import android.view.View;
import java.io.ByteArrayOutputStream;
import java.util.List;

/**
 * 纯原生硬件加速 Canvas 图表与 1080×1920 聆听人格海报渲染器（支持 120Hz 高帧率无掉帧绘制）。
 */
final class NativeChartsView {
    /** 近 14 天聆听时长平滑波浪趋势与柱图视图。 */
    static final class TrendView extends View {
        private final NativeTheme theme;
        private final List<ListeningModels.DayPoint> points;
        private final Paint barPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint linePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint textPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Path wavePath = new Path();
        private final RectF barRect = new RectF();
        private float[] barTops;
        private float[] barCenters;
        private float cachedBarW;
        private float cachedBottomY;
        private float cachedLabelY;

        TrendView(Context context, NativeTheme theme, List<ListeningModels.DayPoint> points) {
            super(context);
            this.theme = theme;
            this.points = points;
            linePaint.setStyle(Paint.Style.STROKE);
            linePaint.setStrokeWidth(NativeTheme.dp(context, 2));
            linePaint.setColor(theme.accent);
            textPaint.setColor(theme.muted);
            textPaint.setTextSize(NativeTheme.dp(context, 10));
            textPaint.setTextAlign(Paint.Align.CENTER);
        }

        @Override
        protected void onMeasure(int wSpec, int hSpec) {
            setMeasuredDimension(MeasureSpec.getSize(wSpec), NativeTheme.dp(getContext(), 150));
        }

        @Override
        protected void onSizeChanged(int w, int h, int oldw, int oldh) {
            super.onSizeChanged(w, h, oldw, oldh);
            if (points == null || points.isEmpty() || w <= 0 || h <= 0) return;
            int bottomPad = NativeTheme.dp(getContext(), 22);
            int topPad = NativeTheme.dp(getContext(), 10);
            int chartH = Math.max(10, h - bottomPad - topPad);
            cachedBottomY = h - bottomPad;
            cachedLabelY = h - NativeTheme.dp(getContext(), 4);

            int max = 1;
            for (int i = 0; i < points.size(); i++) {
                int m = points.get(i).minutes;
                if (m > max) max = m;
            }
            float step = (float) w / points.size();
            cachedBarW = Math.max(4f, step * 0.48f);
            barPaint.setShader(new LinearGradient(0, topPad, 0, cachedBottomY,
                    theme.accent, (theme.accent & 0x00FFFFFF) | 0x33000000, Shader.TileMode.CLAMP));

            int count = points.size();
            barTops = new float[count];
            barCenters = new float[count];
            wavePath.reset();
            for (int i = 0; i < count; i++) {
                float cx = step * i + step * 0.5f;
                float topY = topPad + chartH * (1f - (float) points.get(i).minutes / max);
                barCenters[i] = cx;
                barTops[i] = topY;
                if (i == 0) wavePath.moveTo(cx, topY);
                else wavePath.lineTo(cx, topY);
            }
        }

        @Override
        protected void onDraw(Canvas canvas) {
            if (points == null || points.isEmpty() || barTops == null) return;
            float halfW = cachedBarW * 0.5f;
            int count = points.size();
            for (int i = 0; i < count; i++) {
                float cx = barCenters[i];
                barRect.set(cx - halfW, barTops[i], cx + halfW, cachedBottomY);
                canvas.drawRoundRect(barRect, halfW, halfW, barPaint);
                if (i % 3 == 0 || i == count - 1) {
                    canvas.drawText(points.get(i).label, cx, cachedLabelY, textPaint);
                }
            }
            canvas.drawPath(wavePath, linePaint);
        }
    }

    /** 24 小时极坐标聆听雷达分布图。 */
    static final class HourRadarView extends View {
        private final NativeTheme theme;
        private final float[] hours;
        private final Paint ringPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint fillPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint strokePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Paint labelPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Path polyPath = new Path();
        private float cachedCx, cachedCy, cachedRadius, cachedOff, dp4, dp6;
        private static final String[] MARKS = { "00:00", "06:00", "12:00", "18:00" };

        HourRadarView(Context context, NativeTheme theme, float[] hours) {
            super(context);
            this.theme = theme;
            this.hours = hours;
            ringPaint.setStyle(Paint.Style.STROKE);
            ringPaint.setColor(theme.stroke);
            ringPaint.setStrokeWidth(NativeTheme.dp(context, 1));
            fillPaint.setStyle(Paint.Style.FILL);
            fillPaint.setColor((theme.accent & 0x00FFFFFF) | 0x44000000);
            strokePaint.setStyle(Paint.Style.STROKE);
            strokePaint.setColor(theme.accent);
            strokePaint.setStrokeWidth(NativeTheme.dp(context, 2));
            labelPaint.setColor(theme.muted);
            labelPaint.setTextSize(NativeTheme.dp(context, 11));
            labelPaint.setTextAlign(Paint.Align.CENTER);
            dp4 = NativeTheme.dp(context, 4);
            dp6 = NativeTheme.dp(context, 6);
        }

        @Override
        protected void onMeasure(int wSpec, int hSpec) {
            setMeasuredDimension(MeasureSpec.getSize(wSpec), NativeTheme.dp(getContext(), 196));
        }

        @Override
        protected void onSizeChanged(int w, int h, int oldw, int oldh) {
            super.onSizeChanged(w, h, oldw, oldh);
            if (hours == null || hours.length < 24 || w <= 0 || h <= 0) return;
            cachedCx = w * 0.5f;
            cachedCy = h * 0.5f;
            cachedRadius = Math.min(cachedCx, cachedCy) - NativeTheme.dp(getContext(), 22);
            cachedOff = cachedRadius + NativeTheme.dp(getContext(), 14);

            float max = 1f;
            for (float v : hours) if (v > max) max = v;
            polyPath.reset();
            for (int hr = 0; hr < 24; hr++) {
                double angle = Math.toRadians(hr * 15.0 - 90.0);
                float dist = cachedRadius * (0.18f + 0.82f * (hours[hr] / max));
                float x = cachedCx + (float) (Math.cos(angle) * dist);
                float y = cachedCy + (float) (Math.sin(angle) * dist);
                if (hr == 0) polyPath.moveTo(x, y);
                else polyPath.lineTo(x, y);
            }
            polyPath.close();
        }

        @Override
        protected void onDraw(Canvas canvas) {
            if (hours == null || hours.length < 24 || cachedRadius <= 0f) return;
            for (int r = 1; r <= 3; r++) canvas.drawCircle(cachedCx, cachedCy, cachedRadius * r / 3f, ringPaint);
            canvas.drawPath(polyPath, fillPaint);
            canvas.drawPath(polyPath, strokePaint);

            canvas.drawText(MARKS[0], cachedCx, cachedCy - cachedOff + dp4, labelPaint);
            canvas.drawText(MARKS[1], cachedCx + cachedOff + dp6, cachedCy + dp4, labelPaint);
            canvas.drawText(MARKS[2], cachedCx, cachedCy + cachedOff + dp6, labelPaint);
            canvas.drawText(MARKS[3], cachedCx - cachedOff - dp6, cachedCy + dp4, labelPaint);
        }
    }

    /** 生成 1080×1920 聆听人格分享海报 PNG 字节流。 */
    static byte[] renderPosterPng(ListeningModels.Report report, NativeTheme theme) {
        Bitmap bmp = Bitmap.createBitmap(1080, 1920, Bitmap.Config.ARGB_8888);
        Canvas c = new Canvas(bmp);
        Paint bg = new Paint(Paint.ANTI_ALIAS_FLAG);
        bg.setShader(new LinearGradient(0, 0, 1080, 1920, theme.background, theme.surfaceStrong, Shader.TileMode.CLAMP));
        c.drawRect(0, 0, 1080, 1920, bg);

        Paint card = new Paint(Paint.ANTI_ALIAS_FLAG);
        card.setColor(theme.surface);
        c.drawRoundRect(new RectF(72, 120, 1008, 1780), 56, 56, card);

        Paint title = new Paint(Paint.ANTI_ALIAS_FLAG);
        title.setColor(theme.accent);
        title.setTextSize(46);
        title.setFakeBoldText(true);
        c.drawText("PodHours · 耳机聆听人格", 136, 240, title);

        Paint hero = new Paint(Paint.ANTI_ALIAS_FLAG);
        hero.setColor(theme.text);
        hero.setTextSize(84);
        hero.setFakeBoldText(true);
        c.drawText(report.personaTitle, 136, 390, hero);

        Paint sub = new Paint(Paint.ANTI_ALIAS_FLAG);
        sub.setColor(theme.muted);
        sub.setTextSize(34);
        c.drawText(report.startDay + " ~ " + report.endDay + " · " + report.sourceLabel, 136, 468, sub);

        Paint val = new Paint(Paint.ANTI_ALIAS_FLAG);
        val.setColor(theme.text);
        val.setTextSize(56);
        val.setFakeBoldText(true);
        String[] lines = {
                "累计聆听：" + ListeningModels.formatMinutes(report.totalSeconds / 60.0),
                "平均声级：" + report.avgDb + " dB（峰值 " + report.peakDb + " dB）",
                "活跃天数：" + report.activeDays + " 天 · 最长连续 " + report.bestStreak + " 天",
                "近 7 天 WHO 声级负荷：" + report.whoPct + "%",
                "主力耳机：" + (report.devices.isEmpty() ? "—" : report.devices.get(0).name)
        };
        int y = 640;
        for (String line : lines) {
            c.drawText(line, 136, y, val);
            y += 126;
        }
        c.drawText("podhours.daipai.dev · 本机离线生成", 136, 1690, sub);

        ByteArrayOutputStream out = new ByteArrayOutputStream();
        bmp.compress(Bitmap.CompressFormat.PNG, 95, out);
        bmp.recycle();
        return out.toByteArray();
    }
}
