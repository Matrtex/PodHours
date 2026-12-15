package dev.daipai.podhours;

import java.util.TimeZone;

/**
 * 零对象分配的纯整型公历时间戳、ASCII 数值与日期格式化引擎（兼容 minSdk 23，取代高频 Calendar / SimpleDateFormat）。
 */
public final class FastDateMath {
    public static final long DAY_MS = 86_400_000L;

    private FastDateMath() {}

    /** Howard Hinnant 公历转 Unix 天数算法（1970-01-01 为 0），纯整型运算零对象分配。 */
    public static long daysFromCivil(int y, int m, int d) {
        int yr = (m <= 2) ? (y - 1) : y;
        int era = (yr >= 0 ? yr : yr - 399) / 400;
        int yoe = yr - era * 400;
        int mp = m + (m > 2 ? -3 : 9);
        int doy = (153 * mp + 2) / 5 + d - 1;
        int doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
        return era * 146097L + doe - 719468L;
    }

    /** Unix 天数转公历，打包返回 (year << 9) | (month << 5) | day，零对象分配。 */
    public static int civilFromDays(long epochDay) {
        long z = epochDay + 719468L;
        long era = (z >= 0 ? z : z - 146096L) / 146097L;
        long doe = z - era * 146097L;
        long yoe = (doe - doe / 1460L + doe / 36524L - doe / 146096L) / 365L;
        int y = (int) (yoe + era * 400L);
        long doy = doe - (365L * yoe + yoe / 4L - yoe / 100L);
        long mp = (5L * doy + 2L) / 153L;
        int d = (int) (doy - (153L * mp + 2L) / 5L + 1L);
        int m = (int) (mp + (mp < 10L ? 3L : -9L));
        if (m <= 2) y += 1;
        return (y << 9) | (m << 5) | d;
    }

    public static int unpackYear(int packed) {
        return packed >>> 9;
    }

    public static int unpackMonth(int packed) {
        return (packed >>> 5) & 0xF;
    }

    public static int unpackDay(int packed) {
        return packed & 0x1F;
    }

    /** 返回星期几（0=周日, 1=周一 ... 6=周六），纯取模无 Calendar 开销。 */
    public static int dayOfWeek(long epochDay) {
        int r = (int) ((epochDay + 4L) % 7L);
        return r < 0 ? r + 7 : r;
    }

    /** 向下整除（兼容 Java 8 / minSdk 23，避免依赖 API 24 的 Math.floorDiv）。 */
    public static long floorDiv(long a, long b) {
        long q = a / b;
        if ((a ^ b) < 0 && q * b != a) q--;
        return q;
    }

    /** 获取指定时刻对应的本地毫秒时间戳（无夏令时区直接叠加常量偏移）。 */
    public static long toLocalMillis(long utcMs, TimeZone tz, boolean hasDst, int rawOffset) {
        return utcMs + (hasDst ? tz.getOffset(utcMs) : rawOffset);
    }

    /** 将 Unix 天数格式化为 "yyyy-MM-dd" 字符串。 */
    public static String formatIsoDay(long epochDay) {
        int p = civilFromDays(epochDay);
        char[] buf = new char[10];
        writeDigits4(buf, 0, unpackYear(p));
        buf[4] = '-';
        writeDigits2(buf, 5, unpackMonth(p));
        buf[7] = '-';
        writeDigits2(buf, 8, unpackDay(p));
        return new String(buf);
    }

    /** 将 Unix 天数格式化为 "M/d" 字符串（用于 14 天趋势横轴）。 */
    public static String formatMonthDay(long epochDay) {
        int p = civilFromDays(epochDay);
        return unpackMonth(p) + "/" + unpackDay(p);
    }

    /** 向 StringBuilder 追加 "yyyy-MM-dd HH:mm:ss"（用于零分配 CSV 导出）。 */
    public static void appendLocalDateTime(StringBuilder sb, long localMs) {
        long epochDay = floorDiv(localMs, DAY_MS);
        int secOfDay = (int) ((localMs - epochDay * DAY_MS) / 1000L);
        int hh = secOfDay / 3600;
        int rem = secOfDay - hh * 3600;
        int mm = rem / 60;
        int ss = rem - mm * 60;
        int p = civilFromDays(epochDay);
        appendDigits4(sb, unpackYear(p));
        sb.append('-');
        appendDigits2(sb, unpackMonth(p));
        sb.append('-');
        appendDigits2(sb, unpackDay(p));
        sb.append(' ');
        appendDigits2(sb, hh);
        sb.append(':');
        appendDigits2(sb, mm);
        sb.append(':');
        appendDigits2(sb, ss);
    }

