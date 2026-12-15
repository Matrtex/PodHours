package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.content.res.Configuration;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Build;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

/** 管理 Android 端原生弹窗（音频输出、更新日志与意见反馈）及节庆视觉配色。 */
final class MainActivityDialogs {
    private final Activity activity;
    private final ExecutorService releaseExecutor = Executors.newSingleThreadExecutor();
    private final AtomicInteger changelogRequestSeq = new AtomicInteger(0);
    private AlertDialog publicOutputs;
    private AlertDialog changelogDialog;

    MainActivityDialogs(Activity activity) {
        this.activity = activity;
    }

    static int dp(Context context, int value) {
        return Math.round(value * context.getResources().getDisplayMetrics().density);
    }

    private boolean isDarkMode(String theme, String scheme) {
        return "dark".equals(scheme)
                || ("system".equals(theme)
                && (activity.getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK)
                == Configuration.UI_MODE_NIGHT_YES);
    }

    TextView createOutputText(String theme, String scheme) {
        FestivalChrome chrome = FestivalChrome.resolve(theme, isDarkMode(theme, scheme));
        GradientDrawable card = new GradientDrawable();
        card.setCornerRadius(dp(activity, 20));
        card.setColor(chrome.surfaceFill);
        card.setStroke(dp(activity, 1), chrome.stroke);

        TextView label = new TextView(activity);
        label.setTextSize(15);
        label.setLineSpacing(dp(activity, 4), 1f);
        label.setTextColor(chrome.textColor);
        int pad = dp(activity, 20);
        label.setPadding(pad, pad, pad, pad);
        label.setBackground(card);
        return label;
    }

