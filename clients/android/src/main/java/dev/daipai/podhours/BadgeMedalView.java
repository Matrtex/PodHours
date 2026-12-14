package dev.daipai.podhours;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RadialGradient;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.view.View;

/**
 * Apple Watch 风格 3D 金属切面勋章纯原生 Canvas 视图（兼容 minSdk 23，支持 5 种廓形与 10 套金属配色，
 * 全部 Shader 与几何路径在 onSizeChanged 预计算缓存，保证 120Hz 滚动时 onDraw 严格零对象分配）。
 */
final class BadgeMedalView extends View {
    static final int SHAPE_HEXAGON = 0;
    static final int SHAPE_SHIELD = 1;
    static final int SHAPE_RING = 2;
    static final int SHAPE_OCTAGON = 3;
    static final int SHAPE_CREST = 4;

    private final int shapeKind;
    private final int[] rimColors;
    private final int[] faceColors;
    private final int accentColor;
    private final String glyph;
    private final String stamp;
    private final float progress;
    private final boolean unlocked;

    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint strokePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint textPaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path outerPath = new Path();
    private final Path bevelPath = new Path();
    private final Path innerPath = new Path();
    private final RectF arcBounds = new RectF();
    private final float[] sunburstPts = new float[16 * 4];
    private final float[] majorTickPts = new float[4 * 4];
    private final float[] minorTickPts = new float[20 * 4];

    private Shader rimShader;
    private Shader bevelShader;
    private Shader faceShader;
    private Shader sheenShader;
    private float cachedSide;
    private float cachedCx;
    private float cachedCy;
    private float cachedInnerR;

    BadgeMedalView(Context ctx, int shapeKind, String paletteKey, String glyph, String stamp,
                   float progress, boolean unlocked) {
        super(ctx);
        this.shapeKind = shapeKind;
        this.glyph = glyph == null ? "★" : glyph;
        this.stamp = stamp == null ? "" : stamp;
        this.progress = Math.max(0f, Math.min(1f, progress));
        this.unlocked = unlocked;

        int[][] pal = resolvePalette(paletteKey);
        this.accentColor = pal[0][1];
        if (unlocked) {
            this.rimColors = pal[0];
            this.faceColors = pal[1];
        } else {
            this.rimColors = new int[] { 0xFF7A8698, 0xFF465060, 0xFF1E242E, 0xFF626E80 };
            this.faceColors = new int[] { 0xFF343E4E, 0xFF232A35, 0xFF161B23 };
        }
        strokePaint.setStyle(Paint.Style.STROKE);
        textPaint.setTextAlign(Paint.Align.CENTER);
        textPaint.setTypeface(Typeface.DEFAULT_BOLD);
    }

    static int accentForPalette(String key) {
        return resolvePalette(key)[0][1];
    }

    static String finishTitleForPalette(String key) {
        if ("gold".equals(key)) return "香槟耀金";
        if ("emerald".equals(key)) return "翡翠极光";
        if ("cobalt".equals(key)) return "深海钴蓝";
        if ("crimson".equals(key)) return "日落绯红";
        if ("amethyst".equals(key)) return "极光紫晶";
        if ("amber".equals(key)) return "熔岩琥珀";
        if ("glacier".equals(key)) return "冰川钛青";
        if ("rose".equals(key)) return "玫瑰铜金";
        if ("obsidian".equals(key)) return "黑曜铂金";
        return "薄荷银翠";
    }

    private static int[][] resolvePalette(String key) {
        if ("gold".equals(key)) {
            return new int[][] {
                    { 0xFFFFF9DC, 0xFFF6CD62, 0xFFA86B14, 0xFFFBE293 },
                    { 0xFFF2BD46, 0xFF9C6816, 0xFF3A280A }
            };
        }
        if ("emerald".equals(key)) {
            return new int[][] {
                    { 0xFFE2FFF5, 0xFF3FE6B0, 0xFF0C684F, 0xFF89F8D4 },
                    { 0xFF32D4A0, 0xFF0F7359, 0xFF062D24 }
            };
        }
        if ("cobalt".equals(key)) {
            return new int[][] {
                    { 0xFFE6F2FF, 0xFF58A8FF, 0xFF164594, 0xFF98CBFF },
                    { 0xFF4D9BFF, 0xFF1B50A8, 0xFF0A1D42 }
            };
        }
        if ("crimson".equals(key)) {
            return new int[][] {
                    { 0xFFFFE8EC, 0xFFFF647F, 0xFF9A1432, 0xFFFF9EB0 },
                    { 0xFFFF5475, 0xFFA61B3C, 0xFF3A0917 }
            };
        }
        if ("amethyst".equals(key)) {
            return new int[][] {
                    { 0xFFF5EAFF, 0xFFB47CFF, 0xFF52229C, 0xFFD5B3FF },
                    { 0xFFA46BFF, 0xFF5B28AD, 0xFF1E0C3C }
            };
        }
        if ("amber".equals(key)) {
            return new int[][] {
                    { 0xFFFFF2DB, 0xFFFF9F43, 0xFFA64708, 0xFFFFC685 },
                    { 0xFFFF9538, 0xFFB5520E, 0xFF3B1905 }
            };
        }
        if ("glacier".equals(key)) {
            return new int[][] {
                    { 0xFFEBFCFF, 0xFF62DCF5, 0xFF176C8C, 0xFFA9ECFA },
                    { 0xFF50D1EE, 0xFF197394, 0xFF082836 }
            };
        }
        if ("rose".equals(key)) {
            return new int[][] {
                    { 0xFFFFF0ED, 0xFFF2958B, 0xFF933E3A, 0xFFFBC4BD },
                    { 0xFFEC8B82, 0xFF9A4340, 0xFF381414 }
            };
        }
        if ("obsidian".equals(key)) {
            return new int[][] {
                    { 0xFFF7F9FC, 0xFF95A5BC, 0xFF263142, 0xFFE8CA7E },
                    { 0xFF45546B, 0xFF222C3C, 0xFF0E131B }
            };
        }
        return new int[][] {
                { 0xFFE8FFFB, 0xFF6AE8D6, 0xFF16756B, 0xFFAFF5EA },
                { 0xFF5ADBC8, 0xFF1B7A71, 0xFF092E2B }
        };
    }

