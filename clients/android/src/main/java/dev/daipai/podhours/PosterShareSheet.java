package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.view.Gravity;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import java.util.ArrayList;
import java.util.List;

/**
 * Android 原生海报预览与多平台直分享弹窗：通过 ACTION_SEND + EXTRA_STREAM 将高清 PNG 海报直接传给微信、小红书、微博、QQ、抖音等应用。
 */
final class PosterShareSheet {
    private static final class SocialTarget {
        final String label;
        final String packageName;
        final int brandColor;

        SocialTarget(String label, String packageName, int brandColor) {
            this.label = label;
            this.packageName = packageName;
            this.brandColor = brandColor;
        }
    }

    private static final SocialTarget[] TARGETS = new SocialTarget[] {
            new SocialTarget("微信 / 朋友圈", "com.tencent.mm", 0xFF07C160),
            new SocialTarget("小红书", "com.xingin.xhs", 0xFFFF2442),
            new SocialTarget("微博", "com.sina.weibo", 0xFFE6162D),
            new SocialTarget("QQ", "com.tencent.mobileqq", 0xFF12B7F5),
            new SocialTarget("抖音", "com.ss.android.ugc.aweme", 0xFFFE2C55),
            new SocialTarget("哔哩哔哩", "tv.danmaku.bili", 0xFFFB7299),
            new SocialTarget("X", "com.twitter.android", 0xFF1D9BF0),
            new SocialTarget("Instagram", "com.instagram.android", 0xFFE1306C),
            new SocialTarget("Telegram", "org.telegram.messenger", 0xFF229ED9),
            new SocialTarget("WhatsApp", "com.whatsapp", 0xFF25D366),
    };

    private PosterShareSheet() {}

    /** 打开海报预览与多平台直分享弹窗。 */
    static void show(
            Activity activity,
            NativeTheme theme,
            ListeningModels.Report report,
            byte[] pngBytes,
            Runnable onSaveFile
    ) {
        if (pngBytes == null || pngBytes.length == 0) {
            Toast.makeText(activity, "海报生成失败，请重试", Toast.LENGTH_SHORT).show();
            return;
        }
        Uri posterUri;
        try {
            posterUri = PosterFileProvider.writeAndGetUri(activity, "podhours-persona.png", pngBytes);
        } catch (Exception e) {
            Toast.makeText(activity, "无法准备分享图片：" + e.getMessage(), Toast.LENGTH_SHORT).show();
            return;
        }

        String caption = buildCaption(report);
        ScrollView scroll = new ScrollView(activity);
        LinearLayout root = new LinearLayout(activity);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(theme.background);
        int pad = NativeUi.dp(activity, 18);
        root.setPadding(pad, NativeUi.dp(activity, 16), pad, NativeUi.dp(activity, 16));

        root.addView(NativeUi.heading(activity, theme, "分享聆听人格海报", 19));
        TextView sub = NativeUi.muted(activity, theme, "选择社交平台可直接将高清海报图片传入对应应用发布，未安装时自动切至系统分享。", 12);
        sub.setPadding(0, NativeUi.dp(activity, 4), 0, NativeUi.dp(activity, 12));
        root.addView(sub);

        Bitmap bmp = BitmapFactory.decodeByteArray(pngBytes, 0, pngBytes.length);
        if (bmp != null) {
            ImageView preview = new ImageView(activity);
            preview.setImageBitmap(bmp);
            preview.setAdjustViewBounds(true);
            preview.setScaleType(ImageView.ScaleType.FIT_CENTER);
            LinearLayout.LayoutParams imgLp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    NativeUi.dp(activity, 260)
            );
            imgLp.bottomMargin = NativeUi.dp(activity, 14);
            preview.setLayoutParams(imgLp);
            root.addView(preview);
        }

        TextView gridTitle = NativeUi.muted(activity, theme, "直接分享到平台", 12);
        gridTitle.setPadding(0, 0, 0, NativeUi.dp(activity, 8));
        root.addView(gridTitle);

        List<SocialTarget> ordered = prioritizeInstalled(activity);
        for (int i = 0; i < ordered.size(); i += 2) {
            LinearLayout row = new LinearLayout(activity);
            row.setOrientation(LinearLayout.HORIZONTAL);
            LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
            );
            rlp.bottomMargin = NativeUi.dp(activity, 8);
            row.setLayoutParams(rlp);

