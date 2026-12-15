package dev.daipai.podhours;

import android.content.ContentResolver;
import android.database.Cursor;
import android.net.Uri;
import android.provider.OpenableColumns;
import java.io.BufferedInputStream;
import java.io.BufferedReader;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.Iterator;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;
import org.json.JSONArray;
import org.json.JSONObject;

/**
 * Android 原生零分配流式健康文件解析器：
 * Apple 健康 export.zip / export.xml 走 UTF-8 字节流 BMH 极速扫描，CSV 走线性无正则状态机，兼顾华为 / 三星 / 小米 / OPPO / vivo / JSON。
 */
public final class HealthFileParser {
    private static final long MAX_SPAN_MS = 86_400_000L;
    private static final int MAX_JSON_BYTES = 64 * 1024 * 1024;
    private static final String[] AUDIO_TYPE_HINTS = {
            "headphone", "audio", "sound", "noise", "decibel", "earphone", "listen", "hearing", "exposure",
            "音频", "耳机", "声级", "分贝", "听力", "聆听"
    };

    private static final String[] DATE_FORMATS = {
            "yyyy-MM-dd HH:mm:ss Z",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm:ssXXX",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy/MM/dd HH:mm:ss"
    };

    private static final ThreadLocal<SimpleDateFormat[]> CACHED_FORMATS = new ThreadLocal<SimpleDateFormat[]>() {
        @Override
        protected SimpleDateFormat[] initialValue() {
            SimpleDateFormat[] list = new SimpleDateFormat[DATE_FORMATS.length];
            for (int i = 0; i < DATE_FORMATS.length; i++) {
                list[i] = new SimpleDateFormat(DATE_FORMATS[i], Locale.US);
            }
            return list;
        }
    };

    private HealthFileParser() {}

    public static String queryDisplayName(ContentResolver cr, Uri uri) {
        try (Cursor c = cr.query(uri, new String[] { OpenableColumns.DISPLAY_NAME }, null, null, null)) {
            if (c != null && c.moveToFirst()) {
                String name = c.getString(0);
                if (name != null && !name.trim().isEmpty()) return name.trim();
            }
        } catch (Exception ignored) { }
        return "health_export";
    }

    public static List<ListeningModels.Session> parseUri(ContentResolver cr, Uri uri, String name) throws Exception {
        String lower = name == null ? "" : name.toLowerCase(Locale.ROOT);
        try (InputStream raw = cr.openInputStream(uri)) {
            if (raw == null) throw new IOException("无法读取所选文件");
            BufferedInputStream in = new BufferedInputStream(raw, 65536);
            in.mark(8);
            byte[] head = new byte[4];
            int n = in.read(head);
            in.reset();

            boolean isZip = lower.endsWith(".zip") || (n >= 2 && head[0] == 'P' && head[1] == 'K');
            if (isZip) return parseZip(in);
            if (lower.endsWith(".xml") || (n >= 1 && head[0] == '<')) return AppleHealthFastScanner.scan(in);
            int firstByte = firstNonWhitespaceByte(in);
            boolean looksJson = lower.endsWith(".json") || firstByte == '{' || firstByte == '[';
            if (looksJson) {
                return parseJsonText(readJsonText(in));
            }
            return parseCsvStream(in);
        }
    }

    private static List<ListeningModels.Session> parseZip(InputStream in) throws Exception {
        List<ListeningModels.Session> all = new ArrayList<>(512);
        try (ZipInputStream zis = new ZipInputStream(in)) {
            ZipEntry entry;
            while ((entry = zis.getNextEntry()) != null) {
                if (entry.isDirectory()) continue;
                String name = entry.getName().toLowerCase(Locale.ROOT);
                if (name.endsWith("export.xml") || name.endsWith(".xml")) {
                    all.addAll(AppleHealthFastScanner.scan(zis));
                } else if (name.endsWith(".json")) {
                    all.addAll(parseJsonText(readJsonText(zis)));
                } else if (name.endsWith(".csv")) {
                    all.addAll(parseCsvStream(zis));
                }
                zis.closeEntry();
            }
        }
        return all;
    }