    /** 直接从 UTF-8 字节切片解析 Apple 健康日期（如 "2026-12-01 08:30:00 +0800" 或 ISO-8601），零 String 与 Calendar 分配。 */
    public static long parseIsoBytes(byte[] buf, int off, int len, TimeZone localTz) {
        int end = off + len;
        while (off < end && (buf[off] & 0xFF) <= ' ') off++;
        while (end > off && (buf[end - 1] & 0xFF) <= ' ') end--;
        int n = end - off;
        if (n < 19) return 0L;
        byte sep1 = buf[off + 4];
        byte sep2 = buf[off + 7];
        byte sepT = buf[off + 10];
        if ((sep1 != '-' && sep1 != '/') || sep2 != sep1 || (sepT != ' ' && sepT != 'T')
                || buf[off + 13] != ':' || buf[off + 16] != ':') {
            return 0L;
        }
        int y = dig4(buf, off);
        int mo = dig2(buf, off + 5);
        int d = dig2(buf, off + 8);
        int hh = dig2(buf, off + 11);
        int mm = dig2(buf, off + 14);
        int ss = dig2(buf, off + 17);
        if (y < 1970 || mo < 1 || mo > 12 || d < 1 || d > 31 || hh < 0 || hh > 23 || mm < 0 || mm > 59 || ss < 0 || ss > 60) {
            return 0L;
        }
        long utcMs = daysFromCivil(y, mo, d) * DAY_MS + (hh * 3600L + mm * 60L + Math.min(ss, 59)) * 1000L;
        int pos = off + 19;
        // 跳过可选小数秒（如 .123）
        if (pos < end && buf[pos] == '.') {
            pos++;
            while (pos < end && buf[pos] >= '0' && buf[pos] <= '9') pos++;
        }
        while (pos < end && buf[pos] == ' ') pos++;
        if (pos >= end) {
            return utcMs - localTz.getOffset(utcMs);
        }
        byte tzSign = buf[pos];
        if (tzSign == 'Z' || tzSign == 'z') {
            return utcMs;
        }
        if (tzSign == '+' || tzSign == '-') {
            int rem = end - (pos + 1);
            int offH = -1, offM = -1;
            if (rem >= 4 && buf[pos + 3] != ':') {
                offH = dig2(buf, pos + 1);
                offM = dig2(buf, pos + 3);
            } else if (rem >= 5 && buf[pos + 3] == ':') {
                offH = dig2(buf, pos + 1);
                offM = dig2(buf, pos + 4);
            }
            if (offH >= 0 && offM >= 0) {
                long offMs = (offH * 60L + offM) * 60_000L;
                return tzSign == '+' ? utcMs - offMs : utcMs + offMs;
            }
        }
        return 0L;
    }

    /** 直接从 String 快速解析 ISO / Apple 健康时间，零 Calendar 分配。 */
    public static long parseIsoString(String raw, TimeZone localTz) {
        if (raw == null) return 0L;
        int s = 0, e = raw.length();
        while (s < e && raw.charAt(s) <= ' ') s++;
        while (e > s && raw.charAt(e - 1) <= ' ') e--;
        int n = e - s;
        if (n < 19) return 0L;
        char sep1 = raw.charAt(s + 4);
        char sep2 = raw.charAt(s + 7);
        char sepT = raw.charAt(s + 10);
        if ((sep1 != '-' && sep1 != '/') || sep2 != sep1 || (sepT != ' ' && sepT != 'T')
                || raw.charAt(s + 13) != ':' || raw.charAt(s + 16) != ':') {
            return 0L;
        }
        int y = dig4(raw, s);
        int mo = dig2(raw, s + 5);
        int d = dig2(raw, s + 8);
        int hh = dig2(raw, s + 11);
        int mm = dig2(raw, s + 14);
        int ss = dig2(raw, s + 17);
        if (y < 1970 || mo < 1 || mo > 12 || d < 1 || d > 31 || hh < 0 || hh > 23 || mm < 0 || mm > 59 || ss < 0 || ss > 60) {
            return 0L;
        }
        long utcMs = daysFromCivil(y, mo, d) * DAY_MS + (hh * 3600L + mm * 60L + Math.min(ss, 59)) * 1000L;
        int pos = s + 19;
        if (pos < e && raw.charAt(pos) == '.') {
            pos++;
            while (pos < e && raw.charAt(pos) >= '0' && raw.charAt(pos) <= '9') pos++;
        }
        while (pos < e && raw.charAt(pos) == ' ') pos++;
        if (pos >= e) {
            return utcMs - localTz.getOffset(utcMs);
        }
        char tzSign = raw.charAt(pos);
        if (tzSign == 'Z' || tzSign == 'z') {
            return utcMs;
        }
        if (tzSign == '+' || tzSign == '-') {
            int rem = e - (pos + 1);
            int offH = -1, offM = -1;
            if (rem >= 4 && raw.charAt(pos + 3) != ':') {
                offH = dig2(raw, pos + 1);
                offM = dig2(raw, pos + 3);
            } else if (rem >= 5 && raw.charAt(pos + 3) == ':') {
                offH = dig2(raw, pos + 1);
                offM = dig2(raw, pos + 4);
            }
            if (offH >= 0 && offM >= 0) {
                long offMs = (offH * 60L + offM) * 60_000L;
                return tzSign == '+' ? utcMs - offMs : utcMs + offMs;
            }
        }
        return 0L;
    }

