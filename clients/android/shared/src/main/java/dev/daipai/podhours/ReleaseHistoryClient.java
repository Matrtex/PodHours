package dev.daipai.podhours;

import android.app.Activity;
import android.app.DownloadManager;
import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.widget.Toast;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.ExecutorService;
import org.json.JSONArray;
import org.json.JSONObject;

/**
 * 在线更新日志客户端：优先从 PodHours 服务器代理拉取 GitHub Releases，
 * 服务器不可达时自动直连 GitHub API 兜底，并带 10 分钟内存缓存。
 */
public final class ReleaseHistoryClient {
    public static final String RELEASES_PAGE = "https://github.com/Matrtex/PodHours-PodsStats/releases";
    private static final String[] SERVER_ENDPOINTS = {
            "https://podhours.daipai.dev/api/v2/releases",
            "https://podhours-api.daipai.dev/api/v2/releases"
    };
    private static final String GITHUB_ENDPOINT =
            "https://api.github.com/repos/Matrtex/PodHours-PodsStats/releases?per_page=20";
    private static final long CACHE_TTL_MS = 10 * 60 * 1000L;
    private static final String PREFS_UPDATE = "podhours_update_prefs";
    private static final String KEY_AUTO_CHECK = "auto_check_updates";
    private static final String KEY_DISMISSED_VER = "dismissed_update_version";

    private static final Object CACHE_LOCK = new Object();
    private static long cachedAtMs = 0L;
    private static String cachedSource = "bundled";
    private static List<RawRelease> cachedRaw = Collections.emptyList();

    private ReleaseHistoryClient() {}

    public static final class Entry {
        public final String version;
        public final String stage;
        public final String title;
        public final String bullets;
        public final String releaseUrl;
        public final String mainApkUrl;
        public final String liteApkUrl;

        public Entry(String version, String stage, String title, String bullets) {
            this(version, stage, title, bullets, RELEASES_PAGE + "/tag/v" + version, "", "");
        }

        public Entry(
                String version,
                String stage,
                String title,
                String bullets,
                String releaseUrl,
                String mainApkUrl,
                String liteApkUrl) {
            this.version = version;
            this.stage = stage;
            this.title = title;
            this.bullets = bullets;
            this.releaseUrl = releaseUrl;
            this.mainApkUrl = mainApkUrl;
            this.liteApkUrl = liteApkUrl;
        }
    }

    public static final class Result {
        public final String source;
        public final List<Entry> entries;

        public Result(String source, List<Entry> entries) {
            this.source = source;
            this.entries = entries;
        }
    }

    public static final class UpdateCheck {
        public static final int STATUS_UP_TO_DATE = 0;
        public static final int STATUS_AVAILABLE = 1;
        public static final int STATUS_FAILED = 2;

        public final int status;
        public final String source;
        public final Entry latest;

        public UpdateCheck(int status, String source, Entry latest) {
            this.status = status;
            this.source = source;
            this.latest = latest;
        }
    }

    /** 是否开启「进入 App 自动检查更新」（默认开启）。 */
    public static boolean autoCheckEnabled(Context ctx) {
        return ctx.getApplicationContext()
                .getSharedPreferences(PREFS_UPDATE, Context.MODE_PRIVATE)
                .getBoolean(KEY_AUTO_CHECK, true);
    }

    public static void setAutoCheckEnabled(Context ctx, boolean enabled) {
        ctx.getApplicationContext()
                .getSharedPreferences(PREFS_UPDATE, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_AUTO_CHECK, enabled)
                .apply();
    }

    public static boolean isVersionDismissed(Context ctx, String version) {
        if (version == null || version.isEmpty()) return false;
        String dismissed = ctx.getApplicationContext()
                .getSharedPreferences(PREFS_UPDATE, Context.MODE_PRIVATE)
                .getString(KEY_DISMISSED_VER, "");
        return version.equals(dismissed);
    }

    public static void dismissVersion(Context ctx, String version) {
        ctx.getApplicationContext()
                .getSharedPreferences(PREFS_UPDATE, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_DISMISSED_VER, version == null ? "" : version)
                .apply();
    }