    private void buildShape(Path path, float cx, float cy, float r) {
        path.reset();
        if (shapeKind == SHAPE_HEXAGON) {
            for (int i = 0; i < 6; i++) {
                double a = i * (Math.PI / 3.0) - Math.PI / 2.0;
                float x = cx + (float) (Math.cos(a) * r * 0.96);
                float y = cy + (float) (Math.sin(a) * r);
                if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
            }
            path.close();
        } else if (shapeKind == SHAPE_OCTAGON) {
            for (int i = 0; i < 8; i++) {
                double a = i * (Math.PI / 4.0) + Math.PI / 8.0;
                float x = cx + (float) (Math.cos(a) * r);
                float y = cy + (float) (Math.sin(a) * r);
                if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
            }
            path.close();
        } else if (shapeKind == SHAPE_SHIELD) {
            path.moveTo(cx, cy - r);
            path.cubicTo(cx + r * 0.45f, cy - r * 0.84f, cx + r * 0.84f, cy - r * 0.82f, cx + r * 0.96f, cy - r * 0.72f);
            path.lineTo(cx + r * 0.96f, cy + r * 0.04f);
            path.cubicTo(cx + r * 0.96f, cy + r * 0.56f, cx + r * 0.48f, cy + r * 0.84f, cx, cy + r);
            path.cubicTo(cx - r * 0.48f, cy + r * 0.84f, cx - r * 0.96f, cy + r * 0.56f, cx - r * 0.96f, cy + r * 0.04f);
            path.lineTo(cx - r * 0.96f, cy - r * 0.72f);
            path.cubicTo(cx - r * 0.84f, cy - r * 0.82f, cx - r * 0.45f, cy - r * 0.84f, cx, cy - r);
            path.close();
        } else {
            path.addCircle(cx, cy, r, Path.Direction.CW);
        }
    }

