package dev.daipai.podhours;

import android.media.AudioAttributes;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.os.Build;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Locale;

/** 手机和手表共用的公开音频路由快照，区分可用设备与媒体实际会使用的输出。 */
public final class AudioOutputs {
    public static final AudioAttributes MEDIA = new AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .build();

    public final List<AudioDeviceInfo> available;
    public final List<AudioDeviceInfo> media;

    public AudioOutputs(AudioManager audio) {
        List<AudioDeviceInfo> avail = Collections.emptyList();
        List<AudioDeviceInfo> med = Collections.emptyList();
        if (audio != null) {
            try {
                AudioDeviceInfo[] devs = audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS);
                if (devs != null) avail = Arrays.asList(devs);
            } catch (RuntimeException ignored) { }
            if (Build.VERSION.SDK_INT >= 33) {
                try {
                    List<AudioDeviceInfo> list = audio.getAudioDevicesForAttributes(MEDIA);
                    if (list != null) med = list;
                } catch (RuntimeException ignored) { }
            }
        }
        available = avail;
        media = med;
    }

    public static String host() {
        String model = Build.MODEL.trim();
        String manufacturer = Build.MANUFACTURER.trim();
        return model.toLowerCase(Locale.ROOT).startsWith(manufacturer.toLowerCase(Locale.ROOT))
                ? model : (manufacturer + " " + model).trim();
    }

    /** 手表只向单一的耳机候选路由发起试听，播放时再核对系统实际分配的输出。 */
    public AudioDeviceInfo listeningDevice() {
        if (media.size() > 1) return null;
        AudioDeviceInfo selected = null;
        for (AudioDeviceInfo device : media.isEmpty() ? available : media) {
            switch (device.getType()) {
                case AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, AudioDeviceInfo.TYPE_BLE_HEADSET,
                        AudioDeviceInfo.TYPE_WIRED_HEADPHONES, AudioDeviceInfo.TYPE_WIRED_HEADSET,
                        AudioDeviceInfo.TYPE_USB_HEADSET -> {
                    if (selected != null) return null;
                    selected = device;
                }
            }
        }
        return selected;
    }
}