    /** 语义化版本号对比：remote 严格大于 installed 时返回 true。 */
    public static boolean isNewerVersion(String remote, String installed) {
        if (remote == null || remote.trim().isEmpty()) return false;
        if (installed == null || installed.trim().isEmpty()) return true;
        String[] a = remote.trim().replaceFirst("^[vV]", "").split("\\.");
        String[] b = installed.trim().replaceFirst("^[vV]", "").split("\\.");
        int len = Math.max(a.length, b.length);
        for (int i = 0; i < len; i++) {
            int va = parseNumericPart(i < a.length ? a[i] : "0");
            int vb = parseNumericPart(i < b.length ? b[i] : "0");
            if (va != vb) return va > vb;
        }
        return false;
    }

    private static int parseNumericPart(String token) {
        StringBuilder digits = new StringBuilder();
        for (int i = 0; i < token.length(); i++) {
            char c = token.charAt(i);
            if (c >= '0' && c <= '9') digits.append(c);
            else break;
        }
        if (digits.length() == 0) return 0;
        try {
            return Integer.parseInt(digits.toString());
        } catch (NumberFormatException ignored) {
            return 0;
        }
    }

    /** 阻塞检查应用更新（应在后台线程调用），支持强制刷新。 */
    public static UpdateCheck checkForUpdates(String installedVersion, boolean prefersZh, boolean force) {
        Result result = fetch(prefersZh, force);
        if (result.entries.isEmpty()) {
            return new UpdateCheck(UpdateCheck.STATUS_FAILED, result.source, null);
        }
        Entry latest = result.entries.get(0);
        if (isNewerVersion(latest.version, installedVersion)) {
            return new UpdateCheck(UpdateCheck.STATUS_AVAILABLE, result.source, latest);
        }
        return new UpdateCheck(UpdateCheck.STATUS_UP_TO_DATE, result.source, latest);
    }

    private static final class RawRelease {
        final String version;
        final String stage;
        final String name;
        final String body;
        final String releaseUrl;
        final String mainApkUrl;
        final String liteApkUrl;

        RawRelease(
                String version,
                String stage,
                String name,
                String body,
                String releaseUrl,
                String mainApkUrl,
                String liteApkUrl) {
            this.version = version;
            this.stage = stage;
            this.name = name;
            this.body = body;
            this.releaseUrl = releaseUrl;
            this.mainApkUrl = mainApkUrl;
            this.liteApkUrl = liteApkUrl;
        }
    }

    /** 仅读取当前有效内存缓存（无网络 I/O）。 */
    public static Result cachedIfFresh(boolean prefersZh) {
        synchronized (CACHE_LOCK) {
            if (!cachedRaw.isEmpty() && (System.currentTimeMillis() - cachedAtMs) < CACHE_TTL_MS) {
                return new Result(cachedSource, formatEntries(cachedRaw, prefersZh));
            }
        }
        return null;
    }

    /** 阻塞拉取在线更新日志（应在后台线程调用）：服务器代理优先 -> GitHub 直连兜底。 */
    public static Result fetch(boolean prefersZh) {
        return fetch(prefersZh, false);
    }

    public static Result fetch(boolean prefersZh, boolean force) {
        if (!force) {
            Result fresh = cachedIfFresh(prefersZh);
            if (fresh != null) return fresh;
        }

        for (String endpoint : SERVER_ENDPOINTS) {
            String raw = httpGet(endpoint, "application/json", 5000, 7000);
            if (raw == null) continue;
            try {
                JSONObject obj = new JSONObject(raw);
                JSONArray arr = obj.optJSONArray("releases");
                List<RawRelease> parsed = parseRawList(arr);
                if (!parsed.isEmpty()) {
                    String src = "github".equals(obj.optString("source")) ? "github" : "server";
                    saveCache(src, parsed);
                    return new Result(src, formatEntries(parsed, prefersZh));
                }
            } catch (Exception ignored) {
                // 解析失败则继续尝试备用节点或 GitHub 直连。
            }
        }

        String ghRaw = httpGet(GITHUB_ENDPOINT, "application/vnd.github+json", 6000, 9000);
        if (ghRaw != null) {
            try {
                List<RawRelease> parsed = parseRawList(new JSONArray(ghRaw));
                if (!parsed.isEmpty()) {
                    saveCache("github", parsed);
                    return new Result("github", formatEntries(parsed, prefersZh));
                }
            } catch (Exception ignored) {
                // 直连解析异常则交由调用方回退本地内置日志。
            }
        }
        return new Result("bundled", Collections.emptyList());
    }

