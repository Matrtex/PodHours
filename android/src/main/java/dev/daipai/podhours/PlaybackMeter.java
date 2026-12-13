package dev.daipai.podhours;

import android.content.Context;
import android.content.SharedPreferences;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.webkit.WebView;
import androidx.webkit.JavaScriptReplyProxy;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;
import java.util.Collections;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/**
 * 本机耳机聆听计时与轻量持久化记录器。
 * Android 未向第三方公开系统 Sound Dose 分贝记录，因此按音频输出路由与媒体音量比例估算参考响度并保存在本机。
 */
final class PlaybackMeter {
    private static final long INTERVAL_MS = 1000;
    private static final long MIN_PERSIST_MS = 15_000;
    private static final int MAX_STORED_SESSIONS = 500;
    private static final String PREFS_NAME = "podhours_local_sessions";
    private static final String KEY_SESSIONS = "sessions_json";

    private final Context context;
    private final AudioManager audio;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable sample = this::sample;

    private JavaScriptReplyProxy client;
    private boolean foreground;
    private boolean playing;
    private long sampledAt;
    private long activeMillis;

    private long segmentStartEpoch;
    private long segmentActiveMs;
    private double segmentDbWeighted;
    private String activeDevice = "";
    private double estimatedDb = 66.0;

    PlaybackMeter(Context context, AudioManager audio) {
        this.context = context.getApplicationContext();
        this.audio = audio;
    }

    void install(WebView webView, String origin, WorkspaceLock lock) {
        if (audio == null || !WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        WebViewCompat.addWebMessageListener(webView, "PodHoursPlayback", Collections.singleton(origin),
                (web, message, source, mainFrame, reply) -> {
                    if (!mainFrame || !origin.equals(source.toString()) || !foreground || lock.isLocked()) return;
                    String action = message.getData();
                    if ("start".equals(action) && client == null) {
                        client = reply;
                        sample();
                    } else if ("stop".equals(action)) {
                        stop();
                    } else if ("reset".equals(action)) {
                        clearAll();
                        send(reply);
                    } else if ("export".equals(action)) {
                        flushSegment();
                        sendSessions(reply);
                    } else if ("status".equals(action)) {
                        refreshDeviceSnapshot();
                        send(reply);
                    }
                });
    }

    void setForeground(boolean active) {
        foreground = active;
        if (!active) stop();
    }

    private void refreshDeviceSnapshot() {
        AudioOutputs outputs = new AudioOutputs(audio);
        AudioDeviceInfo headphone = outputs.listeningDevice();
        if (headphone != null) {
            String prod = headphone.getProductName() == null ? "" : headphone.getProductName().toString().trim();
            activeDevice = prod.isEmpty() ? "Bluetooth Headphones" : prod;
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
        refreshDeviceSnapshot();
        boolean switchedDevice = playing && !prevDevice.equals(activeDevice);
        if (switchedDevice) {
            flushSegment();
        }
        accumulate(now);
        sampledAt = now;
        boolean nowPlaying = audio.isMusicActive();
        if (playing && !nowPlaying) {
            flushSegment();
        }
        playing = nowPlaying;
        if (playing && segmentStartEpoch == 0L) {
            segmentStartEpoch = System.currentTimeMillis();
        }
        send(client);
        handler.postDelayed(sample, INTERVAL_MS);
    }

    private void accumulate(long now) {
        if (!playing) return;
        long delta = Math.min(Math.max(0L, now - sampledAt), INTERVAL_MS);
        activeMillis += delta;
        segmentActiveMs += delta;
        segmentDbWeighted += estimatedDb * delta;
        // 每累计 5 分钟自动落盘一段，防止异常退出丢失长时聆听数据。
        if (segmentActiveMs >= 300_000L) {
            flushSegment();
            segmentStartEpoch = System.currentTimeMillis();
        }
    }

    private void flushSegment() {
        if (segmentStartEpoch <= 0L || segmentActiveMs < MIN_PERSIST_MS) {
            segmentStartEpoch = 0L;
            segmentActiveMs = 0L;
            segmentDbWeighted = 0.0;
            return;
        }
        long start = segmentStartEpoch;
        long end = Math.max(start + segmentActiveMs, System.currentTimeMillis());
        double avgDb = Math.round((segmentDbWeighted / Math.max(1L, segmentActiveMs)) * 10.0) / 10.0;
        String devName = activeDevice.isEmpty() ? (AudioOutputs.host() + " Speaker") : activeDevice;
        saveSession(start, end, avgDb, devName);
        segmentStartEpoch = 0L;
        segmentActiveMs = 0L;
        segmentDbWeighted = 0.0;
    }

    private void saveSession(long start, long end, double db, String deviceName) {
        try {
            JSONArray array = readStoredSessions();
            JSONObject item = new JSONObject()
                    .put("start", start)
                    .put("end", end)
                    .put("db", db)
                    .put("name", deviceName)
                    .put("manufacturer", android.os.Build.MANUFACTURER)
                    .put("model", android.os.Build.MODEL)
                    .put("source", "Android AudioManager (Estimated)");
            array.put(item);
            if (array.length() > MAX_STORED_SESSIONS) {
                JSONArray trimmed = new JSONArray();
                for (int i = array.length() - MAX_STORED_SESSIONS; i < array.length(); i++) {
                    trimmed.put(array.get(i));
                }
                array = trimmed;
            }
            prefs().edit().putString(KEY_SESSIONS, array.toString()).apply();
        } catch (JSONException ignored) {
            // 持久化序列化失败时跳过本次写入。
        }
    }

    private SharedPreferences prefs() {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE);
    }

    private JSONArray readStoredSessions() {
        String raw = prefs().getString(KEY_SESSIONS, "[]");
        try {
            return new JSONArray(raw);
        } catch (JSONException error) {
            return new JSONArray();
        }
    }

    void stop() {
        if (client == null) return;
        handler.removeCallbacks(sample);
        accumulate(SystemClock.elapsedRealtime());
        flushSegment();
        playing = false;
        JavaScriptReplyProxy previous = client;
        client = null;
        send(previous);
    }

    void clear() {
        handler.removeCallbacks(sample);
        flushSegment();
        client = null;
        playing = false;
        activeMillis = 0;
    }

    private void clearAll() {
        clear();
        prefs().edit().remove(KEY_SESSIONS).apply();
    }

    private void send(JavaScriptReplyProxy reply) {
        if (reply == null || !WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        JSONArray stored = readStoredSessions();
        long savedSeconds = 0;
        for (int i = 0; i < stored.length(); i++) {
            JSONObject row = stored.optJSONObject(i);
            if (row == null) continue;
            long delta = row.optLong("end", 0) - row.optLong("start", 0);
            if (delta > 0) savedSeconds += delta / 1000L;
        }
        try {
            reply.postMessage(new JSONObject()
                    .put("host", AudioOutputs.host())
                    .put("running", client != null)
                    .put("playing", playing)
                    .put("seconds", activeMillis / 1000L)
                    .put("activeDevice", activeDevice)
                    .put("estimatedDb", estimatedDb)
                    .put("savedCount", stored.length())
                    .put("savedSeconds", savedSeconds)
                    .toString());
        } catch (JSONException error) {
            throw new IllegalStateException(error);
        }
    }

    private void sendSessions(JavaScriptReplyProxy reply) {
        if (reply == null || !WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        try {
            reply.postMessage(new JSONObject()
                    .put("type", "sessions")
                    .put("host", AudioOutputs.host())
                    .put("sessions", readStoredSessions())
                    .toString());
        } catch (JSONException error) {
            throw new IllegalStateException(error);
        }
    }
}
