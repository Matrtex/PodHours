package dev.daipai.podhours.wear;

import android.media.AudioDeviceInfo;
import android.media.AudioFocusRequest;
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioRouting;
import android.media.AudioTrack;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import dev.daipai.podhours.AudioOutputs;
import java.util.function.Consumer;

/** 两秒轻柔试听。静音启动，核对路由后才发声，切换设备或失去焦点立即释放。 */
final class HeadphoneTone {
    enum Mode { LEFT, RIGHT, SWEEP }
    private static final int RATE = 24000;
    private final AudioManager audio;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final AudioFocusRequest focus = new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            .setAudioAttributes(AudioOutputs.MEDIA)
            .setOnAudioFocusChangeListener(event -> {
                if (event < 0) finish(false);
            })
            .build();
    private AudioTrack track;
    private Consumer<Boolean> completion;

    HeadphoneTone(AudioManager audio) {
        this.audio = audio;
    }

    void play(AudioDeviceInfo device, Mode mode, Consumer<Boolean> completed) {
        stop();
        if (device == null || audio == null || audio.requestAudioFocus(focus) != AudioManager.AUDIOFOCUS_REQUEST_GRANTED) {
            completed.accept(false);
            return;
        }
        completion = completed;
        try {
            short[] samples = samples(mode);
            track = new AudioTrack.Builder()
                    .setAudioAttributes(AudioOutputs.MEDIA)
                    .setAudioFormat(new AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(RATE)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                            .build())
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .setBufferSizeInBytes(samples.length * Short.BYTES)
                    .build();
            if (!track.setPreferredDevice(device)
                    || track.write(samples, 0, samples.length) != samples.length
                    || track.setVolume(0) != AudioTrack.SUCCESS) {
                finish(false);
                return;
            }
            AudioTrack current = track;
            current.addOnRoutingChangedListener((AudioRouting.OnRoutingChangedListener) route -> {
                if (current == track && !matches(current, device)) finish(false);
            }, handler);
            current.setPlaybackPositionUpdateListener(new AudioTrack.OnPlaybackPositionUpdateListener() {
                @Override public void onPeriodicNotification(AudioTrack source) {}
                @Override public void onMarkerReached(AudioTrack source) {
                    if (source == track) finish(true);
                }
            }, handler);
            current.setNotificationMarkerPosition(samples.length / 2 - 1);
            current.play();
            handler.postDelayed(() -> {
                if (!matches(current, device) || current.setVolume(1) != AudioTrack.SUCCESS) finish(false);
            }, 180);
            handler.postDelayed(() -> finish(current.getPlaybackHeadPosition() >= samples.length / 2), 2800);
        } catch (IllegalArgumentException | IllegalStateException | UnsupportedOperationException error) {
            finish(false);
        }
    }

    private static boolean matches(AudioTrack current, AudioDeviceInfo device) {
        if (Build.VERSION.SDK_INT >= 36 && current.getRoutedDevices().size() != 1) return false;
        AudioDeviceInfo routed = current.getRoutedDevice();
        return routed != null && routed.getId() == device.getId();
    }

    private static short[] samples(Mode mode) {
        int intro = RATE / 4;
        int frames = 2 * RATE;
        short[] samples = new short[(intro + frames) * 2];
        for (int i = 0; i < frames; i++) {
            double fade = Math.min(1, Math.min(i, frames - 1 - i) / (0.05 * RATE));
            double seconds = (double) i / RATE;
            // 贴合试听使用 125 Hz，护理辅助检查的瞬时频率从 100 Hz 线性升至 300 Hz。
            double cycles = mode == Mode.SWEEP ? 100 * seconds + 50 * seconds * seconds : 125 * seconds;
            short value = (short) (650 * fade * Math.sin(2 * Math.PI * cycles));
            int offset = (intro + i) * 2;
            if (mode != Mode.RIGHT) samples[offset] = value;
            if (mode != Mode.LEFT) samples[offset + 1] = value;
        }
        return samples;
    }

    void stop() {
        handler.removeCallbacksAndMessages(null);
        if (completion == null) return;
        completion = null;
        if (track != null) {
            track.release();
            track = null;
        }
        if (audio != null) audio.abandonAudioFocusRequest(focus);
    }

    private void finish(boolean success) {
        Consumer<Boolean> callback = completion;
        stop();
        if (callback != null) callback.accept(success);
    }
}
