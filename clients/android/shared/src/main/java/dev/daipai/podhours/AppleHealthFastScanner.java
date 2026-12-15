package dev.daipai.podhours;

import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TimeZone;

/**
 * 零分配 UTF-8 字节流 Apple 健康 export.xml 极速扫描器：
 * 利用 Boyer-Moore-Horspool 坏字符跳转表直接掠过 98% 无关健康节点，仅在命中耳机音频暴露标签时做原位属性切片解析。
 */
final class AppleHealthFastScanner {
    private static final long MAX_SPAN_MS = 86_400_000L;
    private static final int BUF_SIZE = 65536;
    private static final int KEEP_TAIL = 8192;

    private static final byte[] NEEDLE = ascii("HKQuantityTypeIdentifierHeadphoneAudioExposure");
    private static final byte[] TAG_RECORD = ascii("<Record");
    private static final byte[] ATTR_START = ascii("startDate");
    private static final byte[] ATTR_END = ascii("endDate");
    private static final byte[] ATTR_VALUE = ascii("value");
    private static final byte[] ATTR_DEVICE = ascii("device");
    private static final byte[] ATTR_SOURCE = ascii("sourceName");
    private static final byte[] KEY_DEV_NAME = ascii("name:");

    // Boyer-Moore-Horspool 256 字节跳转表
    private static final int[] BMH_SKIP = new int[256];
    static {
        Arrays.fill(BMH_SKIP, NEEDLE.length);
        for (int i = 0; i < NEEDLE.length - 1; i++) {
            BMH_SKIP[NEEDLE[i] & 0xFF] = NEEDLE.length - 1 - i;
        }
    }

    private AppleHealthFastScanner() {}

    /** 从原始 UTF-8 字节流（或 ZipInputStream）高速提取全部耳机音频暴露记录。 */
    static List<ListeningModels.Session> scan(InputStream in) throws IOException {
        List<ListeningModels.Session> out = new ArrayList<>(512);
        byte[] buf = new byte[BUF_SIZE];
        int filled = 0;
        int scanFrom = 0;
        TimeZone localTz = TimeZone.getDefault();
        // 耳机与来源名称驻留池：十万条记录通常仅数个设备名，极大降低堆内存碎片
        Map<String, String> internPool = new HashMap<>(32);
        int[] valRange = new int[2];

        while (true) {
            int n = in.read(buf, filled, buf.length - filled);
            boolean eof = (n < 0);
            if (n > 0) filled += n;

            int needleLen = NEEDLE.length;
            int limit = filled - needleLen;
            int pos = scanFrom;

            while (pos <= limit) {
                int hit = NativeAccel.isLoaded()
                        ? NativeAccel.findBytes(buf, pos, limit, NEEDLE, BMH_SKIP)
                        : findBytesJava(buf, pos, limit);
                if (hit < 0) {
                    pos = limit + 1;
                    break;
                }
                pos = hit;
                // 命中目标类型串：向前回溯找 '<Record'，并从 '<Record' 之后以 quote=0 严格扫描至闭合 '>'
                int tagStart = findRecordStart(buf, pos);
                if (tagStart >= 0) {
                    int tagEnd = findTagEnd(buf, tagStart + TAG_RECORD.length, filled);
                    if (tagEnd < 0) {
                        if (!eof) {
                            // 标签跨块截断：从 tagStart 移到缓冲区头部并继续读取后续字节
                            int keep = filled - tagStart;
                            if (keep < buf.length) {
                                System.arraycopy(buf, tagStart, buf, 0, keep);
                                filled = keep;
                                scanFrom = 0;
                                break;
                            }
                        }
                        pos += needleLen;
                        continue;
                    }
                    parseRecordTag(buf, tagStart, tagEnd, localTz, internPool, valRange, out);
                    pos = tagEnd + 1;
                    continue;
                }
                pos += needleLen;
            }

            if (eof) break;

            // 正常滑窗：仅保留尾部重叠区，防止跨块边界漏掉目标串或标签前半段
            if (pos > limit) {
                int keep = Math.min(filled, KEEP_TAIL);
                int drop = filled - keep;
                if (drop > 0) {
                    System.arraycopy(buf, drop, buf, 0, keep);
                    filled = keep;
                    scanFrom = Math.max(0, pos - drop);
                } else {
                    scanFrom = pos;
                }
            }
        }
        return out;
    }

    private static void parseRecordTag(byte[] buf, int tagStart, int tagEnd, TimeZone localTz,
                                       Map<String, String> internPool, int[] range,
                                       List<ListeningModels.Session> out) {
        long start = 0L;
        if (findAttr(buf, tagStart, tagEnd, ATTR_START, range)) {
            start = FastDateMath.parseIsoBytes(buf, range[0], range[1], localTz);
        }
        if (start <= 0L) return;

        long end = 0L;
        if (findAttr(buf, tagStart, tagEnd, ATTR_END, range)) {
            end = FastDateMath.parseIsoBytes(buf, range[0], range[1], localTz);
        }
        if (end <= start) return;

        double db = Double.NaN;
        if (findAttr(buf, tagStart, tagEnd, ATTR_VALUE, range)) {
            db = FastDateMath.parseAsciiDouble(buf, range[0], range[1], Double.NaN);
        }
        if (!Double.isFinite(db) || db <= 0.0 || db > 180.0) return;

        String src = "Apple Audio";
        if (findAttr(buf, tagStart, tagEnd, ATTR_SOURCE, range) && range[1] > 0) {
            src = internDecode(buf, range[0], range[1], internPool);
        }
        String dev = src;
        if (findAttr(buf, tagStart, tagEnd, ATTR_DEVICE, range) && range[1] > 0) {
            String extracted = extractDeviceName(buf, range[0], range[1], internPool);
            if (extracted != null && !extracted.isEmpty()) dev = extracted;
        }
        out.add(new ListeningModels.Session(start, Math.min(end, start + MAX_SPAN_MS), db, dev, src));
    }

