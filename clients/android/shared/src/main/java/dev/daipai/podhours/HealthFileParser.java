package dev.daipai.podhours;

import android.content.ContentResolver;
import android.database.Cursor;
import android.net.Uri;
import android.provider.OpenableColumns;
import android.util.Xml;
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
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;
import org.json.JSONArray;
import org.json.JSONObject;
import org.xmlpull.v1.XmlPullParser;

/**
 * Android 原生流式健康文件解析器：
 * 支持 Apple 健康 export.zip / export.xml（ZipInputStream + XmlPullParser 低内存流式扫描）、
 * 华为 / 鸿蒙 / OPPO / vivo / 小米 / PodHours 通用 JSON 与三星双表头 / 通用 CSV。
 */
public final class HealthFileParser {
    private static final String EXPOSURE_TYPE = "HKQuantityTypeIdentifierHeadphoneAudioExposure";
    private static final Pattern DEVICE_NAME_RE = Pattern.compile("name:([^,>]+)");
    private static final long MAX_SPAN_MS = 86_400_000L;
    private static final int MAX_TEXT_BYTES = 16 * 1024 * 1024;

    private static final String[] DATE_FORMATS = {
            "yyyy-MM-dd HH:mm:ss Z",
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm:ssXXX",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy/MM/dd HH:mm:ss"
    };

    // 线程局部复用 SimpleDateFormat 与 Calendar，解析数万条健康记录时避免百万级临时对象 GC 停顿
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
    private static final ThreadLocal<java.util.Calendar> CACHED_CAL = new ThreadLocal<java.util.Calendar>() {
        @Override
        protected java.util.Calendar initialValue() {
            return java.util.Calendar.getInstance(java.util.TimeZone.getTimeZone("UTC"));
        }
    };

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
            BufferedInputStream in = new BufferedInputStream(raw, 32768);
            in.mark(8);
            byte[] head = new byte[4];
            int n = in.read(head);
            in.reset();

