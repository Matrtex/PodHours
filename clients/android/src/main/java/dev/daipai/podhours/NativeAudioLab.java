package dev.daipai.podhours;

import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioTrack;
import java.util.Random;

/**
 * 纯原生 AudioTrack 声学工具与冬日白噪音合成引擎（零外部音频资产、零 WebAudio 依赖）：
 * 支持左/右耳低音贴合测试、100~300Hz 除尘扫频、6k~20kHz 高频听力极限纯音及柔和粉噪护耳音景。
 */
final class NativeAudioLab {
    private static final int SAMPLE_RATE = 44100;
    private volatile boolean playing;
    private volatile long generation;
    private volatile float[] trackLevels = { 0.35f, 0.45f, 0.25f, 0.0f, 0.15f }; // wind, rain, fire, train, pink
    private volatile float masterFade = 1.0f;
    private Thread worker;
    private AudioTrack track;

    interface FreqCallback { void onFreq(int hz); }

    synchronized void stop() {
        generation++;
        playing = false;
        releaseTrackQuietly(track);
        track = null;
        if (worker != null) {
            worker.interrupt();
            worker = null;
        }
    }

    private synchronized boolean attachTrack(long myGen, AudioTrack at) {
        if (generation != myGen || !playing) {
            releaseTrackQuietly(at);
            return false;
        }
        track = at;
        return true;
    }

    /** 仅释放当前代次线程自身的 AudioTrack，绝不调用全局 stop() 误杀已启动的新播放任务。 */
    private synchronized void finishWorker(long myGen, AudioTrack at) {
        releaseTrackQuietly(at);
        if (generation == myGen) {
            playing = false;
            if (track == at) track = null;
            if (worker == Thread.currentThread()) worker = null;
        }
    }

    private static void releaseTrackQuietly(AudioTrack at) {
        if (at == null) return;
        try { at.stop(); } catch (Exception ignored) { }
        try { at.release(); } catch (Exception ignored) { }
    }

    boolean isPlaying() {
        return playing;
    }

    /** 2 秒左耳 / 右耳 125Hz 低音测试（channel: -1 左耳, 1 右耳, 0 双耳）。 */
    void playChannelBass(int channel, Runnable onDone) {
        playGenerated(2.0, (t, rng) -> {
            double fade = Math.min(1.0, Math.min(t / 0.05, (2.0 - t) / 0.05));
            double sample = 0.18 * fade * Math.sin(2.0 * Math.PI * 125.0 * t);
            return new double[] { channel <= 0 ? sample : 0, channel >= 0 ? sample : 0 };
        }, onDone);
    }

    /** 2.5 秒 100Hz → 300Hz 轻柔除尘扫频。 */
    void playDustSweep(Runnable onDone) {
        playGenerated(2.5, (t, rng) -> {
            double fade = Math.min(1.0, Math.min(t / 0.08, (2.5 - t) / 0.08));
            double phase = 2.0 * Math.PI * (100.0 * t + 40.0 * t * t);
            double s = 0.16 * fade * Math.sin(phase);
            return new double[] { s, s };
        }, onDone);
    }

    /** 1.8 秒指定频率（6,000 ~ 20,000 Hz）高频听力极限纯音。 */
    void playPureTone(int freqHz, Runnable onDone) {
        final int f = Math.max(1000, Math.min(20000, freqHz));
        playGenerated(1.8, (t, rng) -> {
            double fade = Math.min(1.0, Math.min(t / 0.06, (1.8 - t) / 0.06));
            double s = 0.12 * fade * Math.sin(2.0 * Math.PI * f * t);
            return new double[] { s, s };
        }, onDone);
    }

