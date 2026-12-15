package dev.daipai.podhours;

import android.content.Context;
import android.content.SharedPreferences;
import java.io.BufferedReader;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicLong;
import org.json.JSONArray;
import org.json.JSONObject;

/**
 * 纯原生公开排行榜 HTTP 客户端：
 * 优先请求主域名 https://podhours.daipai.dev，失败或 404/405 自动切换到备用 API 域名 podhours-api.daipai.dev。
 */
public final class LeaderboardClient {
    private static final String[] ORIGINS = {
            "https://podhours.daipai.dev",
            "https://podhours-api.daipai.dev"
    };
    private static final String PREFS = "podhours_leaderboard";
    private static final String KEY_TOKEN = "entry_token";
    private static final String KEY_NICKNAME = "nickname";
    private static final String KEY_AUTO_SYNC = "auto_sync";
    // 统一串行化全部榜单写操作（参榜、自动同步、退出删除），彻底消除跨线程池并发竞态
    private static final ExecutorService MUTATION_EXECUTOR = Executors.newSingleThreadExecutor();
    private static final Object MUTATION_LOCK = new Object();
    private static final AtomicLong OPT_OUT_EPOCH = new AtomicLong(0L);

    public static final class Entry {
        public final int rank;
        public final String nickname;
        public final int minutes;

        public Entry(int rank, String nickname, int minutes) {
            this.rank = rank;
            this.nickname = nickname;
            this.minutes = minutes;
        }
    }

    public static final class BoardResult {
        public final String periodLabel;
        public final int participants;
        public final int avgMinutes;
        public final int medianMinutes;
        public final int p90Minutes;
        public final List<Entry> entries;

        public BoardResult(String periodLabel, int participants, int avgMinutes,
                           int medianMinutes, int p90Minutes, List<Entry> entries) {
            this.periodLabel = periodLabel;
            this.participants = participants;
            this.avgMinutes = avgMinutes;
            this.medianMinutes = medianMinutes;
            this.p90Minutes = p90Minutes;
            this.entries = entries;
        }
    }

    public static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    public static String savedNickname(Context context) {
        return prefs(context).getString(KEY_NICKNAME, "");
    }

    public static String savedToken(Context context) {
        return prefs(context).getString(KEY_TOKEN, "");
    }

    public static boolean autoSyncEnabled(Context context) {
        return prefs(context).getBoolean(KEY_AUTO_SYNC, false);
    }

    public static void setAutoSync(Context context, boolean enabled) {
        prefs(context).edit().putBoolean(KEY_AUTO_SYNC, enabled).apply();
    }

    public static long currentMutationEpoch() {
        return OPT_OUT_EPOCH.get();
    }

    /** 将参榜或退出操作提交到全局唯一串行写队列，避免自动同步与退出删除并发打架。 */
    public static void runSerialized(Runnable task) {
        if (task != null) MUTATION_EXECUTOR.execute(task);
    }

    /** 在统一串行队列中执行自动同步：退出或关闭开关后立即放弃，绝不重新生成凭据上榜。 */
    public static void enqueueAutoSync(
            Context context, String nickname, int weekMin, int monthMin, int yearMin, long capturedEpoch) {
        final Context appCtx = context.getApplicationContext();
        MUTATION_EXECUTOR.execute(() -> {
            synchronized (MUTATION_LOCK) {
                if (OPT_OUT_EPOCH.get() != capturedEpoch) return;
                if (!autoSyncEnabled(appCtx) || savedToken(appCtx).isEmpty()) return;
                try {
                    submitEntryLocked(appCtx, nickname, weekMin, monthMin, yearMin, false);
                } catch (Exception ignored) { }
            }
        });
    }

    public static BoardResult fetchBoard(String period) throws Exception {
        JSONObject board = requestJson("GET", "/api/v2/board/" + period, null, null);
        JSONObject insights = null;
        try { insights = requestJson("GET", "/api/v2/insights", null, null); } catch (Exception ignored) { }

        List<Entry> list = new ArrayList<>();
        JSONArray arr = board.optJSONArray("entries");
        if (arr != null) {
            for (int i = 0; i < arr.length() && i < 60; i++) {
                JSONObject o = arr.optJSONObject(i);
                if (o != null) {
                    list.add(new Entry(o.optInt("rank", i + 1), o.optString("nickname", "匿名用户"), o.optInt("minutes", 0)));
                }
            }
        }
        JSONObject pStat = insights != null && insights.optJSONObject("periods") != null
                ? insights.optJSONObject("periods").optJSONObject(period) : null;
        int participants = pStat != null ? pStat.optInt("participants", list.size()) : list.size();
        int avg = pStat != null ? (int) Math.round(pStat.optDouble("averageMinutes", 0)) : 0;
        int med = pStat != null ? (int) Math.round(pStat.optDouble("medianMinutes", 0)) : 0;
        int p90 = pStat != null ? (int) Math.round(pStat.optDouble("p90Minutes", 0)) : 0;
        return new BoardResult(board.optString("period", period), participants, avg, med, p90, list);
    }