            boolean isZip = lower.endsWith(".zip") || (n >= 2 && head[0] == 'P' && head[1] == 'K');
            if (isZip) return parseZip(in);
            if (lower.endsWith(".xml") || (n >= 1 && head[0] == '<')) return parseXmlStream(in);
            String text = readBoundedText(in);
            String trimmed = text.trim();
            if (lower.endsWith(".json") || trimmed.startsWith("{") || trimmed.startsWith("[")) {
                return parseJsonText(trimmed);
            }
            return parseCsvText(trimmed);
        }
    }

    private static List<ListeningModels.Session> parseZip(InputStream in) throws Exception {
        List<ListeningModels.Session> all = new ArrayList<>();
        try (ZipInputStream zis = new ZipInputStream(in)) {
            ZipEntry entry;
            while ((entry = zis.getNextEntry()) != null) {
                if (entry.isDirectory()) continue;
                String name = entry.getName().toLowerCase(Locale.ROOT);
                if (name.endsWith("export.xml") || name.endsWith(".xml")) {
                    all.addAll(parseXmlStream(zis));
                } else if (name.endsWith(".json")) {
                    all.addAll(parseJsonText(readBoundedText(zis)));
                } else if (name.endsWith(".csv")) {
                    all.addAll(parseCsvText(readBoundedText(zis)));
                }
                zis.closeEntry();
            }
        }
        return all;
    }

    private static List<ListeningModels.Session> parseXmlStream(InputStream in) throws Exception {
        List<ListeningModels.Session> out = new ArrayList<>();
        XmlPullParser parser = Xml.newPullParser();
        parser.setFeature(XmlPullParser.FEATURE_PROCESS_NAMESPACES, false);
        parser.setInput(in, "UTF-8");
        int event = parser.getEventType();
        while (event != XmlPullParser.END_DOCUMENT) {
            if (event == XmlPullParser.START_TAG && "Record".equals(parser.getName())) {
                String type = parser.getAttributeValue(null, "type");
                if (EXPOSURE_TYPE.equals(type)) {
                    long start = parseTime(parser.getAttributeValue(null, "startDate"));
                    long end = parseTime(parser.getAttributeValue(null, "endDate"));
                    double db = parseDouble(parser.getAttributeValue(null, "value"), 68.0);
                    String devAttr = parser.getAttributeValue(null, "device");
                    String src = parser.getAttributeValue(null, "sourceName");
                    String dev = extractAppleDeviceName(devAttr, src);
                    if (start > 0 && end > start && db > 0 && db <= 180) {
                        out.add(new ListeningModels.Session(start, Math.min(end, start + MAX_SPAN_MS), db, dev, src));
                    }
                }
            }
            event = parser.next();
        }
        return out;
    }

    private static String extractAppleDeviceName(String deviceAttr, String fallbackSource) {
        if (deviceAttr != null) {
            Matcher m = DEVICE_NAME_RE.matcher(deviceAttr);
            if (m.find()) return m.group(1).trim();
        }
        return fallbackSource != null && !fallbackSource.isEmpty() ? fallbackSource : "Apple Audio";
    }

    private static List<ListeningModels.Session> parseJsonText(String text) {
        List<ListeningModels.Session> out = new ArrayList<>();
        try {
            if (text.startsWith("[")) collectJsonArray(new JSONArray(text), out, 0);
            else if (text.startsWith("{")) collectJsonObject(new JSONObject(text), out, 0);
        } catch (Exception ignored) { }
        return out;
    }

    private static void collectJsonArray(JSONArray arr, List<ListeningModels.Session> out, int depth) {
        if (depth > 4) return;
        for (int i = 0; i < arr.length(); i++) {
            Object item = arr.opt(i);
            if (item instanceof JSONObject obj) {
                ListeningModels.Session s = normalizeJson(obj);
                if (s != null) out.add(s);
                else collectJsonObject(obj, out, depth + 1);
            } else if (item instanceof JSONArray nested) {
                collectJsonArray(nested, out, depth + 1);
            }
        }
    }

    private static void collectJsonObject(JSONObject obj, List<ListeningModels.Session> out, int depth) {
        if (depth > 4) return;
        Iterator<String> keys = obj.keys();
        while (keys.hasNext()) {
            Object val = obj.opt(keys.next());
            if (val instanceof JSONArray arr) collectJsonArray(arr, out, depth + 1);
            else if (val instanceof JSONObject nested) {
                ListeningModels.Session s = normalizeJson(nested);
                if (s != null) out.add(s);
                else collectJsonObject(nested, out, depth + 1);
            }
        }
    }

    private static ListeningModels.Session normalizeJson(JSONObject obj) {
        long start = parseTime(firstStr(obj, "start", "startDate", "startTime", "start_time", "beginTime", "timestamp"));
        long end = parseTime(firstStr(obj, "end", "endDate", "endTime", "end_time", "stopTime"));
        if (end <= start && start > 0) {
            double mins = parseDouble(firstStr(obj, "durationMinutes", "minutes"), 0);
            double secs = parseDouble(firstStr(obj, "durationSeconds", "duration", "seconds"), 0);
            if (mins > 0) end = start + Math.round(mins * 60_000.0);
            else if (secs > 0) end = start + Math.round(secs * 1000.0);
        }
        if (start <= 0 || end <= start) return null;
        double db = parseDouble(firstStr(obj, "db", "decibel", "avgDb", "soundLevel", "level"), -1);
        if (db < 0) {
            String valStr = obj.optString("value", "");
            if (valStr.startsWith("{")) {
                try { db = parseDouble(firstStr(new JSONObject(valStr), "avgDb", "db", "decibel"), 68.0); }
                catch (Exception e) { db = 68.0; }
            } else {
                db = parseDouble(valStr, 68.0);
            }
        }
        if (db <= 0 || db > 180) return null;
        String dev = firstStr(obj, "name", "device", "deviceName", "deviceCode", "model", "headphone");
        return new ListeningModels.Session(start, Math.min(end, start + MAX_SPAN_MS),
                Math.round(db * 10.0) / 10.0, dev.isEmpty() ? "未知耳机" : dev, obj.optString("source", "JSON"));
    }

    private static List<ListeningModels.Session> parseCsvText(String text) throws IOException {
        List<ListeningModels.Session> out = new ArrayList<>();
        BufferedReader br = new BufferedReader(new java.io.StringReader(text));
        List<String[]> rows = new ArrayList<>();
        String line;
        while ((line = br.readLine()) != null) {
            if (!line.trim().isEmpty()) rows.add(line.replace("\uFEFF", "").split(",(?=(?:[^\"]*\"[^\"]*\")*[^\"]*$)"));
        }
        if (rows.size() < 2) return out;
        // 兼容三星双表头 CSV：首行仅包含表名元数据，第二行才是真正字段名
        int headerIdx = (rows.size() > 2 && rows.get(0).length <= 4 && rows.get(1).length > rows.get(0).length) ? 1 : 0;
        String[] h = rows.get(headerIdx);
        int cStart = findCol(h, "start", "begin", "time", "开始");
        int cEnd = findCol(h, "end", "stop", "结束");
        int cDb = findCol(h, "db", "decibel", "sound", "分贝", "value");
        int cDev = findCol(h, "device", "headphone", "name", "model", "耳机", "设备");
        int cDur = findCol(h, "duration", "minutes", "seconds", "时长");
        if (cStart < 0) return out;

        for (int i = headerIdx + 1; i < rows.size(); i++) {
            String[] r = rows.get(i);
            long start = parseTime(cell(r, cStart));
            long end = cEnd >= 0 ? parseTime(cell(r, cEnd)) : 0;
            if (end <= start && cDur >= 0 && start > 0) {
                double dur = parseDouble(cell(r, cDur), 0);
                if (dur > 0) end = start + Math.round(dur * 60_000.0);
            }
            if (start <= 0 || end <= start) continue;
            double db = cDb >= 0 ? parseDouble(cell(r, cDb), 68.0) : 68.0;
            String dev = cDev >= 0 ? cell(r, cDev) : "CSV Audio";
            out.add(new ListeningModels.Session(start, Math.min(end, start + MAX_SPAN_MS), db, dev, "CSV"));
        }
        return out;
    }

    private static int findCol(String[] header, String... hints) {
        for (int i = 0; i < header.length; i++) {
            String norm = header[i].replace("\"", "").toLowerCase(Locale.ROOT).replaceAll("[\\s_-]+", "");
            for (String hint : hints) if (norm.contains(hint)) return i;
        }
        return -1;
    }

    private static String cell(String[] r, int idx) {
        return idx >= 0 && idx < r.length ? r[idx].trim().replaceAll("^\"|\"$", "") : "";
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
        if (raw == null || raw.trim().isEmpty()) return fallback;
        try { return Double.parseDouble(raw.trim()); } catch (Exception e) { return fallback; }
    }

    private static long parseTime(String raw) {
        if (raw == null) return 0;
        String t = raw.trim();
        int len = t.length();
        if (len == 0) return 0;
        // 快速通道：Apple 健康标准格式 "2026-12-01 08:30:00 +0800" 或 "2026-12-01 08:30:00"，零 SimpleDateFormat 开销
        if (len >= 19 && t.charAt(4) == '-' && t.charAt(7) == '-' && (t.charAt(10) == ' ' || t.charAt(10) == 'T')
                && t.charAt(13) == ':' && t.charAt(16) == ':') {
            int y = dig4(t, 0), mo = dig2(t, 5), d = dig2(t, 8);
            int hh = dig2(t, 11), mm = dig2(t, 14), ss = dig2(t, 17);
            if (y >= 1970 && mo >= 1 && mo <= 12 && d >= 1 && d <= 31 && hh >= 0 && mm >= 0 && ss >= 0) {
                java.util.Calendar cal = CACHED_CAL.get();
                cal.clear();
                cal.set(y, mo - 1, d, hh, mm, ss);
                long utc = cal.getTimeInMillis();
                if (len == 25 && (t.charAt(20) == '+' || t.charAt(20) == '-')) {
                    int offH = dig2(t, 21), offM = dig2(t, 23);
                    if (offH >= 0 && offM >= 0) {
                        long offMs = (offH * 60L + offM) * 60_000L;
                        return t.charAt(20) == '+' ? utc - offMs : utc + offMs;
                    }
                } else if (len == 19) {
                    return utc - java.util.TimeZone.getDefault().getOffset(utc);
                } else if (len == 20 && t.charAt(19) == 'Z') {
                    return utc;
                }
            }
        }
        if (t.matches("\\d+(\\.\\d+)?")) {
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
        return 0;
    }

    private static int dig2(String s, int off) {
        int a = s.charAt(off) - '0';
        int b = s.charAt(off + 1) - '0';
        return (a >= 0 && a <= 9 && b >= 0 && b <= 9) ? a * 10 + b : -1;
    }

    private static int dig4(String s, int off) {
        int hi = dig2(s, off), lo = dig2(s, off + 2);
        return (hi >= 0 && lo >= 0) ? hi * 100 + lo : -1;
    }

    private static String readBoundedText(InputStream in) throws IOException {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        byte[] buf = new byte[8192];
        int read;
        int total = 0;
        while ((read = in.read(buf)) > 0) {
            total += read;
            if (total > MAX_TEXT_BYTES) break;
            out.write(buf, 0, read);
        }
        return new String(out.toByteArray(), StandardCharsets.UTF_8);
    }
}
