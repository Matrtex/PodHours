package dev.daipai.podhours;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Calendar;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TimeZone;

/**
 * 聆听记录数据模型、180 天示例生成器与纯原生零装箱统计报告计算引擎（无高频 SimpleDateFormat / Calendar / Math.pow）。
 */
public final class ListeningModels {
    private static final long DAY_MS = FastDateMath.DAY_MS;
    // 声能查表：覆盖 0.0–180.0 dB（步进 0.1 dB），用 O(1) 数组查表替代十万次 Math.pow(10, db / 10)
    private static final double[] DB_ENERGY_LUT = new double[1801];
    static {
        for (int i = 0; i < DB_ENERGY_LUT.length; i++) {
            DB_ENERGY_LUT[i] = Math.pow(10.0, i / 100.0);
        }
    }

    private static double dbToEnergy(double db) {
        int idx = (int) Math.round(db * 10.0);
        if (idx >= 0 && idx < DB_ENERGY_LUT.length) return DB_ENERGY_LUT[idx];
        return Math.pow(10.0, db / 10.0);
    }

    public static final class Session {
        public final long startMs;
        public final long endMs;
        public final double db;
        public final String device;
        public final String source;

        public Session(long startMs, long endMs, double db, String device, String source) {
            this.startMs = startMs;
            this.endMs = endMs;
            this.db = db;
            this.device = device == null || device.isEmpty() ? "未知耳机" : device;
            this.source = source == null ? "" : source;
        }
    }

    public static final class DeviceStat {
        public final String name;
        public final double minutes;
        public final int percent;

        public DeviceStat(String name, double minutes, int percent) {
            this.name = name;
            this.minutes = minutes;
            this.percent = percent;
        }
    }

    public static final class DayPoint {
        public final String label;
        public final int minutes;

        public DayPoint(String label, int minutes) {
            this.label = label;
            this.minutes = minutes;
        }
    }

    public static final class Achievement {
        public final String title;
        public final String desc;
        public final boolean unlocked;

        public Achievement(String title, String desc, boolean unlocked) {
            this.title = title;
            this.desc = desc;
            this.unlocked = unlocked;
        }
    }

    public static final class Report {
        public final String sourceLabel;
        public final boolean isSample;
        public final String startDay;
        public final String endDay;
        public final long totalSeconds;
        public final int activeDays;
        public final int sessionCount;
        public final double avgDb;
        public final double peakDb;
        public final int highDbPct;
        public final int whoPct;
        public final int currentStreak;
        public final int bestStreak;
        public final int weekMinutes;
        public final int monthMinutes;
        public final int yearMinutes;
        public final String personaTitle;
        public final List<DeviceStat> devices;
        public final List<DayPoint> trend14;
        public final float[] hourMinutes;
        public final List<Achievement> achievements;
        public final List<Session> rawSessions;

        Report(String sourceLabel, boolean isSample, String startDay, String endDay, long totalSeconds,
               int activeDays, int sessionCount, double avgDb, double peakDb, int highDbPct, int whoPct,
               int currentStreak, int bestStreak, int weekMinutes, int monthMinutes, int yearMinutes,
               String personaTitle, List<DeviceStat> devices, List<DayPoint> trend14,
               float[] hourMinutes, List<Achievement> achievements, List<Session> rawSessions) {
            this.sourceLabel = sourceLabel;
            this.isSample = isSample;
            this.startDay = startDay;
            this.endDay = endDay;
            this.totalSeconds = totalSeconds;
            this.activeDays = activeDays;
            this.sessionCount = sessionCount;
            this.avgDb = avgDb;
            this.peakDb = peakDb;
            this.highDbPct = highDbPct;
            this.whoPct = whoPct;
            this.currentStreak = currentStreak;
            this.bestStreak = bestStreak;
            this.weekMinutes = weekMinutes;
            this.monthMinutes = monthMinutes;
            this.yearMinutes = yearMinutes;
            this.personaTitle = personaTitle;
            this.devices = devices;
            this.trend14 = trend14;
            this.hourMinutes = hourMinutes;
            this.achievements = achievements;
            this.rawSessions = rawSessions;
        }

        public WearSummary toWearSummary() {
            if (totalSeconds < 1 || activeDays < 1 || sessionCount < 1) return null;
            String json = "{\"start\":\"" + startDay + "\",\"end\":\"" + endDay
                    + "\",\"seconds\":" + totalSeconds + ",\"activeDays\":" + activeDays
                    + ",\"sessions\":" + sessionCount + ",\"averageDb\":" + Math.round(avgDb) + "}";
            return WearSummary.read(json);
        }

