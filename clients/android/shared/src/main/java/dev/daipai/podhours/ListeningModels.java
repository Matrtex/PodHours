package dev.daipai.podhours;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TimeZone;

/**
 * 聆听记录数据模型、180 天示例生成器与纯原生统计报告计算引擎（含 WHO 负荷、趋势、24h 分布与成就）。
 */
public final class ListeningModels {
    private static final long DAY_MS = 86_400_000L;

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
            StringBuilder sb = new StringBuilder("start,end,duration_min,db,device,source\n");
            SimpleDateFormat fmt = new SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US);
            for (Session s : rawSessions) {
                double mins = Math.round(((s.endMs - s.startMs) / 60000.0) * 10.0) / 10.0;
                sb.append(fmt.format(new Date(s.startMs))).append(',')
                        .append(fmt.format(new Date(s.endMs))).append(',')
                        .append(mins).append(',').append(s.db).append(',')
                        .append('"').append(s.device.replace("\"", "\"\"")).append('"').append(',')
                        .append('"').append(s.source.replace("\"", "\"\"")).append('"').append('\n');
            }
            return sb.toString();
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
        Calendar now = Calendar.getInstance();
        now.set(Calendar.MINUTE, 0);
        now.set(Calendar.SECOND, 0);
        now.set(Calendar.MILLISECOND, 0);
        long exportMs = now.getTimeInMillis();
        String[] names = { "AirPods Pro 3", "Sony WH-1000XM6", "AirPods Max (USB-C)", "HUAWEI FreeBuds Pro 4" };
        double[] baseDb = { 68.0, 74.0, 71.0, 66.0 };

        List<Session> rows = new ArrayList<>(1200);
        long[] seed = { 20261213L };
        for (int offset = 179; offset >= 0; offset--) {
            long dayCenter = exportMs - offset * DAY_MS;
            Calendar c = Calendar.getInstance();
            c.setTimeInMillis(dayCenter);
            boolean weekend = c.get(Calendar.DAY_OF_WEEK) == Calendar.SATURDAY
                    || c.get(Calendar.DAY_OF_WEEK) == Calendar.SUNDAY;
            if (offset > 28 && offset < 165 && nextRand(seed) < 0.14) continue;
            c.set(Calendar.HOUR_OF_DAY, 0);
            c.set(Calendar.MINUTE, 0);
            long base = c.getTimeInMillis();
            if (!weekend) {
                addSampleBlock(rows, base + (8 * 60 + (int) (nextRand(seed) * 25)) * 60_000L,
                        36 + (int) (nextRand(seed) * 24), names[0], baseDb[0] + 3.0, seed);
                int devIdx = offset % 3 == 0 ? 2 : 1;
                addSampleBlock(rows, base + (14 * 60 + (int) (nextRand(seed) * 45)) * 60_000L,
                        55 + (int) (nextRand(seed) * 50), names[devIdx], baseDb[devIdx] + 1.0, seed);
                if (nextRand(seed) > 0.35) {
                    addSampleBlock(rows, base + (22 * 60 + (int) (nextRand(seed) * 40)) * 60_000L,
                            28 + (int) (nextRand(seed) * 32), names[3], baseDb[3] - 4.0, seed);
                }
            } else {
                addSampleBlock(rows, base + (10 * 60 + (int) (nextRand(seed) * 40)) * 60_000L,
                        75 + (int) (nextRand(seed) * 60), names[2], baseDb[2] + 1.5, seed);
                addSampleBlock(rows, base + (19 * 60 + (int) (nextRand(seed) * 45)) * 60_000L,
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

    public static Report buildReport(List<Session> input, String sourceLabel, boolean isSample) {
        List<Session> rows = new ArrayList<>(input);
        Collections.sort(rows, (a, b) -> Long.compare(a.startMs, b.startMs));
        SimpleDateFormat dayFmt = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
        SimpleDateFormat mdFmt = new SimpleDateFormat("M/d", Locale.US);

        long endRef = rows.isEmpty() ? System.currentTimeMillis() : rows.get(rows.size() - 1).endMs;
        Map<String, Double> days = new LinkedHashMap<>();
        Map<String, Double> devices = new LinkedHashMap<>();
        float[] hours = new float[24];
        double totalMin = 0, energy = 0, peak = 0, highMin = 0, nightMin = 0, weekDose = 0;

        Calendar utcNow = Calendar.getInstance(TimeZone.getTimeZone("UTC"));
        int curYear = utcNow.get(Calendar.YEAR);
        int curMonth = utcNow.get(Calendar.MONTH);
        int curWeek = utcNow.get(Calendar.WEEK_OF_YEAR);
        double weekM = 0, monthM = 0, yearM = 0;
        Calendar tmp = Calendar.getInstance();
        Calendar utcTmp = Calendar.getInstance(TimeZone.getTimeZone("UTC"));

        for (Session s : rows) {
            double min = Math.max(0.0, (s.endMs - s.startMs) / 60000.0);
            if (min <= 0) continue;
            totalMin += min;
            energy += min * Math.pow(10.0, s.db / 10.0);
            if (s.db > peak) peak = s.db;
            if (s.db >= 80.0) highMin += min;

            String dayKey = dayFmt.format(new Date(s.startMs));
            Double dPrev = days.get(dayKey);
            days.put(dayKey, (dPrev == null ? 0.0 : dPrev) + min);
            Double devPrev = devices.get(s.device);
            devices.put(s.device, (devPrev == null ? 0.0 : devPrev) + min);

            tmp.setTimeInMillis(s.startMs);
            int h = tmp.get(Calendar.HOUR_OF_DAY);
            hours[h] += (float) min;
            if (h >= 23 || h < 5) nightMin += min;
            if (s.startMs >= endRef - 7 * DAY_MS) weekDose += (min / 60.0) / whoAllowedHours(s.db);

            utcTmp.setTimeInMillis(s.startMs);
            if (utcTmp.get(Calendar.YEAR) == curYear) {
                yearM += min;
                if (utcTmp.get(Calendar.MONTH) == curMonth) monthM += min;
                if (utcTmp.get(Calendar.WEEK_OF_YEAR) == curWeek) weekM += min;
            }
        }

        double avgDb = totalMin > 0 ? Math.round((10.0 * Math.log10(energy / totalMin)) * 10.0) / 10.0 : 0.0;
        int highPct = totalMin > 0 ? (int) Math.round((highMin / totalMin) * 100.0) : 0;
        int whoPct = (int) Math.round(weekDose * 100.0);

        List<DeviceStat> devList = new ArrayList<>();
        for (Map.Entry<String, Double> e : devices.entrySet()) {
            int pct = totalMin > 0 ? (int) Math.round((e.getValue() / totalMin) * 100.0) : 0;
            devList.add(new DeviceStat(e.getKey(), e.getValue(), pct));
        }
        Collections.sort(devList, (a, b) -> Double.compare(b.minutes, a.minutes));

        List<DayPoint> trend14 = new ArrayList<>(14);
        for (int i = 13; i >= 0; i--) {
            Date dt = new Date(endRef - i * DAY_MS);
            Double v = days.get(dayFmt.format(dt));
            trend14.add(new DayPoint(mdFmt.format(dt), v == null ? 0 : (int) Math.round(v)));
        }

        List<String> sortedDays = new ArrayList<>(days.keySet());
        Collections.sort(sortedDays);
        int bestStreak = 0, run = 0;
        long prevDay = -1;
        for (String key : sortedDays) {
            try {
                long cur = dayFmt.parse(key).getTime();
                run = (prevDay > 0 && Math.round((cur - prevDay) / (double) DAY_MS) == 1) ? run + 1 : 1;
                bestStreak = Math.max(bestStreak, run);
                prevDay = cur;
            } catch (Exception ignored) { }
        }

        String persona = nightMin > totalMin * 0.25 ? "深夜声波漫游者"
                : (avgDb <= 68 ? "轻声细腻护耳家" : (totalMin >= 18000 ? "重度沉浸发烧友" : "全天候节律聆听者"));

        List<Achievement> ach = new ArrayList<>();
        ach.add(new Achievement("初次聆听", "导入第一段音频记录", !rows.isEmpty()));
        ach.add(new Achievement("百小时俱乐部", "累计聆听 100 小时", totalMin >= 6000));
        ach.add(new Achievement("三百小时达人", "累计聆听 300 小时", totalMin >= 18000));
        ach.add(new Achievement("七日连听", "连续 7 天保持聆听", bestStreak >= 7));
        ach.add(new Achievement("月度坚持", "连续 30 天保持聆听", bestStreak >= 30));
        ach.add(new Achievement("温柔耳朵", "平均声级不超过 70 dB", totalMin > 0 && avgDb <= 70));
        ach.add(new Achievement("安全守护周", "近 7 天 WHO 负荷 < 100%", totalMin > 0 && whoPct < 100));
        ach.add(new Achievement("夜猫子电台", "深夜累计聆听 10 小时", nightMin >= 600));
        ach.add(new Achievement("多设备玩家", "使用过 3 款以上耳机", devices.size() >= 3));
        ach.add(new Achievement("长时专注", "活跃天数达到 60 天", days.size() >= 60));

        String sDay = rows.isEmpty() ? dayFmt.format(new Date()) : dayFmt.format(new Date(rows.get(0).startMs));
        String eDay = rows.isEmpty() ? sDay : dayFmt.format(new Date(endRef));
        return new Report(sourceLabel, isSample, sDay, eDay, Math.round(totalMin * 60.0),
                days.size(), rows.size(), avgDb, Math.round(peak * 10.0) / 10.0, highPct, whoPct,
                run, bestStreak, (int) Math.round(weekM), (int) Math.round(monthM), (int) Math.round(yearM),
                persona, devList, trend14, hours, ach, rows);
    }
}