    private static List<ListeningModels.Session> parseJsonText(String text) {
        List<ListeningModels.Session> out = new ArrayList<>();
        String trimmed = stripBom(text == null ? "" : text).trim();
        if (trimmed.isEmpty()) return out;
        TimeZone localTz = TimeZone.getDefault();
        try {
            if (trimmed.startsWith("[")) {
                collectJsonArray(new JSONArray(trimmed), out, 0, localTz);
            } else if (trimmed.startsWith("{")) {
                JSONObject root = new JSONObject(trimmed);
                ListeningModels.Session single = normalizeJson(root, localTz);
                if (single != null) out.add(single);
                else collectJsonObject(root, out, 0, localTz);
            }
        } catch (Exception ignored) { }
        return out;
    }

    private static void collectJsonArray(JSONArray arr, List<ListeningModels.Session> out, int depth, TimeZone tz) {
        if (depth > 4) return;
        for (int i = 0; i < arr.length(); i++) {
            Object item = arr.opt(i);
            if (item instanceof JSONObject) {
                JSONObject obj = (JSONObject) item;
                ListeningModels.Session s = normalizeJson(obj, tz);
                if (s != null) out.add(s);
                else collectJsonObject(obj, out, depth + 1, tz);
            } else if (item instanceof JSONArray) {
                collectJsonArray((JSONArray) item, out, depth + 1, tz);
            }
        }
    }

    private static void collectJsonObject(JSONObject obj, List<ListeningModels.Session> out, int depth, TimeZone tz) {
        if (depth > 4) return;
        Iterator<String> keys = obj.keys();
        while (keys.hasNext()) {
            Object val = obj.opt(keys.next());
            if (val instanceof JSONArray) collectJsonArray((JSONArray) val, out, depth + 1, tz);
            else if (val instanceof JSONObject) {
                JSONObject nested = (JSONObject) val;
                ListeningModels.Session s = normalizeJson(nested, tz);
                if (s != null) out.add(s);
                else collectJsonObject(nested, out, depth + 1, tz);
            }
        }
    }

    private static ListeningModels.Session normalizeJson(JSONObject obj, TimeZone tz) {
        // 先校验记录类型与单位，防止步数、心率、睡眠等普通健康记录混入耳机音频统计
        String recordType = firstStr(obj, "type", "dataType", "dataTypeName", "recordType", "metric", "category", "kind");
        boolean hasAudioType = isAudioTypeText(recordType);
        if (!recordType.isEmpty() && !hasAudioType) return null;

        String unit = firstStr(obj, "unit", "units", "valueUnit");
        boolean hasDbUnit = isDecibelUnit(unit);
        if (!unit.isEmpty() && !hasDbUnit && !hasAudioType) return null;

        long start = parseTime(firstStr(obj, "start", "startDate", "startTime", "start_time", "beginTime", "timestamp"), tz);
        long end = parseTime(firstStr(obj, "end", "endDate", "endTime", "end_time", "stopTime"), tz);
        if (end <= start && start > 0) {
            double mins = parseDouble(firstStr(obj, "durationMinutes", "minutes"), 0);
            double secs = parseDouble(firstStr(obj, "durationSeconds", "duration", "seconds"), 0);
            if (mins > 0) end = start + Math.round(mins * 60_000.0);
            else if (secs > 0) end = start + Math.round(secs * 1000.0);
        }
        if (start <= 0 || end <= start) return null;

        double db = parseDouble(firstStr(obj, "db", "decibel", "avgDb", "soundLevel", "audioExposure", "soundPressure"), Double.NaN);
        boolean hasExplicitDbField = Double.isFinite(db);
        if (!hasExplicitDbField) {
            String valStr = obj.optString("value", "").trim();
            if (valStr.startsWith("{")) {
                try {
                    db = parseDouble(firstStr(new JSONObject(valStr), "avgDb", "db", "decibel", "soundLevel"), Double.NaN);
                    hasExplicitDbField = Double.isFinite(db);
                } catch (Exception ignored) { }
            } else if ((hasAudioType || hasDbUnit) && !valStr.isEmpty()) {
                db = parseDouble(valStr, Double.NaN);
            }
        }
        boolean hasHeadphoneField = !firstStr(obj, "headphone", "earphone").isEmpty();
        // 无明确音频类型、分贝单位、分贝字段或耳机字段时拒绝普通健康对象
        if (!hasExplicitDbField && !hasAudioType && !hasDbUnit && !hasHeadphoneField) return null;

        boolean measured = Double.isFinite(db) && db > 0.0 && db <= 180.0;
        if (hasExplicitDbField && !measured) return null;
        double cleanDb = measured ? Math.round(db * 10.0) / 10.0 : Double.NaN;
        String dev = firstStr(obj, "name", "device", "deviceName", "deviceCode", "model", "headphone", "earphone");
        return new ListeningModels.Session(start, Math.min(end, start + MAX_SPAN_MS),
                cleanDb, dev.isEmpty() ? "未知耳机" : dev, obj.optString("source", "JSON"), measured);
    }

