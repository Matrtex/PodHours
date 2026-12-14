package dev.daipai.podhours;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import java.io.File;
import java.io.FileNotFoundException;
import java.io.FileOutputStream;
import java.io.IOException;

/**
 * 极简安全只读海报文件提供器（零三方库依赖），仅向被临时授权的分享目标开放 cache/shared_posters 下的 PNG 图片。
 */
public final class PosterFileProvider extends ContentProvider {
    static final String AUTHORITY = "dev.daipai.podhours.poster";
    private static final String SUB_DIR = "shared_posters";

    /** 将高清 PNG 海报写入应用私有缓存目录并返回可供 Intent.EXTRA_STREAM 临时授权读取的 content URI。 */
    static Uri writeAndGetUri(Context context, String fileName, byte[] pngBytes) throws IOException {
        String safeName = sanitizeName(fileName);
        File dir = new File(context.getCacheDir(), SUB_DIR);
        if (!dir.exists() && !dir.mkdirs()) {
            throw new IOException("无法创建海报缓存目录");
        }
        File outFile = new File(dir, safeName);
        try (FileOutputStream fos = new FileOutputStream(outFile)) {
            fos.write(pngBytes);
            fos.flush();
        }
        return new Uri.Builder()
                .scheme("content")
                .authority(AUTHORITY)
                .appendPath(safeName)
                .build();
    }

    private static String sanitizeName(String raw) {
        String name = raw == null ? "podhours-poster.png" : new File(raw).getName();
        name = name.replaceAll("[^A-Za-z0-9._-]", "_");
        if (!name.endsWith(".png")) {
            name = name + ".png";
        }
        return name;
    }

    private File resolveSafeFile(Uri uri) throws FileNotFoundException {
        Context ctx = getContext();
        if (ctx == null || uri == null) {
            throw new FileNotFoundException("上下文不可用");
        }
        String segment = uri.getLastPathSegment();
        if (segment == null || segment.contains("..") || segment.contains("/") || !segment.endsWith(".png")) {
            throw new FileNotFoundException("非法海报路径");
        }
        File dir = new File(ctx.getCacheDir(), SUB_DIR);
        File target = new File(dir, segment);
        if (!target.isFile()) {
            throw new FileNotFoundException("海报文件不存在");
        }
        return target;
    }

    @Override
    public boolean onCreate() {
        return true;
    }

    @Override
    public String getType(Uri uri) {
        return "image/png";
    }

    @Override
    public Cursor query(Uri uri, String[] projection, String selection, String[] selectionArgs, String sortOrder) {
        try {
            File file = resolveSafeFile(uri);
            String[] cols = projection != null && projection.length > 0
                    ? projection
                    : new String[] { OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE };
            MatrixCursor cursor = new MatrixCursor(cols, 1);
            Object[] row = new Object[cols.length];
            for (int i = 0; i < cols.length; i++) {
                if (OpenableColumns.DISPLAY_NAME.equals(cols[i])) {
                    row[i] = file.getName();
                } else if (OpenableColumns.SIZE.equals(cols[i])) {
                    row[i] = file.length();
                }
            }
            cursor.addRow(row);
            return cursor;
        } catch (FileNotFoundException e) {
            return new MatrixCursor(new String[] { OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE }, 0);
        }
    }

    @Override
    public ParcelFileDescriptor openFile(Uri uri, String mode) throws FileNotFoundException {
        if (mode != null && !mode.startsWith("r")) {
            throw new SecurityException("仅允许只读访问分享海报");
        }
        return ParcelFileDescriptor.open(resolveSafeFile(uri), ParcelFileDescriptor.MODE_READ_ONLY);
    }

    @Override
    public Uri insert(Uri uri, ContentValues values) {
        throw new UnsupportedOperationException("只读内容提供器");
    }

    @Override
    public int delete(Uri uri, String selection, String[] selectionArgs) {
        throw new UnsupportedOperationException("只读内容提供器");
    }

    @Override
    public int update(Uri uri, ContentValues values, String selection, String[] selectionArgs) {
        throw new UnsupportedOperationException("只读内容提供器");
    }
}