    /** 在命中位置之前回溯查找最近的 "<Record"（最大回溯 4096 字节）。 */
    private static int findRecordStart(byte[] buf, int hitPos) {
        int floor = Math.max(0, hitPos - 4096);
        for (int i = hitPos; i >= floor; i--) {
            if (buf[i] == '<') {
                if (i + TAG_RECORD.length < buf.length && matchBytes(buf, i, TAG_RECORD)) {
                    byte after = buf[i + TAG_RECORD.length];
                    if (after == ' ' || after == '\t' || after == '\n' || after == '\r') {
                        return i;
                    }
                }
                return -1;
            }
        }
        return -1;
    }

    /** 查找当前 XML 开始标签闭合符 '>'（正确忽略属性值引号内的 '>'）。 */
    private static int findTagEnd(byte[] buf, int from, int limit) {
        byte quote = 0;
        for (int i = from; i < limit; i++) {
            byte b = buf[i];
            if (quote == 0) {
                if (b == '"' || b == '\'') quote = b;
                else if (b == '>') return i;
            } else if (b == quote) {
                quote = 0;
            }
        }
        return -1;
    }

    /** 在 <Record ...> 字节切片内零分配查找指定属性值的起止区间（outRange[0]=off, outRange[1]=len）。 */
    private static boolean findAttr(byte[] buf, int tagStart, int tagEnd, byte[] name, int[] outRange) {
        int nLen = name.length;
        int i = tagStart + TAG_RECORD.length;
        while (i < tagEnd) {
            while (i < tagEnd && isAsciiWhitespace(buf[i])) i++;
            if (i >= tagEnd || buf[i] == '/' || buf[i] == '>') return false;
            int kStart = i;
            while (i < tagEnd && buf[i] != '=' && !isAsciiWhitespace(buf[i]) && buf[i] != '>') i++;
            int kLen = i - kStart;
            while (i < tagEnd && isAsciiWhitespace(buf[i])) i++;
            if (i >= tagEnd || buf[i] != '=') continue;
            i++;
            while (i < tagEnd && isAsciiWhitespace(buf[i])) i++;
            if (i >= tagEnd) return false;
            byte q = buf[i];
            if (q != '"' && q != '\'') continue;
            int vStart = ++i;
            while (i < tagEnd && buf[i] != q) i++;
            int vLen = i - vStart;
            if (i < tagEnd) i++;
            if (kLen == nLen && matchBytes(buf, kStart, name)) {
                outRange[0] = vStart;
                outRange[1] = vLen;
                return true;
            }
        }
        return false;
    }

    /** 从 device 属性中提取 "name:([^,>]+)"（处理 Apple XML 转义后的 &gt; 结尾）。 */
    private static String extractDeviceName(byte[] buf, int off, int len, Map<String, String> pool) {
        int end = off + len;
        int kLen = KEY_DEV_NAME.length;
        for (int i = off; i <= end - kLen; i++) {
            if (matchBytes(buf, i, KEY_DEV_NAME)) {
                int vStart = i + kLen;
                int vEnd = vStart;
                while (vEnd < end && buf[vEnd] != ',' && buf[vEnd] != '>') {
                    if (buf[vEnd] == '&' && vEnd + 3 < end
                            && buf[vEnd + 1] == 'g' && buf[vEnd + 2] == 't' && buf[vEnd + 3] == ';') {
                        break;
                    }
                    vEnd++;
                }
                return internDecode(buf, vStart, vEnd - vStart, pool);
            }
        }
        return null;
    }

    /** 按需解码常见 XML 实体并驻留字符串，仅裁剪 ASCII 空白避免误裁 UTF-8 中文多字节序列。 */
    private static String internDecode(byte[] buf, int off, int len, Map<String, String> pool) {
        int end = off + len;
        while (off < end && isAsciiWhitespace(buf[off])) off++;
        while (end > off && isAsciiWhitespace(buf[end - 1])) end--;
        int cleanLen = end - off;
        if (cleanLen <= 0) return "";
        String raw = new String(buf, off, cleanLen, StandardCharsets.UTF_8);
        String cached = pool.get(raw);
        if (cached != null) return cached;
        String decoded = raw.indexOf('&') >= 0 ? unescapeXml(raw) : raw;
        if (pool.size() < 256) pool.put(raw, decoded);
        return decoded;
    }

    private static boolean isAsciiWhitespace(byte b) {
        return b == ' ' || b == '\t' || b == '\r' || b == '\n';
    }

    private static String unescapeXml(String s) {
        return s.replace("&amp;", "&")
                .replace("&quot;", "\"")
                .replace("&apos;", "'")
                .replace("&lt;", "<")
                .replace("&gt;", ">");
    }

    private static boolean matchBytes(byte[] buf, int off, byte[] target) {
        for (int i = 0; i < target.length; i++) {
            if (buf[off + i] != target[i]) return false;
        }
        return true;
    }

    /** 未加载原生 .so 时的纯 Java Boyer-Moore-Horspool 兜底扫描实现。 */
    private static int findBytesJava(byte[] buf, int start, int limit) {
        int lastIdx = NEEDLE.length - 1;
        int pos = start;
        while (pos <= limit) {
            int j = lastIdx;
            while (j >= 0 && buf[pos + j] == NEEDLE[j]) j--;
            if (j < 0) return pos;
            pos += BMH_SKIP[buf[pos + lastIdx] & 0xFF];
        }
        return -1;
    }

    private static byte[] ascii(String s) {
        return s.getBytes(StandardCharsets.US_ASCII);
    }
}
