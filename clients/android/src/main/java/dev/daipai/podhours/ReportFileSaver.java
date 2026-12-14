package dev.daipai.podhours;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import android.widget.Toast;
import java.io.IOException;
import java.io.OutputStream;

/**
 * 纯原生 SAF 文件导出保存器（零 WebView 依赖），用于保存 CSV 报告或 PNG 聆听人格海报。
 */
final class ReportFileSaver {
    static final int REQUEST = 41;
    private final Activity activity;
    private byte[] pending;

    ReportFileSaver(Activity activity) {
        this.activity = activity;
    }

    void saveBytes(String filename, String mime, byte[] data) {
        if (data == null || data.length == 0) return;
        pending = data;
        try {
            activity.startActivityForResult(new Intent(Intent.ACTION_CREATE_DOCUMENT)
                    .addCategory(Intent.CATEGORY_OPENABLE)
                    .setType(mime)
                    .putExtra(Intent.EXTRA_TITLE, filename), REQUEST);
        } catch (ActivityNotFoundException e) {
            pending = null;
            Toast.makeText(activity, R.string.save_file_error, Toast.LENGTH_SHORT).show();
        }
    }

    void onActivityResult(int resultCode, Intent data) {
        byte[] bytes = pending;
        pending = null;
        if (bytes == null || resultCode != Activity.RESULT_OK || data == null || data.getData() == null) return;
        Uri uri = data.getData();
        try (OutputStream out = activity.getContentResolver().openOutputStream(uri)) {
            if (out == null) throw new IOException("null stream");
            out.write(bytes);
            Toast.makeText(activity, R.string.report_saved, Toast.LENGTH_SHORT).show();
        } catch (IOException e) {
            Toast.makeText(activity, R.string.save_file_error, Toast.LENGTH_SHORT).show();
        }
    }
}
