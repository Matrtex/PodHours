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
            if (isHeadphoneType(device.getType())) {
                if (selected != null) return null;
                selected = device;
            }
        }
        return selected;
    }

    /** 返回当前实际处于媒体路由中的外接耳机设备；使用手机外放扬声器时返回 null。 */
    public AudioDeviceInfo activeHeadphone() {
        List<AudioDeviceInfo> candidates = !media.isEmpty() ? media : available;
        for (AudioDeviceInfo device : candidates) {
            if (isHeadphoneType(device.getType())) return device;
        }
        return null;
    }

    private static boolean isHeadphoneType(int type) {
        return type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
                || type == AudioDeviceInfo.TYPE_BLE_HEADSET
                || type == AudioDeviceInfo.TYPE_WIRED_HEADPHONES
                || type == AudioDeviceInfo.TYPE_WIRED_HEADSET
                || type == AudioDeviceInfo.TYPE_USB_HEADSET;
    }
}