        public String toCsv() {
            TimeZone tz = TimeZone.getDefault();
            boolean hasDst = tz.useDaylightTime();
            int rawOff = tz.getRawOffset();
            StringBuilder sb = new StringBuilder(Math.max(256, rawSessions.size() * 64));
            sb.append("start,end,duration_min,db,device,source\n");
            for (int i = 0; i < rawSessions.size(); i++) {
                Session s = rawSessions.get(i);
                double mins = Math.round(((s.endMs - s.startMs) / 60000.0) * 10.0) / 10.0;
                FastDateMath.appendLocalDateTime(sb, FastDateMath.toLocalMillis(s.startMs, tz, hasDst, rawOff));
                sb.append(',');
                FastDateMath.appendLocalDateTime(sb, FastDateMath.toLocalMillis(s.endMs, tz, hasDst, rawOff));
                sb.append(',').append(mins).append(',').append(s.db).append(",\"");
                appendCsvEscaped(sb, s.device);
                sb.append("\",\"");
                appendCsvEscaped(sb, s.source);
                sb.append("\"\n");
            }
            return sb.toString();
        }

        private static void appendCsvEscaped(StringBuilder sb, String text) {
            for (int i = 0; i < text.length(); i++) {
                char c = text.charAt(i);
                if (c == '"') sb.append("\"\"");
                else sb.append(c);
            }
        }
    }

    public static double whoAllowedHours(double db) {
        return 40.0 * Math.pow(2.0, (80.0 - db) / 3.0);
    }

    public static String formatMinutes(double minutes) {
        long m = Math.round(minutes);
        if (m < 60) return m + " 分钟";
        long h = m / 60;
        long r = m % 60;
        return r == 0 ? h + " 小时" : h + " 小时 " + r + " 分";
    }

    public static List<Session> generateSample() {
        TimeZone tz = TimeZone.getDefault();
        boolean hasDst = tz.useDaylightTime();
        int rawOff = tz.getRawOffset();
        long nowLocal = FastDateMath.toLocalMillis(System.currentTimeMillis(), tz, hasDst, rawOff);
        long todayEpoch = FastDateMath.floorDiv(nowLocal, DAY_MS);

        String[] names = { "AirPods Pro 3", "Sony WH-1000XM6", "AirPods Max (USB-C)", "HUAWEI FreeBuds Pro 4" };
        double[] baseDb = { 68.0, 74.0, 71.0, 66.0 };

        List<Session> rows = new ArrayList<>(640);
        long[] seed = { 20261213L };
        for (int offset = 179; offset >= 0; offset--) {
            long epochDay = todayEpoch - offset;
            int dow = FastDateMath.dayOfWeek(epochDay);
            boolean weekend = (dow == 0 || dow == 6);
            if (offset > 28 && offset < 165 && nextRand(seed) < 0.14) continue;
            long dayLocalBase = epochDay * DAY_MS;
            long baseUtc = dayLocalBase - (hasDst ? tz.getOffset(dayLocalBase - rawOff) : rawOff);
            if (!weekend) {
                addSampleBlock(rows, baseUtc + (8 * 60 + (int) (nextRand(seed) * 25)) * 60_000L,
                        36 + (int) (nextRand(seed) * 24), names[0], baseDb[0] + 3.0, seed);
                int devIdx = offset % 3 == 0 ? 2 : 1;
                addSampleBlock(rows, baseUtc + (14 * 60 + (int) (nextRand(seed) * 45)) * 60_000L,
                        55 + (int) (nextRand(seed) * 50), names[devIdx], baseDb[devIdx] + 1.0, seed);
                if (nextRand(seed) > 0.35) {
                    addSampleBlock(rows, baseUtc + (22 * 60 + (int) (nextRand(seed) * 40)) * 60_000L,
                            28 + (int) (nextRand(seed) * 32), names[3], baseDb[3] - 4.0, seed);
                }
            } else {
                addSampleBlock(rows, baseUtc + (10 * 60 + (int) (nextRand(seed) * 40)) * 60_000L,
                        75 + (int) (nextRand(seed) * 60), names[2], baseDb[2] + 1.5, seed);
                addSampleBlock(rows, baseUtc + (19 * 60 + (int) (nextRand(seed) * 45)) * 60_000L,
                        70 + (int) (nextRand(seed) * 90), names[1], baseDb[1] - 1.0, seed);
            }
        }
        return rows;
    }