    private static void saveCache(String source, List<RawRelease> list) {
        synchronized (CACHE_LOCK) {
            cachedSource = source;
            cachedRaw = list;
            cachedAtMs = System.currentTimeMillis();
        }
    }

    private static String httpGet(String urlText, String accept, int connectMs, int readMs) {
        HttpURLConnection conn = null;
        try {
            conn = (HttpURLConnection) new URL(urlText).openConnection();
            conn.setRequestMethod("GET");
            conn.setConnectTimeout(connectMs);
            conn.setReadTimeout(readMs);
            conn.setRequestProperty("Accept", accept);
            conn.setRequestProperty("User-Agent", "PodHours-Android/3.2.0");
            if (conn.getResponseCode() != 200) return null;
            try (BufferedReader reader = new BufferedReader(
                    new InputStreamReader(conn.getInputStream(), StandardCharsets.UTF_8))) {
                StringBuilder sb = new StringBuilder();
                String line;
                while ((line = reader.readLine()) != null) {
                    sb.append(line).append('\n');
                }
                return sb.toString();
            }
        } catch (Exception ignored) {
            return null;
        } finally {
            if (conn != null) conn.disconnect();
        }
    }

    private static List<RawRelease> parseRawList(JSONArray array) {
        if (array == null) return Collections.emptyList();
        List<RawRelease> list = new ArrayList<>();
        for (int i = 0; i < array.length(); i++) {
            JSONObject item = array.optJSONObject(i);
            if (item == null || item.optBoolean("draft") || item.optBoolean("prerelease")) continue;
            String tag = item.optString("tag_name", "").trim();
            if (tag.isEmpty()) continue;
            String version = (tag.startsWith("v") || tag.startsWith("V")) ? tag.substring(1) : tag;
            String published = item.optString("published_at", "").trim();
            String stage = published.length() >= 7 ? published.substring(0, 7) : "GitHub";
            String name = item.optString("name", "").trim();
            String body = item.optString("body", "");
            String htmlUrl = item.optString("html_url", "").trim();
            if (!htmlUrl.startsWith("https://github.com/")) {
                htmlUrl = RELEASES_PAGE + "/tag/" + tag;
            }
            String mainUniversalUrl = "";
            String mainArm64Url = "";
            String mainArm32Url = "";
            String mainX8664Url = "";
            String mainX86Url = "";
            String liteUniversalUrl = "";
            String liteArm64Url = "";
            String liteArm32Url = "";
            String liteX8664Url = "";
            String liteX86Url = "";
            JSONArray assets = item.optJSONArray("assets");
            if (assets != null) {
                for (int j = 0; j < assets.length(); j++) {
                    JSONObject asset = assets.optJSONObject(j);
                    if (asset == null) continue;
                    String assetName = asset.optString("name", "").trim().toLowerCase(Locale.ROOT);
                    String assetUrl = asset.optString("browser_download_url", "").trim();
                    if (!assetUrl.startsWith("https://github.com/")) continue;
                    if (assetName.endsWith("-android-arm64-v8a-release.apk")) mainArm64Url = assetUrl;
                    else if (assetName.endsWith("-android-armeabi-v7a-release.apk")) mainArm32Url = assetUrl;
                    else if (assetName.endsWith("-android-x86_64-release.apk")) mainX8664Url = assetUrl;
                    else if (assetName.endsWith("-android-x86-release.apk")) mainX86Url = assetUrl;
                    else if (assetName.endsWith("-android-universal-release.apk")) mainUniversalUrl = assetUrl;
                    else if (assetName.endsWith("-android-lite-arm64-v8a-release.apk")) liteArm64Url = assetUrl;
                    else if (assetName.endsWith("-android-lite-armeabi-v7a-release.apk")) liteArm32Url = assetUrl;
                    else if (assetName.endsWith("-android-lite-x86_64-release.apk")) liteX8664Url = assetUrl;
                    else if (assetName.endsWith("-android-lite-x86-release.apk")) liteX86Url = assetUrl;
                    else if (assetName.endsWith("-android-lite-universal-release.apk")) liteUniversalUrl = assetUrl;
                }
            }
            String mainApkUrl = selectApkForDeviceAbi(mainArm64Url, mainArm32Url, mainX8664Url, mainX86Url, mainUniversalUrl);
            String liteApkUrl = selectApkForDeviceAbi(liteArm64Url, liteArm32Url, liteX8664Url, liteX86Url, liteUniversalUrl);
            if (mainApkUrl.isEmpty()) {
                mainApkUrl = RELEASES_PAGE + "/download/" + tag + "/PodHours-" + version + "-android-universal-release.apk";
            }
            if (liteApkUrl.isEmpty()) {
                liteApkUrl = RELEASES_PAGE + "/download/" + tag + "/PodHours-" + version + "-android-lite-universal-release.apk";
            }
            list.add(new RawRelease(version, stage, name, body, htmlUrl, mainApkUrl, liteApkUrl));
        }
        return list;
    }

