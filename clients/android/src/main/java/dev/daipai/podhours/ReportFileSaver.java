package dev.daipai.podhours;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import android.widget.Toast;
import java.io.IOException;
import java.io.OutputStream;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * 纯原生 SAF 文件导出保存器（零 WebView 依赖），后台线程异步写入 CSV 报告或 PNG 聆听人格海报。
 */
final class ReportFileSaver {
    static final int REQUEST = 41;
    private final Activity activity;
    private final ExecutorService writePool = Executors.newSingleThreadExecutor();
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
        // 大报告 CSV 或高清海报 PNG 的磁盘写入放在后台线程，防止慢速外部存储阻塞主线程导致 ANR
        writePool.execute(() -> {
            boolean saved = false;
            try (OutputStream out = activity.getContentResolver().openOutputStream(uri)) {
                if (out == null) throw new IOException("null stream");
                out.write(bytes);
                out.flush();
                saved = true;
            } catch (IOException ignored) {
                saved = false;
            }
            final boolean ok = saved;
            activity.runOnUiThread(() -> {
                if (activity.isFinishing() || activity.isDestroyed()) return;
                Toast.makeText(activity, ok ? R.string.report_saved : R.string.save_file_error, Toast.LENGTH_SHORT).show();
            });
        });
    }

    void close() {
        pending = null;
        writePool.shutdown();
    }
}
