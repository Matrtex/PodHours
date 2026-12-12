package dev.daipai.podhours;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import android.util.Base64;
import android.webkit.WebView;
import android.widget.Toast;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.util.Collections;
import org.json.JSONException;
import org.json.JSONObject;

final class ReportFileSaver {
    static final int REQUEST = 41;
    private static final int MAX_SIZE = 8 * 1024 * 1024;
    private final Activity activity;
    private ByteArrayOutputStream transfer;
    private byte[] pending;
    private String filename;
    private String mime;
    private int size;

    ReportFileSaver(Activity activity) {
        this.activity = activity;
    }

    void install(WebView view, String origin) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        WebViewCompat.addWebMessageListener(view, "PodHoursSave", Collections.singleton(origin),
                (web, message, source, mainFrame, reply) -> {
                    if (mainFrame && origin.equals(source.toString())) receive(message.getData());
                });
    }

    private void receive(String value) {
        if (value == null || pending != null) return;
        try {
            JSONObject message = new JSONObject(value);
            switch (message.getString("stage")) {
                case "start" -> {
                    filename = message.getString("filename").replaceAll("[/\\\\\\p{Cntrl}]", "_").trim();
                    mime = message.getString("mime");
                    size = message.getInt("size");
                    if (!("text/csv".equals(mime) || "image/png".equals(mime))
                            || filename.isEmpty() || filename.length() > 180 || size < 1 || size > MAX_SIZE) {
                        failed();
                    } else {
                        transfer = new ByteArrayOutputStream(size);
                    }
                }
                case "chunk" -> {
                    if (transfer == null) return;
                    byte[] bytes = Base64.decode(message.getString("data"), Base64.DEFAULT);
                    if (transfer.size() + bytes.length > size) failed();
                    else transfer.write(bytes, 0, bytes.length);
                }
                case "finish" -> {
                    if (transfer == null) return;
                    if (transfer.size() != size) {
                        failed();
                        return;
                    }
                    pending = transfer.toByteArray();
                    transfer = null;
                    activity.startActivityForResult(new Intent(Intent.ACTION_CREATE_DOCUMENT)
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .setType(mime)
                            .putExtra(Intent.EXTRA_TITLE, filename), REQUEST);
                }
                default -> { }
            }
        } catch (JSONException | IllegalArgumentException | ActivityNotFoundException error) {
            failed();
        }
    }

    void finish(int result, Intent data) {
        byte[] contents = pending;
        pending = null;
        Uri uri = result == Activity.RESULT_OK && data != null ? data.getData() : null;
        if (contents == null || uri == null || !"content".equals(uri.getScheme())) return;
        new Thread(() -> {
            try (OutputStream stream = activity.getContentResolver().openOutputStream(uri)) {
                if (stream == null) throw new IOException();
                stream.write(contents);
            } catch (IOException | SecurityException error) {
                activity.runOnUiThread(() -> Toast.makeText(activity, R.string.save_file_error, Toast.LENGTH_LONG).show());
            }
        }, "podhours-save-report").start();
    }

    private void failed() {
        transfer = null;
        pending = null;
        Toast.makeText(activity, R.string.save_file_error, Toast.LENGTH_LONG).show();
    }
}