    /** 严格按设备 Build.SUPPORTED_ABIS 优先顺序选择匹配架构 APK，x86/x86_64 绝不误选 ARM 安装包。 */
    private static String selectApkForDeviceAbi(
            String arm64Url, String arm32Url, String x8664Url, String x86Url, String universalUrl) {
        String[] abis = Build.SUPPORTED_ABIS;
        if (abis != null) {
            for (String raw : abis) {
                if (raw == null) continue;
                String abi = raw.trim().toLowerCase(Locale.ROOT);
                if ("arm64-v8a".equals(abi)) {
                    return firstNonEmpty(arm64Url, universalUrl);
                }
                if ("armeabi-v7a".equals(abi)) {
                    return firstNonEmpty(arm32Url, universalUrl);
                }
                if ("x86_64".equals(abi)) {
                    return firstNonEmpty(x8664Url, universalUrl);
                }
                if ("x86".equals(abi)) {
                    return firstNonEmpty(x86Url, universalUrl);
                }
            }
        }
        return universalUrl == null ? "" : universalUrl;
    }

    private static String firstNonEmpty(String primary, String fallback) {
        return (primary != null && !primary.isEmpty()) ? primary : (fallback == null ? "" : fallback);
    }

    private static List<Entry> formatEntries(List<RawRelease> rawList, boolean prefersZh) {
        List<Entry> out = new ArrayList<>(rawList.size());
        for (RawRelease rel : rawList) {
            String title = rel.name.isEmpty() ? ("PodHours v" + rel.version) : rel.name;
            String bullets = parseBulletsForLocale(rel.body, prefersZh);
            out.add(new Entry(rel.version, rel.stage, title, bullets, rel.releaseUrl, rel.mainApkUrl, rel.liteApkUrl));
        }
        return out;
    }

    private static boolean isTrustedGitHubHost(String host) {
        if (host == null || host.isEmpty()) return false;
        String lower = host.toLowerCase(Locale.ROOT);
        return "github.com".equals(lower)
                || lower.endsWith(".github.com")
                || lower.endsWith(".githubusercontent.com");
    }

    /** 探测 GitHub Release 资产直链是否可达（支持 302 跳转至 githubusercontent 对象存储）。 */
    public static boolean canDirectDownload(String urlText) {
        if (urlText == null || !urlText.startsWith("https://github.com/")) return false;
        HttpURLConnection conn = null;
        try {
            conn = (HttpURLConnection) new URL(urlText).openConnection();
            conn.setInstanceFollowRedirects(true);
            conn.setConnectTimeout(4000);
            conn.setReadTimeout(4500);
            conn.setRequestMethod("GET");
            conn.setRequestProperty("Range", "bytes=0-0");
            conn.setRequestProperty("User-Agent", "PodHours-Android");
            int code = conn.getResponseCode();
            if (code < 200 || code >= 300) return false;
            return isTrustedGitHubHost(conn.getURL().getHost());
        } catch (Exception ignored) {
            return false;
        } finally {
            if (conn != null) conn.disconnect();
        }
    }