    /** 线性 O(n) 无正则 CSV 流式解析（兼顾三星双表头与超大文件无截断，复用单行缓冲零正则分配）。 */
    private static List<ListeningModels.Session> parseCsvStream(InputStream in) throws IOException {
        List<ListeningModels.Session> out = new ArrayList<>();
        BufferedReader br = new BufferedReader(new InputStreamReader(in, StandardCharsets.UTF_8), 65536);
        List<String> firstRow = new ArrayList<>(16);
        List<String> secondRow = new ArrayList<>(16);
        List<String> rowBuf = new ArrayList<>(16);
        StringBuilder cellBuf = new StringBuilder(64);
        TimeZone localTz = TimeZone.getDefault();

        String line;
        while ((line = br.readLine()) != null) {
            if (!isBlank(line)) {
                parseCsvLine(stripBom(line), firstRow, cellBuf);
                break;
            }
        }
        if (firstRow.isEmpty()) return out;

        List<String> header = firstRow;
        boolean secondIsData = false;
        while ((line = br.readLine()) != null) {
            if (!isBlank(line)) {
                parseCsvLine(line, secondRow, cellBuf);
                // 三星健康双表头：首行仅包含表名元数据（<=4 列），第二行字段更多为真正表头
                if (firstRow.size() <= 4 && secondRow.size() > firstRow.size()) {
                    header = secondRow;
                } else {
                    secondIsData = true;
                }
                break;
            }
        }
        if (header.isEmpty()) return out;

        int cStart = findCol(header, "start", "begin", "time", "开始");
        int cEnd = findCol(header, "end", "stop", "结束");
        int cType = findCol(header, "datatype", "recordtype", "type", "metric", "category", "类型");
        int cUnit = findCol(header, "unit", "单位");
        int cDbExplicit = findCol(header, "db", "decibel", "sound", "audio", "分贝", "声级", "音量");
        int cValue = findCol(header, "value", "数值");
        int cHeadphone = findCol(header, "headphone", "earphone", "耳机");
        int cDev = cHeadphone >= 0 ? cHeadphone : findCol(header, "device", "name", "model", "设备");

        // 精准区分时长列单位，避免 seconds 字段被按分钟放大 60 倍
        int cDurMs = findCol(header, "durationms", "millis", "毫秒");
        int cDurSec = findCol(header, "durationsec", "seconds", "sec", "秒");
        int cDurMin = findCol(header, "durationmin", "minutes", "min", "分钟");
        int cDur;
        double durMultiplier;
        if (cDurMs >= 0) {
            cDur = cDurMs;
            durMultiplier = 1.0;
        } else if (cDurSec >= 0) {
            cDur = cDurSec;
            durMultiplier = 1000.0;
        } else if (cDurMin >= 0) {
            cDur = cDurMin;
            durMultiplier = 60_000.0;
        } else {
            cDur = findCol(header, "duration", "时长");
            durMultiplier = 60_000.0;
        }

        if (cStart < 0) return out;
        // 缺少任何音频/耳机特征列的通用 CSV（例如步数、心率导出表）直接跳过，避免污染报告
        if (cDbExplicit < 0 && cType < 0 && cUnit < 0 && cHeadphone < 0) return out;

        if (secondIsData) {
            appendCsvSession(secondRow, cStart, cEnd, cType, cUnit, cDbExplicit, cValue, cDev, cDur, durMultiplier, localTz, out);
        }
        while ((line = br.readLine()) != null) {
            if (isBlank(line)) continue;
            parseCsvLine(line, rowBuf, cellBuf);
            appendCsvSession(rowBuf, cStart, cEnd, cType, cUnit, cDbExplicit, cValue, cDev, cDur, durMultiplier, localTz, out);
        }
        return out;
    }