            row.addView(buildPlatformButton(activity, theme, ordered.get(i), posterUri, caption, false));
            if (i + 1 < ordered.size()) {
                row.addView(buildPlatformButton(activity, theme, ordered.get(i + 1), posterUri, caption, true));
            }
            root.addView(row);
        }

        LinearLayout bottomRow = new LinearLayout(activity);
        bottomRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
        );
        blp.topMargin = NativeUi.dp(activity, 8);
        bottomRow.setLayoutParams(blp);

        Button systemBtn = NativeUi.pillButton(activity, theme, "更多系统分享", true, () ->
                launchSystemShare(activity, posterUri, caption)
        );
        Button saveBtn = NativeUi.pillButton(activity, theme, "保存到文件", false, onSaveFile);

        LinearLayout.LayoutParams leftBtnLp = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 44), 1f);
        systemBtn.setLayoutParams(leftBtnLp);
        LinearLayout.LayoutParams rightBtnLp = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 44), 1f);
        rightBtnLp.leftMargin = NativeUi.dp(activity, 8);
        saveBtn.setLayoutParams(rightBtnLp);

        bottomRow.addView(systemBtn);
        bottomRow.addView(saveBtn);
        root.addView(bottomRow);

        scroll.addView(root);
        new AlertDialog.Builder(activity)
                .setView(scroll)
                .setNegativeButton("关闭", null)
                .show();
    }

    private static Button buildPlatformButton(
            Activity activity,
            NativeTheme theme,
            SocialTarget target,
            Uri posterUri,
            String caption,
            boolean marginLeft
    ) {
        boolean installed = isPackageInstalled(activity, target.packageName);
        Button btn = new Button(activity);
        btn.setAllCaps(false);
        btn.setGravity(Gravity.CENTER_VERTICAL | Gravity.START);
        btn.setTextSize(13f);
        btn.setTextColor(theme.text);
        btn.setText((installed ? "● " : "○ ") + target.label);
        btn.setPadding(NativeUi.dp(activity, 12), NativeUi.dp(activity, 8), NativeUi.dp(activity, 10), NativeUi.dp(activity, 8));

        GradientDrawable bg = new GradientDrawable();
        bg.setColor(theme.surfaceStrong);
        bg.setCornerRadius(NativeUi.dp(activity, 14));
        int strokeColor = installed ? withAlpha(target.brandColor, 185) : withAlpha(theme.muted, 70);
        bg.setStroke(NativeUi.dp(activity, 1), strokeColor);
        btn.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 42), 1f);
        if (marginLeft) lp.leftMargin = NativeUi.dp(activity, 8);
        btn.setLayoutParams(lp);
        btn.setOnClickListener(v -> shareToSpecificPackage(activity, target, posterUri, caption));
        return btn;
    }

    private static void shareToSpecificPackage(Activity activity, SocialTarget target, Uri posterUri, String caption) {
        copyCaptionQuietly(activity, caption);
        if (!isPackageInstalled(activity, target.packageName)) {
            Toast.makeText(activity, "未检测到「" + target.label + "」，已为你打开系统分享", Toast.LENGTH_SHORT).show();
            launchSystemShare(activity, posterUri, caption);
            return;
        }
        Intent send = createImageShareIntent(posterUri, caption);
        send.setPackage(target.packageName);
        try {
            activity.startActivity(send);
        } catch (Exception e) {
            Toast.makeText(activity, "该应用暂不支持直接接收图片，已切至系统分享", Toast.LENGTH_SHORT).show();
            launchSystemShare(activity, posterUri, caption);
        }
    }

    private static void launchSystemShare(Activity activity, Uri posterUri, String caption) {
        copyCaptionQuietly(activity, caption);
        Intent send = createImageShareIntent(posterUri, caption);
        try {
            activity.startActivity(Intent.createChooser(send, "分享 PodHours 聆听海报"));
        } catch (Exception e) {
            Toast.makeText(activity, "未找到可用的分享应用", Toast.LENGTH_SHORT).show();
        }
    }

    private static Intent createImageShareIntent(Uri posterUri, String caption) {
        Intent send = new Intent(Intent.ACTION_SEND);
        send.setType("image/png");
        send.putExtra(Intent.EXTRA_STREAM, posterUri);
        send.putExtra(Intent.EXTRA_TEXT, caption);
        send.putExtra(Intent.EXTRA_SUBJECT, "PodHours 聆听人格海报");
        send.setClipData(ClipData.newRawUri("PodHours Poster", posterUri));
        send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
        return send;
    }

    private static List<SocialTarget> prioritizeInstalled(Context ctx) {
        List<SocialTarget> installed = new ArrayList<>();
        List<SocialTarget> others = new ArrayList<>();
        for (SocialTarget t : TARGETS) {
            if (isPackageInstalled(ctx, t.packageName)) {
                installed.add(t);
            } else {
                others.add(t);
            }
        }
        installed.addAll(others);
        return installed;
    }

    private static boolean isPackageInstalled(Context ctx, String pkg) {
        try {
            PackageManager pm = ctx.getPackageManager();
            return pm.getLaunchIntentForPackage(pkg) != null;
        } catch (Exception ignored) {
            return false;
        }
    }

    private static void copyCaptionQuietly(Context ctx, String caption) {
        try {
            ClipboardManager cm = (ClipboardManager) ctx.getSystemService(Context.CLIPBOARD_SERVICE);
            if (cm != null && caption != null && !caption.isEmpty()) {
                cm.setPrimaryClip(ClipData.newPlainText("PodHours Caption", caption));
            }
        } catch (Exception ignored) { }
    }

    private static String buildCaption(ListeningModels.Report report) {
        double totalMin = report.totalSeconds / 60.0;
        String topDev = report.devices.isEmpty() ? "" : " · 主力耳机 " + report.devices.get(0).name;
        return "🎧 我的 PodHours 聆听人格：" + report.personaTitle
                + " · 累计聆听 " + ListeningModels.formatMinutes(totalMin)
                + topDev + " #PodHours";
    }

    private static int withAlpha(int color, int alpha) {
        return Color.argb(alpha, Color.red(color), Color.green(color), Color.blue(color));
    }
}