    /** 18 秒 6,000 Hz → 20,000 Hz 自动指数爬升高频扫频（实时流式合成，可随时 stop 定格；初始化失败触发 onError）。 */
    synchronized void startHearingSweep(int minHz, int maxHz, int durationSec,
                                        FreqCallback onFreq, Runnable onDone, Runnable onError) {
        stop();
        final long myGen = ++generation;
        playing = true;
        worker = new Thread(() -> {
            int minBuf = AudioTrack.getMinBufferSize(
                    SAMPLE_RATE, AudioFormat.CHANNEL_OUT_STEREO, AudioFormat.ENCODING_PCM_16BIT);
            AudioTrack at = minBuf > 0 ? buildStreamTrack(Math.max(minBuf, 8192)) : null;
            if (at == null) {
                finishWorker(myGen, null);
                if (onError != null) onError.run();
                return;
            }
            if (!attachTrack(myGen, at)) return;
            short[] pcm = new short[2048];
            int totalFrames = SAMPLE_RATE * Math.max(4, durationSec);
            int frameCursor = 0;
            double phase = 0;
            boolean failed = false;
            try {
                at.play();
                while (playing && generation == myGen && frameCursor < totalFrames && !Thread.currentThread().isInterrupted()) {
                    double progress = Math.min(1.0, (double) frameCursor / totalFrames);
                    double curFreq = minHz * Math.pow((double) maxHz / minHz, progress);
                    if (onFreq != null) onFreq.onFreq((int) Math.round(curFreq));
                    double step = 2.0 * Math.PI * curFreq / SAMPLE_RATE;
                    for (int i = 0; i < pcm.length; i += 2) {
                        short s = (short) Math.round(Math.sin(phase) * 0.10 * 32767.0);
                        phase += step;
                        if (phase > 2.0 * Math.PI) phase -= 2.0 * Math.PI;
                        pcm[i] = s;
                        pcm[i + 1] = s;
                    }
                    int written = at.write(pcm, 0, pcm.length);
                    if (written < 0) {
                        failed = true;
                        break;
                    }
                    frameCursor += written / 2;
                }
            } catch (Exception ignored) {
                failed = (generation == myGen);
            } finally {
                boolean stillActive = playing && generation == myGen;
                boolean completed = stillActive && !failed && frameCursor >= totalFrames;
                finishWorker(myGen, at);
                if (failed && onError != null) onError.run();
                else if (completed && onDone != null) onDone.run();
            }
        }, "podhours-sweep");
        worker.start();
    }

    /** 360° 空间声场 8 方位提示双铃音（结合双耳 ILD 响度差、ITD 微延迟与后方低通柔暗）。 */
    void playSpatialCue(double angleDeg, Runnable onDone) {
        double rad = Math.toRadians(angleDeg);
        double pan = Math.sin(rad);
        double front = Math.cos(rad);
        double gainL = Math.sqrt(Math.max(0.06, (1.0 - pan) * 0.5)) * (front < -0.2 ? 0.84 : 1.0);
        double gainR = Math.sqrt(Math.max(0.06, (1.0 + pan) * 0.5)) * (front < -0.2 ? 0.84 : 1.0);
        double delaySec = Math.abs(pan) * 0.00063;
        double delayL = pan > 0 ? delaySec : 0.0;
        double delayR = pan < 0 ? delaySec : 0.0;
        double alpha = front < -0.2 ? 0.32 : 0.88;
        final double[] lp = { 0.0, 0.0 };
        playGenerated(0.68, (t, rng) -> {
            double rawL = bellWave(Math.max(0.0, t - delayL)) * gainL;
            double rawR = bellWave(Math.max(0.0, t - delayR)) * gainR;
            lp[0] += alpha * (rawL - lp[0]);
            lp[1] += alpha * (rawR - lp[1]);
            return new double[] { lp[0], lp[1] };
        }, onDone);
    }

    private static double bellWave(double t) {
        double sum = 0.0;
        double[][] notes = { { 0.02, 587.33 }, { 0.23, 880.0 } };
        for (double[] n : notes) {
            double dt = t - n[0];
            if (dt >= 0 && dt <= 0.36) {
                double att = Math.min(1.0, dt / 0.015);
                double dec = Math.exp(-dt * 9.5);
                double p = 2.0 * Math.PI * n[1] * dt;
                double tri = (2.0 / Math.PI) * Math.asin(Math.sin(p));
                sum += 0.24 * att * dec * (0.75 * tri + 0.25 * Math.sin(p * 2.0));
            }
        }
        return sum;
    }

    void setTrackLevel(int index, float level) {
        if (index < 0 || index >= trackLevels.length) return;
        float[] copy = trackLevels.clone();
        copy[index] = Math.max(0f, Math.min(1f, level));
        trackLevels = copy;
    }

    void setAllTrackLevels(float wind, float rain, float fire, float train, float pink) {
        trackLevels = new float[] { wind, rain, fire, train, pink };
    }

    void setMasterFade(float fade) {
        masterFade = Math.max(0f, Math.min(1f, fade));
    }