    private static void appendCsvSession(List<String> row, int cStart, int cEnd, int cType, int cUnit,
                                         int cDbExplicit, int cValue, int cDev, int cDur, double durMultiplier,
                                         TimeZone tz, List<ListeningModels.Session> out) {
        String typeStr = cell(row, cType);
        boolean hasAudioType = isAudioTypeText(typeStr);
        if (cType >= 0 && !typeStr.isEmpty() && !hasAudioType) return;

        String unitStr = cell(row, cUnit);
        boolean hasDbUnit = isDecibelUnit(unitStr);
        if (cUnit >= 0 && !unitStr.isEmpty() && !hasDbUnit && !hasAudioType) return;

        long start = parseTime(cell(row, cStart), tz);
        long end = cEnd >= 0 ? parseTime(cell(row, cEnd), tz) : 0;
        if (end <= start && cDur >= 0 && start > 0) {
            double dur = parseDouble(cell(row, cDur), 0);
            if (dur > 0) end = start + Math.round(dur * durMultiplier);
        }
        if (start <= 0 || end <= start) return;

        double db = Double.NaN;
        if (cDbExplicit >= 0) {
            db = parseDouble(cell(row, cDbExplicit), Double.NaN);
        } else if (cValue >= 0 && (hasAudioType || hasDbUnit)) {
            db = parseDouble(cell(row, cValue), Double.NaN);
        }
        if (cDbExplicit < 0 && !hasAudioType && !hasDbUnit && cDev < 0) return;

        boolean measured = Double.isFinite(db) && db > 0.0 && db <= 180.0;
        double cleanDb = measured ? Math.round(db * 10.0) / 10.0 : Double.NaN;
        String dev = cDev >= 0 ? cell(row, cDev) : "CSV Audio";
        out.add(new ListeningModels.Session(start, Math.min(end, start + MAX_SPAN_MS),
                cleanDb, dev.isEmpty() ? "CSV Audio" : dev, "CSV", measured));
    }

    private static void parseCsvLine(String line, List<String> out, StringBuilder sb) {
        out.clear();
        sb.setLength(0);
        boolean inQuotes = false;
        int n = line.length();
        for (int i = 0; i < n; i++) {
            char c = line.charAt(i);
            if (inQuotes) {
                if (c == '"') {
                    if (i + 1 < n && line.charAt(i + 1) == '"') {
                        sb.append('"');
                        i++;
                    } else {
                        inQuotes = false;
                    }
                } else {
                    sb.append(c);
                }
            } else if (c == '"') {
                inQuotes = true;
            } else if (c == ',') {
                out.add(sb.toString().trim());
                sb.setLength(0);
            } else {
                sb.append(c);
            }
        }
        out.add(sb.toString().trim());
    }

