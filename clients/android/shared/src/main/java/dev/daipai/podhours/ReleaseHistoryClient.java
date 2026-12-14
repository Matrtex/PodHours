package dev.daipai.podhours;

import android.content.Context;
import android.content.SharedPreferences;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Locale;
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

        public Entry(String version, String stage, String title, String bullets) {
            this.version = version;
            this.stage = stage;
            this.title = title;
            this.bullets = bullets;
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

        RawRelease(String version, String stage, String name, String body) {
            this.version = version;
            this.stage = stage;
            this.name = name;
            this.body = body;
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
            list.add(new RawRelease(version, stage, name, body));
        }
        return list;
    }

    private static List<Entry> formatEntries(List<RawRelease> rawList, boolean prefersZh) {
        List<Entry> out = new ArrayList<>(rawList.size());
        for (RawRelease rel : rawList) {
            String title = rel.name.isEmpty() ? ("PodHours v" + rel.version) : rel.name;
            String bullets = parseBulletsForLocale(rel.body, prefersZh);
            out.add(new Entry(rel.version, rel.stage, title, bullets));
        }
        return out;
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
