package dev.daipai.podhours;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.media.AudioDeviceInfo;
import android.net.Uri;
import android.provider.Settings;
import android.text.TextUtils;
import android.webkit.WebView;
import android.widget.Toast;
import androidx.webkit.JavaScriptReplyProxy;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** 原生面板与离线工作台共享显示名称。通道仅接收固定操作，设备名按 JSON 传输。 */
final class AudioOutputBridge {
    private final Activity activity;
    private JavaScriptReplyProxy client;
    private Set<String> available = Collections.emptySet();
    private Set<String> media = Collections.emptySet();

    AudioOutputBridge(Activity activity) {
        this.activity = activity;
    }

    void install(WebView view, String origin, Runnable refresh) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        WebViewCompat.addWebMessageListener(view, "PodHoursAudio", Collections.singleton(origin),
                (web, message, source, mainFrame, reply) -> {
                    if (!mainFrame || !origin.equals(source.toString())) return;
                    String action = message.getData();
                    if ("snapshot".equals(action)) {
                        client = reply;
                        refresh.run();
                    } else if ("bluetooth".equals(action)) {
                        open(new Intent(Settings.ACTION_BLUETOOTH_SETTINGS));
                    } else if ("find".equals(action)) {
                        open(new Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com/android/find/")));
                    }
                });
    }

    private void open(Intent intent) {
        try {
            activity.startActivity(intent);
        } catch (ActivityNotFoundException | SecurityException error) {
            Toast.makeText(activity, R.string.device_action_error, Toast.LENGTH_LONG).show();
        }
    }

    String update(AudioOutputs outputs, boolean changed) {
        Set<String> previousMedia = media;
        Set<String> previousAvailable = available;
        available = outputNames(outputs.available);
        media = outputNames(outputs.media);
        send(changed || !media.equals(previousMedia) || !available.equals(previousAvailable));
        StringBuilder result = new StringBuilder(AudioOutputs.host()).append("\n\n");
        if (!media.isEmpty()) {
            result.append(activity.getString(R.string.selected_media_outputs)).append("\n")
                    .append(TextUtils.join("\n", media)).append("\n\n");
        }
        if (available.isEmpty()) result.append(activity.getString(R.string.no_audio_outputs));
        else result.append(activity.getString(R.string.available_outputs)).append("\n")
                .append(TextUtils.join("\n", available));
        return result.toString();
    }

    void send(boolean changed) {
        if (client == null || !WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        try {
            JSONObject event = new JSONObject()
                    .put("host", AudioOutputs.host())
                    .put("available", new JSONArray(available))
                    .put("media", new JSONArray(media))
                    .put("changed", changed);
            client.postMessage(event.toString());
        } catch (JSONException error) {
            throw new IllegalStateException(error);
        }
    }

    private Set<String> outputNames(List<AudioDeviceInfo> devices) {
        Set<String> names = new LinkedHashSet<>();
        for (AudioDeviceInfo device : devices) {
            String kind = activity.getString(switch (device.getType()) {
                case AudioDeviceInfo.TYPE_BUILTIN_SPEAKER, AudioDeviceInfo.TYPE_BUILTIN_EARPIECE ->
                        R.string.internal_output;
                case AudioDeviceInfo.TYPE_WIRED_HEADPHONES, AudioDeviceInfo.TYPE_WIRED_HEADSET,
                        AudioDeviceInfo.TYPE_LINE_ANALOG -> R.string.wired_output;
                case AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
                        AudioDeviceInfo.TYPE_BLE_HEADSET, AudioDeviceInfo.TYPE_BLE_SPEAKER,
                        AudioDeviceInfo.TYPE_HEARING_AID -> R.string.bluetooth_output;
                case AudioDeviceInfo.TYPE_USB_DEVICE, AudioDeviceInfo.TYPE_USB_HEADSET,
                        AudioDeviceInfo.TYPE_USB_ACCESSORY -> R.string.usb_output;
                case AudioDeviceInfo.TYPE_HDMI, AudioDeviceInfo.TYPE_HDMI_ARC,
                        AudioDeviceInfo.TYPE_HDMI_EARC -> R.string.hdmi_output;
                default -> R.string.other_output;
            });
            String name = device.getProductName().toString().trim();
            names.add(name.isEmpty() || name.equals(kind) ? kind : activity.getString(R.string.output_kind, name, kind));
        }
        return names;
    }
}