    /** 零分配 ASCII 浮点数解析（支持正负号与常规小数，异常或科学计数法返回 fallback）。 */
    public static double parseAsciiDouble(byte[] buf, int off, int len, double fallback) {
        int end = off + len;
        while (off < end && (buf[off] & 0xFF) <= ' ') off++;
        while (end > off && (buf[end - 1] & 0xFF) <= ' ') end--;
        if (off >= end) return fallback;
        boolean neg = false;
        if (buf[off] == '-') {
            neg = true;
            off++;
        } else if (buf[off] == '+') {
            off++;
        }
        if (off >= end) return fallback;
        long intPart = 0;
        long fracPart = 0;
        double fracDiv = 1.0;
        boolean seenDot = false;
        boolean seenDigit = false;
        for (int i = off; i < end; i++) {
            int c = buf[i];
            if (c >= '0' && c <= '9') {
                seenDigit = true;
                int d = c - '0';
                if (!seenDot) {
                    intPart = intPart * 10L + d;
                } else if (fracDiv < 1e9) {
                    fracPart = fracPart * 10L + d;
                    fracDiv *= 10.0;
                }
            } else if (c == '.' && !seenDot) {
                seenDot = true;
            } else {
                return fallback;
            }
        }
        if (!seenDigit) return fallback;
        double val = intPart + (fracPart / fracDiv);
        return neg ? -val : val;
    }

    /** 判断字符串是否为纯非负数字/小数（替代正则 "\\d+(\\.\\d+)?"）。 */
    public static boolean isNumericAscii(String s) {
        int n = s.length();
        if (n == 0) return false;
        boolean dot = false;
        boolean digit = false;
        for (int i = 0; i < n; i++) {
            char c = s.charAt(i);
            if (c >= '0' && c <= '9') {
                digit = true;
            } else if (c == '.' && !dot) {
                dot = true;
            } else {
                return false;
            }
        }
        return digit;
    }

    private static int dig2(byte[] b, int off) {
        int a = b[off] - '0';
        int c = b[off + 1] - '0';
        return (a >= 0 && a <= 9 && c >= 0 && c <= 9) ? a * 10 + c : -1;
    }

    private static int dig4(byte[] b, int off) {
        int hi = dig2(b, off);
        int lo = dig2(b, off + 2);
        return (hi >= 0 && lo >= 0) ? hi * 100 + lo : -1;
    }

    private static int dig2(String s, int off) {
        int a = s.charAt(off) - '0';
        int c = s.charAt(off + 1) - '0';
        return (a >= 0 && a <= 9 && c >= 0 && c <= 9) ? a * 10 + c : -1;
    }

    private static int dig4(String s, int off) {
        int hi = dig2(s, off);
        int lo = dig2(s, off + 2);
        return (hi >= 0 && lo >= 0) ? hi * 100 + lo : -1;
    }

    private static void writeDigits2(char[] buf, int off, int v) {
        buf[off] = (char) ('0' + (v / 10));
        buf[off + 1] = (char) ('0' + (v % 10));
    }

    private static void writeDigits4(char[] buf, int off, int v) {
        buf[off] = (char) ('0' + (v / 1000) % 10);
        buf[off + 1] = (char) ('0' + (v / 100) % 10);
        buf[off + 2] = (char) ('0' + (v / 10) % 10);
        buf[off + 3] = (char) ('0' + (v % 10));
    }

    private static void appendDigits2(StringBuilder sb, int v) {
        sb.append((char) ('0' + (v / 10))).append((char) ('0' + (v % 10)));
    }

    private static void appendDigits4(StringBuilder sb, int v) {
        sb.append((char) ('0' + (v / 1000) % 10))
                .append((char) ('0' + (v / 100) % 10))
                .append((char) ('0' + (v / 10) % 10))
                .append((char) ('0' + (v % 10)));
    }
}