    private static double nextRand(long[] seed) {
        seed[0] = (seed[0] * 1664525L + 1013904223L) & 0xFFFFFFFFL;
        return seed[0] / 4294967296.0;
    }

    private static void addSampleBlock(List<Session> out, long startMs, int mins, String dev, double dbBase, long[] seed) {
        long end = startMs + mins * 60_000L;
        double db = Math.max(48.0, Math.min(90.0, Math.round((dbBase + (nextRand(seed) - 0.45) * 6.5) * 10.0) / 10.0));
        out.add(new Session(startMs, end, db, dev, "Sample Data"));
    }

    /** 可变双精度累加器，避免设备时长 Map 每次迭代反复装箱 Double 对象。 */
    private static final class DoubleBox {
        double value;
    }

    public static Report buildReport(List<Session> input, String sourceLabel, boolean isSample) {
        List<Session> rows = new ArrayList<>(input);
        Collections.sort(rows, (a, b) -> Long.compare(a.startMs, b.startMs));

        TimeZone tz = TimeZone.getDefault();
        boolean hasDst = tz.useDaylightTime();
        int rawOff = tz.getRawOffset();
        long nowMs = System.currentTimeMillis();
        long endRef = rows.isEmpty() ? nowMs : rows.get(rows.size() - 1).endMs;
        long endLocalDay = FastDateMath.floorDiv(FastDateMath.toLocalMillis(endRef, tz, hasDst, rawOff), DAY_MS);
        long trendStartDay = endLocalDay - 13L;
        double[] trendMins = new double[14];

        // 预先算出 UTC 当前自然周/月/年精确毫秒边界，循环内仅做 3 次整数比较，彻底替代十万次 Calendar 调用
        Calendar utcCal = Calendar.getInstance(TimeZone.getTimeZone("UTC"));
        int curYear = utcCal.get(Calendar.YEAR);
        int curMonth = utcCal.get(Calendar.MONTH) + 1;
        long yearStartMs = FastDateMath.daysFromCivil(curYear, 1, 1) * DAY_MS;
        long yearEndMs = FastDateMath.daysFromCivil(curYear + 1, 1, 1) * DAY_MS;
        long monthStartMs = FastDateMath.daysFromCivil(curYear, curMonth, 1) * DAY_MS;
        long monthEndMs = (curMonth == 12 ? FastDateMath.daysFromCivil(curYear + 1, 1, 1)
                : FastDateMath.daysFromCivil(curYear, curMonth + 1, 1)) * DAY_MS;
        long todayUtcDay = FastDateMath.floorDiv(nowMs, DAY_MS);
        int utcDow = FastDateMath.dayOfWeek(todayUtcDay); // 0=Sun..6=Sat
        int daysFromMon = (utcDow == 0) ? 6 : (utcDow - 1);
        long weekStartMs = (todayUtcDay - daysFromMon) * DAY_MS;
        long weekEndMs = weekStartMs + 7L * DAY_MS;

        Map<String, DoubleBox> devices = new HashMap<>(16);
        float[] hours = new float[24];
        double totalMin = 0, energy = 0, peak = 0, highMin = 0, nightMin = 0, weekDose = 0;
        double weekM = 0, monthM = 0, yearM = 0;
        long weekCutMs = endRef - 7L * DAY_MS;

        // 利用已排序特性单遍 O(n) 统计活跃天数与连续打卡（零 HashMap / 零 Date / 零 SimpleDateFormat）
        int activeDays = 0;
        int bestStreak = 0;
        int curRun = 0;
        long lastDay = Long.MIN_VALUE;

        for (int i = 0; i < rows.size(); i++) {
            Session s = rows.get(i);
            double min = (s.endMs - s.startMs) / 60000.0;
            if (min <= 0.0) continue;

            totalMin += min;
            energy += min * dbToEnergy(s.db);
            if (s.db > peak) peak = s.db;
            if (s.db >= 80.0) highMin += min;

            DoubleBox devBox = devices.get(s.device);
            if (devBox == null) {
                devBox = new DoubleBox();
                devices.put(s.device, devBox);
            }
            devBox.value += min;

            long localMs = FastDateMath.toLocalMillis(s.startMs, tz, hasDst, rawOff);
            long day = FastDateMath.floorDiv(localMs, DAY_MS);
            if (day != lastDay) {
                activeDays++;
                curRun = (lastDay != Long.MIN_VALUE && day == lastDay + 1L) ? (curRun + 1) : 1;
                if (curRun > bestStreak) bestStreak = curRun;
                lastDay = day;
            }
            if (day >= trendStartDay && day <= endLocalDay) {
                trendMins[(int) (day - trendStartDay)] += min;
            }

            int h = (int) ((localMs - day * DAY_MS) / 3_600_000L);
            if (h >= 0 && h < 24) {
                hours[h] += (float) min;
                if (h >= 23 || h < 5) nightMin += min;
            }

            if (s.startMs >= weekCutMs) {
                weekDose += (min / 60.0) / whoAllowedHours(s.db);
            }
            if (s.startMs >= yearStartMs && s.startMs < yearEndMs) {
                yearM += min;
                if (s.startMs >= monthStartMs && s.startMs < monthEndMs) monthM += min;
            }
            if (s.startMs >= weekStartMs && s.startMs < weekEndMs) {
                weekM += min;
            }
        }

        double avgDb = totalMin > 0 ? Math.round((10.0 * Math.log10(energy / totalMin)) * 10.0) / 10.0 : 0.0;
        int highPct = totalMin > 0 ? (int) Math.round((highMin / totalMin) * 100.0) : 0;
        int whoPct = (int) Math.round(weekDose * 100.0);

        List<DeviceStat> devList = new ArrayList<>(devices.size());
        for (Map.Entry<String, DoubleBox> e : devices.entrySet()) {
            double v = e.getValue().value;
            int pct = totalMin > 0 ? (int) Math.round((v / totalMin) * 100.0) : 0;
            devList.add(new DeviceStat(e.getKey(), v, pct));
        }
        Collections.sort(devList, (a, b) -> Double.compare(b.minutes, a.minutes));

        List<DayPoint> trend14 = new ArrayList<>(14);
        for (int i = 0; i < 14; i++) {
            long d = trendStartDay + i;
            trend14.add(new DayPoint(FastDateMath.formatMonthDay(d), (int) Math.round(trendMins[i])));
        }

        String persona = nightMin > totalMin * 0.25 ? "深夜声波漫游者"
                : (avgDb <= 68 ? "轻声细腻护耳家" : (totalMin >= 18000 ? "重度沉浸发烧友" : "全天候节律聆听者"));

        List<Achievement> ach = Arrays.asList(
                new Achievement("初次聆听", "导入第一段音频记录", !rows.isEmpty()),
                new Achievement("百小时俱乐部", "累计聆听 100 小时", totalMin >= 6000),
                new Achievement("三百小时达人", "累计聆听 300 小时", totalMin >= 18000),
                new Achievement("七日连听", "连续 7 天保持聆听", bestStreak >= 7),
                new Achievement("月度坚持", "连续 30 天保持聆听", bestStreak >= 30),
                new Achievement("温柔耳朵", "平均声级不超过 70 dB", totalMin > 0 && avgDb <= 70),
                new Achievement("安全守护周", "近 7 天 WHO 负荷 < 100%", totalMin > 0 && whoPct < 100),
                new Achievement("夜猫子电台", "深夜累计聆听 10 小时", nightMin >= 600),
                new Achievement("多设备玩家", "使用过 3 款以上耳机", devices.size() >= 3),
                new Achievement("长时专注", "活跃天数达到 60 天", activeDays >= 60)
        );

        long startLocalDay = rows.isEmpty() ? endLocalDay
                : FastDateMath.floorDiv(FastDateMath.toLocalMillis(rows.get(0).startMs, tz, hasDst, rawOff), DAY_MS);
        String sDay = FastDateMath.formatIsoDay(startLocalDay);
        String eDay = FastDateMath.formatIsoDay(endLocalDay);
        return new Report(sourceLabel, isSample, sDay, eDay, Math.round(totalMin * 60.0),
                activeDays, rows.size(), avgDb, Math.round(peak * 10.0) / 10.0, highPct, whoPct,
                curRun, bestStreak, (int) Math.round(weekM), (int) Math.round(monthM), (int) Math.round(yearM),
                persona, devList, trend14, hours, ach, rows);
    }
}