    private static int findCol(List<String> header, String... hints) {
        StringBuilder sb = new StringBuilder(32);
        for (int i = 0; i < header.size(); i++) {
            String raw = header.get(i);
            sb.setLength(0);
            for (int k = 0; k < raw.length(); k++) {
                char c = raw.charAt(k);
                if (c != '"' && c != ' ' && c != '\t' && c != '_' && c != '-') {
                    sb.append(Character.toLowerCase(c));
                }
            }
            String norm = sb.toString();
            for (String hint : hints) if (norm.contains(hint)) return i;
        }
        return -1;
    }

    private static String cell(List<String> row, int idx) {
        return (idx >= 0 && idx < row.size()) ? row.get(idx) : "";
    }

    private static boolean isBlank(String s) {
        for (int i = 0; i < s.length(); i++) {
            if (s.charAt(i) > ' ') return false;
        }
        return true;
    }

    private static String stripBom(String s) {
        return (!s.isEmpty() && s.charAt(0) == '\uFEFF') ? s.substring(1) : s;
    }

    private static String firstStr(JSONObject obj, String... keys) {
        for (String k : keys) {
            if (!obj.isNull(k)) {
                String v = obj.optString(k, "").trim();
                if (!v.isEmpty()) return v;
            }
        }
        return "";
    }

    private static double parseDouble(String raw, double fallback) {
        if (raw == null) return fallback;
        String t = raw.trim();
        if (t.isEmpty()) return fallback;
        try { return Double.parseDouble(t); } catch (Exception e) { return fallback; }
    }

    private static long parseTime(String raw, TimeZone localTz) {
        if (raw == null) return 0L;
        long fast = FastDateMath.parseIsoString(raw, localTz);
        if (fast > 0L) return fast;
        String t = raw.trim();
        if (t.isEmpty()) return 0L;
        if (FastDateMath.isNumericAscii(t)) {
            long v = (long) Double.parseDouble(t);
            return v < 100_000_000_000L ? v * 1000L : v;
        }
        SimpleDateFormat[] formats = CACHED_FORMATS.get();
        if (formats != null) {
            for (SimpleDateFormat fmt : formats) {
                try {
                    Date d = fmt.parse(t);
                    if (d != null) return d.getTime();
                } catch (Exception ignored) { }
            }
        }
        return 0L;
    }

    private static boolean isAudioTypeText(String raw) {
        if (raw == null || raw.isEmpty()) return false;
        String lower = raw.toLowerCase(Locale.ROOT);
        for (String hint : AUDIO_TYPE_HINTS) {
            if (lower.contains(hint)) return true;
        }
        return false;
    }

    private static boolean isDecibelUnit(String raw) {
        if (raw == null || raw.isEmpty()) return false;
        String lower = raw.toLowerCase(Locale.ROOT);
        return lower.contains("db") || lower.contains("decibel") || lower.contains("分贝");
    }

    private static int firstNonWhitespaceByte(BufferedInputStream in) throws IOException {
        in.mark(256);
        int b;
        int scanned = 0;
        try {
            while (scanned < 256 && (b = in.read()) != -1) {
                scanned++;
                if (scanned <= 3 && (b == 0xEF || b == 0xBB || b == 0xBF)) continue;
                if (b == ' ' || b == '\t' || b == '\r' || b == '\n') continue;
                return b;
            }
            return -1;
        } finally {
            in.reset();
        }
    }

    private static String readJsonText(InputStream in) throws IOException {
        ByteArrayOutputStream out = new ByteArrayOutputStream(16384);
        byte[] buf = new byte[16384];
        int read;
        int total = 0;
        while ((read = in.read(buf)) > 0) {
            total += read;
            if (total > MAX_JSON_BYTES) {
                throw new IOException("JSON 文件体积超过 64 MB，请拆分为较小文件后重试");
            }
            out.write(buf, 0, read);
        }
        return new String(out.toByteArray(), StandardCharsets.UTF_8);
    }
}