    /** 5 轨冬日音景实时数学混音（雪夜风 / 窗外雨 / 温暖壁炉 / 深夜列车 / 护耳粉噪）。 */
    synchronized void startWhiteNoise() {
        stop();
        final long myGen = ++generation;
        playing = true;
        masterFade = 1.0f;
        worker = new Thread(() -> {
            int minBuf = AudioTrack.getMinBufferSize(
                    SAMPLE_RATE, AudioFormat.CHANNEL_OUT_STEREO, AudioFormat.ENCODING_PCM_16BIT);
            int bufSize = Math.max(minBuf, 8192);
            AudioTrack at = minBuf > 0 ? buildStreamTrack(bufSize) : null;
            if (at == null) {
                finishWorker(myGen, null);
                return;
            }
            if (!attachTrack(myGen, at)) return;
            short[] pcm = new short[2048];
            Random rng = new Random();
            double b0 = 0, b1 = 0, b2 = 0, lpWind = 0, lpFire = 0, lpTrain = 0, lfo = 0, lastWhite = 0;
            double lfoStep = 2.0 * Math.PI * 0.16 / SAMPLE_RATE;
            try {
                at.play();
                while (playing && generation == myGen && !Thread.currentThread().isInterrupted()) {
                    float[] lv = trackLevels;
                    float fade = masterFade;
                    for (int i = 0; i < pcm.length; i += 2) {
                        double white = rng.nextDouble() * 2.0 - 1.0;
                        b0 = 0.997 * b0 + white * 0.029;
                        b1 = 0.985 * b1 + white * 0.032;
                        b2 = 0.950 * b2 + white * 0.048;
                        double pink = (b0 + b1 + b2) * 0.18;

                        lfo += lfoStep;
                        if (lfo > 2.0 * Math.PI) lfo -= 2.0 * Math.PI;
                        double windCut = 0.03 + 0.025 * (0.5 + 0.5 * Math.sin(lfo));
                        lpWind += windCut * (pink - lpWind);
                        double wind = lpWind * 1.45;

                        double rain = (white - lastWhite) * 0.075;
                        lastWhite = white;

                        lpFire += 0.055 * (pink - lpFire);
                        double crackle = Math.abs(white) > 0.9975 ? white * 0.24 : 0.0;
                        double fire = lpFire * 1.3 + crackle;

                        lpTrain += 0.018 * (pink - lpTrain);
                        double train = lpTrain * 1.85 * (0.72 + 0.28 * Math.sin(lfo * 9.0));

                        double mix = (wind * lv[0] * 0.22 + rain * lv[1] * 0.18 + fire * lv[2] * 0.20
                                + train * lv[3] * 0.24 + pink * lv[4] * 0.18) * fade;
                        short sample = (short) Math.max(-32767, Math.min(32767, mix * 32767.0));
                        pcm[i] = sample;
                        pcm[i + 1] = sample;
                    }
                    if (at.write(pcm, 0, pcm.length) < 0) break;
                }
            } catch (Exception ignored) {
            } finally {
                finishWorker(myGen, at);
            }
        }, "podhours-noise");
        worker.start();
    }

    private interface Generator {
        double[] sample(double seconds, Random rng);
    }

    private synchronized void playGenerated(double durationSec, Generator gen, Runnable onDone) {
        stop();
        final long myGen = ++generation;
        playing = true;
        worker = new Thread(() -> {
            int frames = (int) Math.round(SAMPLE_RATE * durationSec);
            short[] pcm = new short[frames * 2];
            Random rng = new Random();
            for (int i = 0; i < frames; i++) {
                double[] lr = gen.sample((double) i / SAMPLE_RATE, rng);
                pcm[i * 2] = (short) Math.max(-32767, Math.min(32767, lr[0] * 32767.0));
                pcm[i * 2 + 1] = (short) Math.max(-32767, Math.min(32767, lr[1] * 32767.0));
            }
            int minBuf = AudioTrack.getMinBufferSize(
                    SAMPLE_RATE, AudioFormat.CHANNEL_OUT_STEREO, AudioFormat.ENCODING_PCM_16BIT);
            AudioTrack at = minBuf > 0 ? buildStreamTrack(Math.max(4096, minBuf)) : null;
            if (at == null) {
                finishWorker(myGen, null);
                return;
            }
            if (!attachTrack(myGen, at)) return;
            boolean completed = false;
            try {
                at.play();
                int offset = 0;
                while (playing && generation == myGen && offset < pcm.length) {
                    int count = Math.min(2048, pcm.length - offset);
                    int written = at.write(pcm, offset, count);
                    if (written <= 0) break;
                    offset += written;
                }
                completed = playing && generation == myGen && offset >= pcm.length;
            } catch (Exception ignored) {
            } finally {
                finishWorker(myGen, at);
                if (completed && onDone != null) onDone.run();
            }
        }, "podhours-tone");
        worker.start();
    }

    private static AudioTrack buildStreamTrack(int bufferBytes) {
        try {
            return new AudioTrack.Builder()
                    .setAudioAttributes(AudioOutputs.MEDIA)
                    .setAudioFormat(new AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(SAMPLE_RATE)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                            .build())
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .setBufferSizeInBytes(bufferBytes)
                    .build();
        } catch (Exception ignored) {
            return null;
        }
    }
}