    @Override
    protected void onSizeChanged(int w, int h, int oldw, int oldh) {
        super.onSizeChanged(w, h, oldw, oldh);
        float side = Math.min(w, h);
        cachedSide = side;
        if (side <= 8f) return;
        float cx = w * 0.5f;
        float cy = h * 0.5f;
        cachedCx = cx;
        cachedCy = cy;

        float ringR = side * 0.465f;
        arcBounds.set(cx - ringR, cy - ringR, cx + ringR, cy + ringR);

        float rOuter = side * 0.425f;
        float rBevel = side * 0.37f;
        float rInner = side * 0.315f;
        cachedInnerR = rInner;

        buildShape(outerPath, cx, cy, rOuter);
        buildShape(bevelPath, cx, cy, rBevel);
        buildShape(innerPath, cx, cy, rInner);

        rimShader = new LinearGradient(cx - rOuter, cy - rOuter, cx + rOuter, cy + rOuter,
                rimColors, new float[] { 0f, 0.34f, 0.68f, 1f }, Shader.TileMode.CLAMP);
        bevelShader = new LinearGradient(cx + rBevel, cy + rBevel, cx - rBevel, cy - rBevel,
                new int[] { rimColors[0], rimColors[2], rimColors[1] }, null, Shader.TileMode.CLAMP);
        faceShader = new RadialGradient(cx - rInner * 0.35f, cy - rInner * 0.42f, rInner * 1.45f,
                faceColors, new float[] { 0f, 0.56f, 1f }, Shader.TileMode.CLAMP);
        sheenShader = new LinearGradient(cx - rInner, cy - rInner, cx + rInner * 0.35f, cy + rInner * 0.25f,
                new int[] { unlocked ? 0x5CFFFFFF : 0x22FFFFFF, 0x00FFFFFF }, null, Shader.TileMode.CLAMP);

        for (int i = 0; i < 16; i++) {
            double a = i * (Math.PI * 2.0 / 16.0);
            int off = i * 4;
            sunburstPts[off] = cx;
            sunburstPts[off + 1] = cy;
            sunburstPts[off + 2] = cx + (float) Math.cos(a) * rInner;
            sunburstPts[off + 3] = cy + (float) Math.sin(a) * rInner;
        }
        if (shapeKind == SHAPE_RING) {
            int maj = 0, min = 0;
            for (int i = 0; i < 24; i++) {
                double a = i * (Math.PI * 2.0 / 24.0);
                float cos = (float) Math.cos(a);
                float sin = (float) Math.sin(a);
                float r2 = rBevel * 0.98f;
                if (i % 6 == 0) {
                    float r1 = rInner * 1.07f;
                    majorTickPts[maj++] = cx + cos * r1;
                    majorTickPts[maj++] = cy + sin * r1;
                    majorTickPts[maj++] = cx + cos * r2;
                    majorTickPts[maj++] = cy + sin * r2;
                } else {
                    float r1 = rInner * 1.11f;
                    minorTickPts[min++] = cx + cos * r1;
                    minorTickPts[min++] = cy + sin * r1;
                    minorTickPts[min++] = cx + cos * r2;
                    minorTickPts[min++] = cy + sin * r2;
                }
            }
        }
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        float side = cachedSide;
        if (side <= 8f || rimShader == null) return;
        float cx = cachedCx;
        float cy = cachedCy;
        float rInner = cachedInnerR;

        // 未解锁外圈彩色进度弧
        if (!unlocked) {
            strokePaint.setStrokeWidth(Math.max(2f, side * 0.032f));
            strokePaint.setStrokeCap(Paint.Cap.ROUND);
            strokePaint.setColor(0x2894A3B8);
            canvas.drawArc(arcBounds, 0f, 360f, false, strokePaint);
            strokePaint.setColor((accentColor & 0x00FFFFFF) | 0xD0000000);
            canvas.drawArc(arcBounds, -90f, Math.max(10f, 360f * progress), false, strokePaint);
        }

        // 1. 外金属斜切倒角环
        paint.setShader(rimShader);
        canvas.drawPath(outerPath, paint);
        strokePaint.setStrokeWidth(Math.max(1f, side * 0.012f));
        strokePaint.setColor(unlocked ? 0x6EFFFFFF : 0x2EFFFFFF);
        canvas.drawPath(outerPath, strokePaint);

        // 2. 内倒角反光斜面
        paint.setShader(bevelShader);
        canvas.drawPath(bevelPath, paint);

        // 3. 精密表圈刻度（批量 drawLines 单次提交）
        if (shapeKind == SHAPE_RING) {
            strokePaint.setStrokeWidth(Math.max(1f, side * 0.012f));
            strokePaint.setColor(unlocked ? 0x8CFFFFFF : 0x28FFFFFF);
            canvas.drawLines(majorTickPts, strokePaint);
            strokePaint.setColor(unlocked ? 0x48FFFFFF : 0x1EFFFFFF);
            canvas.drawLines(minorTickPts, strokePaint);
        }

        // 4. 内凹阳极氧化宝石盘面 + 批量太阳纹 + 镜面斜扫光
        paint.setShader(faceShader);
        canvas.drawPath(innerPath, paint);

        canvas.save();
        canvas.clipPath(innerPath);
        strokePaint.setStrokeWidth(Math.max(0.8f, side * 0.008f));
        strokePaint.setColor(unlocked ? 0x22FFFFFF : 0x0EFFFFFF);
        canvas.drawLines(sunburstPts, strokePaint);
        paint.setShader(sheenShader);
        canvas.drawRect(cx - rInner, cy - rInner, cx + rInner, cy + rInner * 0.1f, paint);
        canvas.restore();

        // 5. 立体冲压浮雕符号 + 底部铭文
        paint.setShader(null);
        textPaint.setTextSize(side * 0.26f);
        float glyphY = cy + side * (stamp.isEmpty() ? 0.09f : 0.035f);
        textPaint.setColor(0x66000000);
        canvas.drawText(glyph, cx, glyphY + side * 0.022f, textPaint);
        textPaint.setColor(unlocked ? Color.WHITE : 0x90CBD5E1);
        canvas.drawText(glyph, cx, glyphY, textPaint);

        if (!stamp.isEmpty()) {
            textPaint.setTextSize(Math.max(8f, side * 0.095f));
            textPaint.setColor(unlocked ? 0xF0FFFFFF : 0x8094A3B8);
            canvas.drawText(stamp, cx, cy + rInner * 0.72f, textPaint);
        }
    }
}