    void showPublicOutputs(String summaryText, String theme, String scheme) {
        TextView content = createOutputText(theme, scheme);
        content.setText(summaryText);
        if (publicOutputs != null) publicOutputs.dismiss();
        publicOutputs = WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                .setTitle(R.string.audio_outputs)
                .setView(content)
                .setNegativeButton(R.string.changelog_action, (dialog, which) -> showChangelog(theme, scheme))
                .setNeutralButton(R.string.feedback_action, (dialog, which) -> openGitHubFeedback())
                .setPositiveButton(android.R.string.ok, null)
                .show());
    }

    String installedVersionName() {
        try {
            String pkgVer = activity.getPackageManager().getPackageInfo(activity.getPackageName(), 0).versionName;
            if (pkgVer != null && !pkgVer.isEmpty()) return pkgVer;
        } catch (Exception ignored) {
            // 读取包版本异常时回退默认主版本号。
        }
        return "3.2.0";
    }

    // 弹出原生液态玻璃卡片样式的更新日志对话框：优先拉取服务器代理，失败直连 GitHub 兜底，离线回退本地资源。
    void showChangelog(String theme, String scheme) {
        FestivalChrome chrome = FestivalChrome.resolve(theme, isDarkMode(theme, scheme));
        ScrollView scroll = new ScrollView(activity);
        scroll.setPadding(dp(activity, 16), dp(activity, 8), dp(activity, 16), dp(activity, 8));
        LinearLayout container = new LinearLayout(activity);
        container.setOrientation(LinearLayout.VERTICAL);
        scroll.addView(container);

        String installed = installedVersionName();
        boolean prefersZh = Locale.getDefault().getLanguage().startsWith("zh");
        List<ReleaseHistoryClient.Entry> bundled = loadBundledEntries();
        ReleaseHistoryClient.Result cached = ReleaseHistoryClient.cachedIfFresh(prefersZh);

        if (cached != null && !cached.entries.isEmpty()) {
            renderChangelogCards(container, chrome, installed, sourceLabel(cached.source), mergeEntries(cached.entries, bundled));
        } else {
            renderChangelogCards(container, chrome, installed, activity.getString(R.string.changelog_syncing), bundled);
            int seq = changelogRequestSeq.incrementAndGet();
            releaseExecutor.execute(() -> {
                ReleaseHistoryClient.Result online = ReleaseHistoryClient.fetch(prefersZh);
                activity.runOnUiThread(() -> {
                    if (activity.isFinishing() || changelogRequestSeq.get() != seq || changelogDialog == null || !changelogDialog.isShowing()) {
                        return;
                    }
                    List<ReleaseHistoryClient.Entry> merged = online.entries.isEmpty()
                            ? bundled
                            : mergeEntries(online.entries, bundled);
                    renderChangelogCards(container, chrome, installed, sourceLabel(online.source), merged);
                });
            });
        }

        if (changelogDialog != null) changelogDialog.dismiss();
        changelogDialog = WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                .setTitle(R.string.changelog_title)
                .setView(scroll)
                .setNeutralButton(R.string.changelog_github, (dialog, which) -> openExternalUri(ReleaseHistoryClient.RELEASES_PAGE))
                .setPositiveButton(R.string.close, null)
                .show());
    }

    private String sourceLabel(String source) {
        if ("server".equals(source)) return activity.getString(R.string.changelog_source_server);
        if ("github".equals(source)) return activity.getString(R.string.changelog_source_github);
        return activity.getString(R.string.changelog_source_bundled);
    }

    private List<ReleaseHistoryClient.Entry> loadBundledEntries() {
        List<ReleaseHistoryClient.Entry> list = new ArrayList<>();
        String[] rawEntries = activity.getResources().getStringArray(R.array.changelog_entries);
        for (String raw : rawEntries) {
            String[] parts = raw.split("\\|", 4);
            if (parts.length < 4) continue;
            list.add(new ReleaseHistoryClient.Entry(parts[0], parts[1], parts[2], parts[3].replace("\\n", "\n")));
        }
        return list;
    }

    private List<ReleaseHistoryClient.Entry> mergeEntries(
            List<ReleaseHistoryClient.Entry> online, List<ReleaseHistoryClient.Entry> bundled) {
        Map<String, ReleaseHistoryClient.Entry> bundledMap = new HashMap<>();
        for (ReleaseHistoryClient.Entry item : bundled) bundledMap.put(item.version, item);
        Set<String> seen = new HashSet<>();
        List<ReleaseHistoryClient.Entry> merged = new ArrayList<>();
        for (ReleaseHistoryClient.Entry item : online) {
            if (!seen.add(item.version)) continue;
            ReleaseHistoryClient.Entry seed = bundledMap.get(item.version);
            String title = item.title;
            if (seed != null && (title.toLowerCase(Locale.ROOT).startsWith("podhours")
                    || title.toLowerCase(Locale.ROOT).startsWith("podsstats"))) {
                title = seed.title;
            }
            String bullets = !item.bullets.isEmpty() ? item.bullets : (seed != null ? seed.bullets : "");
            merged.add(new ReleaseHistoryClient.Entry(
                    item.version, item.stage, title, bullets, item.releaseUrl, item.mainApkUrl, item.liteApkUrl));
        }
        for (ReleaseHistoryClient.Entry seed : bundled) {
            if (seen.add(seed.version)) merged.add(seed);
        }
        return merged;
    }

    private void renderChangelogCards(
            LinearLayout container, FestivalChrome chrome, String installed, String sourceNote,
            List<ReleaseHistoryClient.Entry> entries) {
        container.removeAllViews();
        TextView sourceView = new TextView(activity);
        sourceView.setText("v" + installed + " · " + sourceNote);
        sourceView.setTextSize(12);
        sourceView.setTextColor(chrome.bodyColor);
        sourceView.setPadding(dp(activity, 4), dp(activity, 2), dp(activity, 4), dp(activity, 10));
        container.addView(sourceView);

        for (ReleaseHistoryClient.Entry item : entries) {
            boolean isCurrent = item.version.equals(installed);

            GradientDrawable cardBg = new GradientDrawable();
            cardBg.setCornerRadius(dp(activity, 18));
            cardBg.setColor(isCurrent ? chrome.currentCardFill : chrome.surfaceFill);
            cardBg.setStroke(dp(activity, 1), isCurrent ? chrome.currentStroke : chrome.stroke);

            LinearLayout card = new LinearLayout(activity);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setPadding(dp(activity, 16), dp(activity, 14), dp(activity, 16), dp(activity, 14));
            card.setBackground(cardBg);
            card.setFocusable(true);

            TextView headerView = new TextView(activity);
            headerView.setText(isCurrent
                    ? "v" + item.version + " · " + activity.getString(R.string.changelog_current_badge) + " (" + item.stage + ")"
                    : "v" + item.version + " · " + item.stage);
            headerView.setTextSize(15);
            headerView.getPaint().setFakeBoldText(true);
            if (Build.VERSION.SDK_INT >= 28) headerView.setAccessibilityHeading(true);
            headerView.setTextColor(isCurrent ? chrome.accentPrimary : chrome.accentSecondary);
            card.addView(headerView);

            TextView titleView = new TextView(activity);
            titleView.setText(item.title);
            titleView.setTextSize(14);
            titleView.getPaint().setFakeBoldText(true);
            titleView.setTextColor(chrome.titleColor);
            titleView.setPadding(0, dp(activity, 4), 0, dp(activity, 6));
            card.addView(titleView);

            TextView bodyView = new TextView(activity);
            bodyView.setText(item.bullets);
            bodyView.setTextSize(13);
            bodyView.setLineSpacing(dp(activity, 3), 1f);
            bodyView.setTextColor(chrome.bodyColor);
            card.addView(bodyView);

            LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-1, -2);
            params.bottomMargin = dp(activity, 10);
            container.addView(card, params);
        }
    }

    void checkForUpdates(String theme, String scheme, boolean userInitiated) {
        if (userInitiated) {
            Toast.makeText(activity, "正在检查更新…", Toast.LENGTH_SHORT).show();
        }
        String installed = installedVersionName();
        boolean prefersZh = Locale.getDefault().getLanguage().startsWith("zh");
        releaseExecutor.execute(() -> {
            ReleaseHistoryClient.UpdateCheck result = ReleaseHistoryClient.checkForUpdates(installed, prefersZh, userInitiated);
            activity.runOnUiThread(() -> {
                if (activity.isFinishing() || activity.isDestroyed()) return;
                if (result.status == ReleaseHistoryClient.UpdateCheck.STATUS_AVAILABLE && result.latest != null) {
                    if (!userInitiated && ReleaseHistoryClient.isVersionDismissed(activity, result.latest.version)) {
                        return;
                    }
                    StringBuilder msg = new StringBuilder();
                    msg.append("当前版本：v").append(installed)
                            .append(" → 最新版本：v").append(result.latest.version)
                            .append("（").append(sourceLabel(result.source)).append("）");
                    if (result.latest.title != null && !result.latest.title.isEmpty()) {
                        msg.append("\n\n").append(result.latest.title);
                    }
                    if (result.latest.bullets != null && !result.latest.bullets.isEmpty()) {
                        msg.append("\n").append(result.latest.bullets);
                    }
                    AlertDialog.Builder builder = new AlertDialog.Builder(activity)
                            .setTitle("发现新版本 v" + result.latest.version)
                            .setMessage(msg.toString())
                            .setPositiveButton("前往下载", (d, w) -> ReleaseHistoryClient.downloadOrOpenRelease(
                                    activity, releaseExecutor, result.latest, false))
                            .setNeutralButton("更新日志", (d, w) -> showChangelog(theme, scheme));
                    if (!userInitiated) {
                        builder.setNegativeButton("忽略此版本", (d, w) -> ReleaseHistoryClient.dismissVersion(activity, result.latest.version));
                    } else {
                        builder.setNegativeButton("稍后", null);
                    }
                    WorkspaceLock.trackDialog(activity, builder.show());
                } else if (userInitiated) {
                    if (result.status == ReleaseHistoryClient.UpdateCheck.STATUS_UP_TO_DATE) {
                        WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                                .setTitle("已是最新版本")
                                .setMessage("当前 PodHours v" + installed + " 已是最新版本（" + sourceLabel(result.source) + "）。")
                                .setNeutralButton("查看更新日志", (d, w) -> showChangelog(theme, scheme))
                                .setPositiveButton("好", null)
                                .show());
                    } else {
                        WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                                .setTitle("检查更新失败")
                                .setMessage("未能连接更新服务器与 GitHub，请稍后重试。")
                                .setPositiveButton("好", null)
                                .show());
                    }
                }
            });
        });
    }

    void openExternalUri(String url) {
        try {
            activity.startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url)));
        } catch (ActivityNotFoundException ignored) {
            Toast.makeText(activity, R.string.device_action_error, Toast.LENGTH_LONG).show();
        }
    }

    void openGitHubFeedback() {
        String env = "PodHours Android v" + installedVersionName() + " (" + AudioOutputs.host() + ", Android " + Build.VERSION.RELEASE + ")";
        Uri uri = Uri.parse("https://github.com/Matrtex/PodHours-PodsStats/issues/new").buildUpon()
                .appendQueryParameter("template", "feedback.yml")
                .appendQueryParameter("environment", env)
                .build();
        openExternalUri(uri.toString());
    }

    void dismissAll() {
        changelogRequestSeq.incrementAndGet();
        if (publicOutputs != null) {
            publicOutputs.dismiss();
            publicOutputs = null;
        }
        if (changelogDialog != null) {
            changelogDialog.dismiss();
            changelogDialog = null;
        }
        releaseExecutor.shutdownNow();
    }

    /** 将 Web 下发的 15 大全球节日样式统一映射到原生弹窗的表面底色、边框和高亮文本。 */
    private static final class FestivalChrome {
        final int surfaceFill;
        final int currentCardFill;
        final int stroke;
        final int currentStroke;
        final int textColor;
        final int titleColor;
        final int bodyColor;
        final int accentPrimary;
        final int accentSecondary;

        FestivalChrome(int surfaceFill, int currentCardFill, int stroke, int currentStroke,
                       int textColor, int titleColor, int bodyColor, int accentPrimary, int accentSecondary) {
            this.surfaceFill = surfaceFill;
            this.currentCardFill = currentCardFill;
            this.stroke = stroke;
            this.currentStroke = currentStroke;
            this.textColor = textColor;
            this.titleColor = titleColor;
            this.bodyColor = bodyColor;
            this.accentPrimary = accentPrimary;
            this.accentSecondary = accentSecondary;
        }

        private static final Map<String, FestivalChrome> FESTIVALS = new HashMap<>();
        static {
            FESTIVALS.put("christmas", darkFest(0xDF0B1C14, 0xEC102B1D, 0x66F7C96E, 0xCCEF4B57, 0xFFF7C96E, 0xFFEF4B57));
            FESTIVALS.put("newyear", darkFest(0xDF101324, 0xEC1B1D36, 0x55F7C96E, 0xCCF7C96E, 0xFFF7C96E, 0xFFA5B4FC));
            FESTIVALS.put("orthodox", darkFest(0xDF0D1B2A, 0xEC12263C, 0x55F4C86C, 0xCC7DD3FC, 0xFF7DD3FC, 0xFFF4C86C));
            FESTIVALS.put("spring", darkFest(0xDF23090C, 0xEC320C10, 0x66F7C96E, 0xCCEF4444, 0xFFF7C96E, 0xFFF87171));
            FESTIVALS.put("valentine", darkFest(0xDF220E19, 0xEC311223, 0x55F9A8D4, 0xCCF472B6, 0xFFF9A8D4, 0xFFF472B6));
            FESTIVALS.put("lantern", darkFest(0xDF22100C, 0xEC331810, 0x66FDBA74, 0xCCFB923C, 0xFFFDBA74, 0xFFFB7185));
            FESTIVALS.put("stpatrick", darkFest(0xDF0A1E14, 0xEC0E2E1D, 0x55FACC15, 0xCC34D399, 0xFF34D399, 0xFFFDE047));
            FESTIVALS.put("sakurafest", darkFest(0xDF22131F, 0xEC311A2C, 0x55FBCFE8, 0xCCF472B6, 0xFFFBCFE8, 0xFFF472B6));
            FESTIVALS.put("easter", darkFest(0xDF161428, 0xEC1D1E36, 0x556EE7B7, 0xCCA78BFA, 0xFFA78BFA, 0xFF6EE7B7));
            FESTIVALS.put("musicday", darkFest(0xDF0D132B, 0xEC18183D, 0x55E879F9, 0xCC60A5FA, 0xFF60A5FA, 0xFFE879F9));
            FESTIVALS.put("duanwu", darkFest(0xDF0A1E1C, 0xEC0D2B27, 0x5586EFAC, 0xCC2DD4BF, 0xFF2DD4BF, 0xFFA7F3D0));
            FESTIVALS.put("midautumn", darkFest(0xDF0B1426, 0xEC131F3A, 0x66FDE047, 0xCC93C5FD, 0xFFFCD34D, 0xFFBAE6FD));
            FESTIVALS.put("halloween", darkFest(0xDF1A0E20, 0xEC261312, 0x55A855F7, 0xCCF97316, 0xFFFB923C, 0xFFC084FC));
            FESTIVALS.put("thanksgiving", darkFest(0xDF22130B, 0xEC301B0D, 0x55FBBF24, 0xCCEA580C, 0xFFFBBF24, 0xFFFB923C));
            FESTIVALS.put("eid", darkFest(0xDF081E17, 0xEC0D2B21, 0x66FACC15, 0xCC34D399, 0xFFFDE047, 0xFF6EE7B7));
        }

        private static FestivalChrome darkFest(int fill, int currFill, int stroke, int currStroke, int accent1, int accent2) {
            return new FestivalChrome(fill, currFill, stroke, currStroke, 0xFFFAF9F5, 0xFFF8FAFC, 0xFFD1D5DB, accent1, accent2);
        }

        static FestivalChrome resolve(String theme, boolean dark) {
            if (theme != null) {
                FestivalChrome fest = FESTIVALS.get(theme);
                if (fest != null) return fest;
            }
            return new FestivalChrome(
                    dark ? 0xB8182028 : 0xD4FFFFFF,
                    dark ? 0xD81A2A32 : 0xEEFFFFFF,
                    dark ? 0x26FFFFFF : 0x220E282A,
                    dark ? 0x8042E5C6 : 0x880B8F7C,
                    dark ? 0xFFF3F6FA : 0xFF101F22,
                    dark ? 0xFFE2E8F0 : 0xFF1E293B,
                    dark ? 0xFFCBD5E1 : 0xFF475569,
                    dark ? 0xFF5EEAD4 : 0xFF0A7C6A,
                    dark ? 0xFFF3F6FA : 0xFF101F22
            );
        }
    }
}
