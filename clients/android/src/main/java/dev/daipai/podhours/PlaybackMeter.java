package dev.daipai.podhours;

import android.content.Context;
import android.content.SharedPreferences;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import java.util.ArrayList;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/**
 * 纯原生本机耳机佩戴计时与持久化记录器（零 WebView 依赖）：
 * 按音频输出路由与媒体音量比例估算参考声级并保存到本机，支持一键汇入原生聆听报告。
 */
final class PlaybackMeter {
    interface Listener {
        void onTick(Status status);
    }

    static final class Status {
        final boolean running;
        final boolean playing;
        final long activeSeconds;
        final String activeDevice;
        final double estimatedDb;
        final int savedCount;
        final long savedSeconds;

        Status(boolean running, boolean playing, long activeSeconds, String activeDevice,
               double estimatedDb, int savedCount, long savedSeconds) {
            this.running = running;
            this.playing = playing;
            this.activeSeconds = activeSeconds;
            this.activeDevice = activeDevice;
            this.estimatedDb = estimatedDb;
            this.savedCount = savedCount;
            this.savedSeconds = savedSeconds;
        }
    }

    private static final long INTERVAL_MS = 1000;
    private static final long MIN_PERSIST_MS = 15_000;
    private static final int MAX_STORED_SESSIONS = 500;
    private static final String PREFS_NAME = "podhours_local_sessions";
    private static final String KEY_SESSIONS = "sessions_json";

    private final Context context;
    private final AudioManager audio;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable sampleTask = this::sample;

    private Listener listener;
    private boolean running;
    private boolean playing;
    private long sampledAt;
    private long activeMillis;
    private long segmentStartEpoch;
    private long segmentActiveMs;
    private double segmentDbWeighted;
    private String activeDevice = "";
    private double estimatedDb = 66.0;
    // 内存缓存已保存记录与累计秒数，避免每秒定时采样在主线程重复解析最多 500 条 JSON
    private JSONArray cachedSessions;
    private int cachedCount;
    private long cachedSavedSeconds;

    PlaybackMeter(Context context, AudioManager audio) {
        this.context = context.getApplicationContext();
        this.audio = audio;
    }

    void setListener(Listener listener) {
        this.listener = listener;
        emit();
    }

    boolean isRunning() {
        return running;
    }

    void start() {
        if (audio == null || running) return;
        running = true;
        sampledAt = SystemClock.elapsedRealtime();
        sample();
    }

    void stop() {
        if (!running) return;
        handler.removeCallbacks(sampleTask);
        accumulate(SystemClock.elapsedRealtime());
        flushSegment(activeDevice);
        running = false;
        playing = false;
        emit();
    }

    void clearAll() {
        stop();
        activeMillis = 0;
        cachedSessions = new JSONArray();
        cachedCount = 0;
        cachedSavedSeconds = 0;
        prefs().edit().remove(KEY_SESSIONS).apply();
        emit();
    }

    Status currentStatus() {
        refreshDeviceSnapshot();
        ensureCacheLoaded();
        return new Status(running, playing, activeMillis / 1000L, activeDevice, estimatedDb, cachedCount, cachedSavedSeconds);
    }

    List<ListeningModels.Session> exportSessions() {
        flushSegment(activeDevice);
        ensureCacheLoaded();
        List<ListeningModels.Session> list = new ArrayList<>(cachedSessions.length());
        for (int i = 0; i < cachedSessions.length(); i++) {
            JSONObject o = cachedSessions.optJSONObject(i);
            if (o == null) continue;
            long s = o.optLong("start", 0);
            long e = o.optLong("end", 0);
            boolean measured = o.optBoolean("measured", false);
            double db = measured ? o.optDouble("db", Double.NaN) : Double.NaN;
            if (s > 0 && e > s) {
                list.add(new ListeningModels.Session(
                        s, e, db, o.optString("name", "Android 耳机"),
                        o.optString("source", "Android 本机记录"), measured));
            }
        }
        return list;
    }

