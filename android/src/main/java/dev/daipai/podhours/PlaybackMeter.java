package dev.daipai.podhours;

import android.media.AudioManager;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.webkit.WebView;
import androidx.webkit.JavaScriptReplyProxy;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;
import java.util.Collections;
import org.json.JSONException;
import org.json.JSONObject;

/** 用户主动开启的前台媒体计时。系统只提供播放状态，计时结果与健康记录分开。 */
final class PlaybackMeter {
    private static final long INTERVAL_MS = 1000;
    private final AudioManager audio;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable sample = this::sample;
    private JavaScriptReplyProxy client;
    private boolean foreground;
    private boolean playing;
    private long sampledAt;
    private long activeMillis;

    PlaybackMeter(AudioManager audio) {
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
                        clear();
                        send(reply);
                    } else if ("status".equals(action)) {
                        send(reply);
                    }
                });
    }

    void setForeground(boolean active) {
        foreground = active;
        if (!active) stop();
    }

    private void sample() {
        long now = SystemClock.elapsedRealtime();
        accumulate(now);
        sampledAt = now;
        playing = audio.isMusicActive();
        send(client);
        handler.postDelayed(sample, INTERVAL_MS);
    }

    private void accumulate(long now) {
        // 卡顿或设备休眠导致漏采时，不把整段未知时长计入播放。
        if (playing) activeMillis += Math.min(now - sampledAt, INTERVAL_MS);
    }

    void stop() {
        if (client == null) return;
        handler.removeCallbacks(sample);
        accumulate(SystemClock.elapsedRealtime());
        playing = false;
        JavaScriptReplyProxy previous = client;
        client = null;
        send(previous);
    }

    void clear() {
        handler.removeCallbacks(sample);
        client = null;
        playing = false;
        activeMillis = 0;
    }

    private void send(JavaScriptReplyProxy reply) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        try {
            reply.postMessage(new JSONObject()
                    .put("host", AudioOutputs.host())
                    .put("running", client != null)
                    .put("playing", playing)
                    .put("seconds", activeMillis / 1000)
                    .toString());
        } catch (JSONException error) {
            throw new IllegalStateException(error);
        }
    }
}
