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
        protected void onDraw(Canvas canvas) {
            if (points == null || points.isEmpty()) return;
            int w = getWidth();
            int h = getHeight();
            int bottomPad = NativeTheme.dp(getContext(), 22);
            int topPad = NativeTheme.dp(getContext(), 10);
            int chartH = Math.max(10, h - bottomPad - topPad);

            int max = 1;
            for (ListeningModels.DayPoint p : points) if (p.minutes > max) max = p.minutes;

            float step = (float) w / points.size();
            float barW = Math.max(4f, step * 0.48f);
            barPaint.setShader(new LinearGradient(0, topPad, 0, h - bottomPad,
                    theme.accent, (theme.accent & 0x00FFFFFF) | 0x33000000, Shader.TileMode.CLAMP));

            Path wave = new Path();
            for (int i = 0; i < points.size(); i++) {
                ListeningModels.DayPoint pt = points.get(i);
                float cx = step * i + step / 2f;
                float ratio = (float) pt.minutes / max;
                float topY = topPad + chartH * (1f - ratio);
                RectF rect = new RectF(cx - barW / 2f, topY, cx + barW / 2f, h - bottomPad);
                canvas.drawRoundRect(rect, barW / 2f, barW / 2f, barPaint);
                if (i == 0) wave.moveTo(cx, topY);
                else wave.lineTo(cx, topY);
                if (i % 3 == 0 || i == points.size() - 1) {
                    canvas.drawText(pt.label, cx, h - NativeTheme.dp(getContext(), 4), textPaint);
                }
            }
            canvas.drawPath(wave, linePaint);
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
        }

        @Override
        protected void onMeasure(int wSpec, int hSpec) {
            setMeasuredDimension(MeasureSpec.getSize(wSpec), NativeTheme.dp(getContext(), 196));
        }

        @Override
        protected void onDraw(Canvas canvas) {
            if (hours == null || hours.length < 24) return;
            float cx = getWidth() / 2f;
            float cy = getHeight() / 2f;
            float radius = Math.min(cx, cy) - NativeTheme.dp(getContext(), 22);
            for (int r = 1; r <= 3; r++) canvas.drawCircle(cx, cy, radius * r / 3f, ringPaint);

            float max = 1f;
            for (float v : hours) if (v > max) max = v;
            Path poly = new Path();
            for (int h = 0; h < 24; h++) {
                double angle = Math.toRadians(h * 15.0 - 90.0);
                float dist = radius * (0.18f + 0.82f * (hours[h] / max));
                float x = cx + (float) (Math.cos(angle) * dist);
                float y = cy + (float) (Math.sin(angle) * dist);
                if (h == 0) poly.moveTo(x, y);
                else poly.lineTo(x, y);
            }
            poly.close();
            canvas.drawPath(poly, fillPaint);
            canvas.drawPath(poly, strokePaint);

            String[] marks = { "00:00", "06:00", "12:00", "18:00" };
            float off = radius + NativeTheme.dp(getContext(), 14);
            canvas.drawText(marks[0], cx, cy - off + NativeTheme.dp(getContext(), 4), labelPaint);
            canvas.drawText(marks[1], cx + off + NativeTheme.dp(getContext(), 6), cy + NativeTheme.dp(getContext(), 4), labelPaint);
            canvas.drawText(marks[2], cx, cy + off + NativeTheme.dp(getContext(), 6), labelPaint);
            canvas.drawText(marks[3], cx - off - NativeTheme.dp(getContext(), 6), cy + NativeTheme.dp(getContext(), 4), labelPaint);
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