    private void refreshDeviceSnapshot() {
        if (audio == null) {
            activeDevice = "";
            return;
        }
        AudioDeviceInfo hp = new AudioOutputs(audio).activeHeadphone();
        if (hp != null) {
            String prod = hp.getProductName() == null ? "" : hp.getProductName().toString().trim();
            activeDevice = prod.isEmpty() ? "蓝牙 / 有线耳机" : prod;
        } else {
            activeDevice = "";
        }
        int maxVol = Math.max(1, audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC));
        int curVol = Math.max(0, audio.getStreamVolume(AudioManager.STREAM_MUSIC));
        double ratio = Math.min(1.0, Math.max(0.0, (double) curVol / maxVol));
        estimatedDb = Math.round((48.0 + ratio * 46.0) * 10.0) / 10.0;
    }

    private void sample() {
        long now = SystemClock.elapsedRealtime();
        String prevDevice = activeDevice;
        // 先将本周期播放计入旧设备，再刷新新路由并按需落盘，避免切耳机后旧记录归属错位
        accumulate(now);
        refreshDeviceSnapshot();
        boolean hasHeadphone = !activeDevice.isEmpty();
        boolean activeHeadphoneAudio = audio != null && hasHeadphone && audio.isMusicActive();
        if (playing && (!activeHeadphoneAudio || !prevDevice.equals(activeDevice))) {
            flushSegment(prevDevice);
        }
        playing = activeHeadphoneAudio;
        if (playing && segmentStartEpoch == 0) segmentStartEpoch = System.currentTimeMillis();
        sampledAt = now;
        emit();
        if (running) handler.postDelayed(sampleTask, INTERVAL_MS);
    }

    private void accumulate(long now) {
        if (!playing) return;
        long delta = Math.max(0, Math.min(now - sampledAt, INTERVAL_MS * 3));
        activeMillis += delta;
        segmentActiveMs += delta;
        segmentDbWeighted += estimatedDb * delta;
    }

    private void flushSegment(String deviceName) {
        if (segmentActiveMs >= MIN_PERSIST_MS && segmentStartEpoch > 0) {
            long endEpoch = segmentStartEpoch + segmentActiveMs;
            double avgDb = Math.round((segmentDbWeighted / segmentActiveMs) * 10.0) / 10.0;
            String dev = (deviceName == null || deviceName.isEmpty()) ? AudioOutputs.host() + " 耳机" : deviceName;
            ensureCacheLoaded();
            try {
                // 本机音量比例换算为估算参考分贝，显式标记 measured=false 避免混入实测健康分析
                cachedSessions.put(new JSONObject()
                        .put("start", segmentStartEpoch)
                        .put("end", endEpoch)
                        .put("db", avgDb)
                        .put("measured", false)
                        .put("name", dev)
                        .put("source", "Android 本机记录 (" + Build.MODEL + ")"));
                if (cachedSessions.length() > MAX_STORED_SESSIONS) {
                    JSONArray trimmed = new JSONArray();
                    for (int i = cachedSessions.length() - MAX_STORED_SESSIONS; i < cachedSessions.length(); i++) {
                        trimmed.put(cachedSessions.get(i));
                    }
                    cachedSessions = trimmed;
                }
                recomputeCacheTotals();
                prefs().edit().putString(KEY_SESSIONS, cachedSessions.toString()).apply();
            } catch (JSONException ignored) { }
        }
        segmentStartEpoch = 0;
        segmentActiveMs = 0;
        segmentDbWeighted = 0;
    }

    private void ensureCacheLoaded() {
        if (cachedSessions != null) return;
        cachedSessions = readStoredJson();
        recomputeCacheTotals();
    }

    private void recomputeCacheTotals() {
        long seconds = 0;
        int len = cachedSessions == null ? 0 : cachedSessions.length();
        for (int i = 0; i < len; i++) {
            JSONObject row = cachedSessions.optJSONObject(i);
            if (row == null) continue;
            long delta = row.optLong("end", 0) - row.optLong("start", 0);
            if (delta > 0) seconds += delta / 1000L;
        }
        cachedCount = len;
        cachedSavedSeconds = seconds;
    }

    private void emit() {
        if (listener != null) listener.onTick(currentStatus());
    }

    private SharedPreferences prefs() {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
    }

    private JSONArray readStoredJson() {
        try {
            return new JSONArray(prefs().getString(KEY_SESSIONS, "[]"));
        } catch (JSONException e) {
            return new JSONArray();
        }
    }
}