    private static String ensureToken(Context context) {
        String existing = savedToken(context);
        if (existing.length() >= 64) return existing;
        final String alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-";
        java.security.SecureRandom rng = new java.security.SecureRandom();
        StringBuilder sb = new StringBuilder(72);
        for (int i = 0; i < 72; i++) sb.append(alphabet.charAt(rng.nextInt(alphabet.length())));
        String generated = sb.toString();
        prefs(context).edit().putString(KEY_TOKEN, generated).commit();
        return generated;
    }

    public static void submitEntry(Context context, String nickname, int weekMin, int monthMin, int yearMin) throws Exception {
        synchronized (MUTATION_LOCK) {
            submitEntryLocked(context.getApplicationContext(), nickname, weekMin, monthMin, yearMin, true);
        }
    }

    private static void submitEntryLocked(
            Context context, String nickname, int weekMin, int monthMin, int yearMin, boolean allowCreateToken) throws Exception {
        String token = allowCreateToken ? ensureToken(context) : savedToken(context);
        if (token.isEmpty()) return;
        JSONObject periodsObj = requestJson("GET", "/api/v2/periods", null, null).optJSONObject("periods");
        if (periodsObj == null) throw new Exception("无法获取当前榜单周期");
        JSONObject results = new JSONObject()
                .put("week", new JSONObject().put("period", periodsObj.getString("week")).put("minutes", Math.max(0, weekMin)))
                .put("month", new JSONObject().put("period", periodsObj.getString("month")).put("minutes", Math.max(0, monthMin)))
                .put("year", new JSONObject().put("period", periodsObj.getString("year")).put("minutes", Math.max(0, yearMin)));
        JSONObject payload = new JSONObject()
                .put("nickname", nickname)
                .put("results", results);
        requestJson("PUT", "/api/v2/entry", payload.toString(), token);
        prefs(context).edit().putString(KEY_NICKNAME, nickname).commit();
    }

    public static void deleteEntry(Context context) throws Exception {
        Context appCtx = context.getApplicationContext();
        // 优先推进退出代数并关闭自动同步，确保队列中待执行的自动同步立即作废
        OPT_OUT_EPOCH.incrementAndGet();
        prefs(appCtx).edit().putBoolean(KEY_AUTO_SYNC, false).commit();
        synchronized (MUTATION_LOCK) {
            String token = savedToken(appCtx);
            if (token.isEmpty()) return;
            requestJson("DELETE", "/api/v2/entry", null, token);
            prefs(appCtx).edit().remove(KEY_TOKEN).putBoolean(KEY_AUTO_SYNC, false).commit();
        }
    }

    private static JSONObject requestJson(String method, String path, String body, String token) throws Exception {
        Exception last = null;
        for (String origin : ORIGINS) {
            HttpURLConnection conn = null;
            try {
                conn = (HttpURLConnection) new URL(origin + path).openConnection();
                conn.setRequestMethod(method);
                conn.setConnectTimeout(8000);
                conn.setReadTimeout(8000);
                conn.setRequestProperty("Accept", "application/json");
                if (token != null && !token.isEmpty()) {
                    conn.setRequestProperty("Authorization", "Bearer " + token);
                }
                if (body != null) {
                    conn.setDoOutput(true);
                    conn.setRequestProperty("Content-Type", "application/json; charset=utf-8");
                    try (OutputStream os = conn.getOutputStream()) {
                        os.write(body.getBytes(StandardCharsets.UTF_8));
                    }
                }
                int code = conn.getResponseCode();
                if (code >= 200 && code < 300) {
                    String raw = readAll(conn.getInputStream());
                    return raw.trim().isEmpty() ? new JSONObject() : new JSONObject(raw);
                }
                last = new Exception("HTTP " + code);
            } catch (Exception err) {
                last = err;
            } finally {
                if (conn != null) conn.disconnect();
            }
        }
        throw last != null ? last : new Exception("无法连接榜单服务");
    }

    private static String readAll(InputStream in) throws Exception {
        if (in == null) return "";
        StringBuilder sb = new StringBuilder();
        try (BufferedReader br = new BufferedReader(new InputStreamReader(in, StandardCharsets.UTF_8))) {
            String line;
            while ((line = br.readLine()) != null) sb.append(line);
        }
        return sb.toString();
    }
}