    /** 先探测直连 GitHub 下载 APK，不可达或受限时自动跳转对应 Release 页面。 */
    public static void downloadOrOpenRelease(Activity activity, ExecutorService executor, Entry entry, boolean isLite) {
        if (activity == null || executor == null || entry == null) return;
        String releaseUrl = (entry.releaseUrl == null || entry.releaseUrl.isEmpty())
                ? (RELEASES_PAGE + "/tag/v" + entry.version)
                : entry.releaseUrl;
        String assetUrl = isLite ? entry.liteApkUrl : entry.mainApkUrl;
        String parsedName = Uri.parse(assetUrl).getLastPathSegment();
        String fileName = (parsedName != null && parsedName.endsWith(".apk"))
                ? parsedName
                : ("PodHours-" + entry.version + (isLite ? "-android-lite-universal-release.apk" : "-android-universal-release.apk"));

        Toast.makeText(activity, "正在探测 GitHub 直连下载…", Toast.LENGTH_SHORT).show();
        executor.execute(() -> {
            boolean directOk = canDirectDownload(assetUrl);
            activity.runOnUiThread(() -> {
                if (activity.isFinishing() || activity.isDestroyed()) return;
                if (directOk) {
                    if (enqueueApkDownload(activity, assetUrl, fileName)) {
                        Toast.makeText(activity, "已开始直连 GitHub 下载安装包", Toast.LENGTH_LONG).show();
                        return;
                    }
                    openUriFallback(activity, assetUrl);
                    return;
                }
                Toast.makeText(activity, "未能直连 GitHub 下载，已跳转 Release 页面", Toast.LENGTH_LONG).show();
                openUriFallback(activity, releaseUrl);
            });
        });
    }

    private static boolean enqueueApkDownload(Context context, String assetUrl, String fileName) {
        try {
            DownloadManager dm = (DownloadManager) context.getSystemService(Context.DOWNLOAD_SERVICE);
            if (dm == null) return false;
            DownloadManager.Request req = new DownloadManager.Request(Uri.parse(assetUrl))
                    .setTitle(fileName)
                    .setDescription("PodHours GitHub Release")
                    .setMimeType("application/vnd.android.package-archive")
                    .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                    .setAllowedOverMetered(true);
            if (Build.VERSION.SDK_INT >= 29) {
                req.setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, fileName);
            } else {
                req.setDestinationInExternalFilesDir(context, Environment.DIRECTORY_DOWNLOADS, fileName);
            }
            dm.enqueue(req);
            return true;
        } catch (Exception ignored) {
            return false;
        }
    }

    private static void openUriFallback(Activity activity, String url) {
        try {
            activity.startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url)));
        } catch (ActivityNotFoundException ignored) { }
    }

    private static String parseBulletsForLocale(String body, boolean prefersZh) {
        if (body == null || body.trim().isEmpty()) return "";
        String[] rawLines = body.replace("\r\n", "\n").split("\n");
        List<String> headings = new ArrayList<>();
        List<List<String>> sections = new ArrayList<>();
        String currentHeading = "";
        List<String> currentLines = new ArrayList<>();
        for (String line : rawLines) {
            String trimmed = line.trim();
            if (trimmed.startsWith("### ")) {
                if (!currentLines.isEmpty()) {
                    headings.add(currentHeading);
                    sections.add(currentLines);
                }
                currentHeading = trimmed.substring(4).trim().toLowerCase(Locale.ROOT);
                currentLines = new ArrayList<>();
            } else {
                currentLines.add(trimmed);
            }
        }
        if (!currentLines.isEmpty()) {
            headings.add(currentHeading);
            sections.add(currentLines);
        }

        List<String> chosen = null;
        int namedCount = 0;
        for (String h : headings) {
            if (!h.isEmpty()) namedCount++;
        }
        if (namedCount >= 2) {
            for (int i = 0; i < headings.size(); i++) {
                String h = headings.get(i);
                if (h.isEmpty()) continue;
                boolean hit = prefersZh
                        ? (h.contains("中文") || h.contains("简体") || h.contains("繁體"))
                        : (h.contains("english") || "en".equals(h));
                if (hit) {
                    chosen = sections.get(i);
                    break;
                }
            }
            if (chosen == null) {
                for (int i = 0; i < headings.size(); i++) {
                    if (!headings.get(i).isEmpty()) {
                        chosen = sections.get(i);
                        break;
                    }
                }
            }
        }
        if (chosen == null) {
            chosen = new ArrayList<>();
            for (String l : rawLines) chosen.add(l.trim());
        }

        StringBuilder sb = new StringBuilder();
        for (String line : chosen) {
            if (line.isEmpty() || line.startsWith("## ") || line.startsWith("# ") || "---".equals(line)) continue;
            String text = (line.startsWith("- ") || line.startsWith("* ")) ? line.substring(2).trim() : line;
            text = text.replace("**", "").replace("`", "").trim();
            if (text.isEmpty()) continue;
            if (sb.length() > 0) sb.append('\n');
            sb.append("• ").append(text);
        }
        return sb.toString();
    }
}
