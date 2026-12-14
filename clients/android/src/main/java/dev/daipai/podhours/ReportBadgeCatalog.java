package dev.daipai.podhours;

import android.content.Context;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.TimeZone;

/** 24 枚 Apple Watch 精工风格聆听成就勋章评估目录（与 Web 与 Apple 端 1:1 严格对齐）。 */
final class ReportBadgeCatalog {
    static final String[][] CATEGORIES = {
            { "all", "全部" },
            { "milestone", "里程碑" },
            { "streak", "全勤" },
            { "hearing", "护耳" },
            { "rhythm", "节律" },
            { "gear", "装备" },
            { "explore", "探索" },
    };

    static final class Badge {
        final String id, category, palette, glyph, stamp, name, desc, detail;
        final int shapeKind;
        final float progress;
        final boolean unlocked;

        Badge(String id, String category, int shapeKind, String palette, String glyph, String stamp,
              String name, String desc, float progress, String detail, boolean unlocked) {
            this.id = id;
            this.category = category;
            this.shapeKind = shapeKind;
            this.palette = palette;
            this.glyph = glyph;
            this.stamp = stamp;
            this.name = name;
            this.desc = desc;
            this.progress = Math.max(0f, Math.min(1f, progress));
            this.detail = detail;
            this.unlocked = unlocked;
        }
    }

    private ReportBadgeCatalog() {}

    static List<Badge> compute(Context ctx, ListeningModels.Report report) {
        double totalHours = report.totalSeconds / 3600.0;
        double nightHours = (report.hourMinutes[22] + report.hourMinutes[23] + report.hourMinutes[0]
                + report.hourMinutes[1] + report.hourMinutes[2] + report.hourMinutes[3]
                + report.hourMinutes[4] + report.hourMinutes[5]) / 60.0;
        double morningHours = (report.hourMinutes[6] + report.hourMinutes[7]
                + report.hourMinutes[8] + report.hourMinutes[9]) / 60.0;
        double commuteHours = (report.hourMinutes[7] + report.hourMinutes[8] + report.hourMinutes[9]
                + report.hourMinutes[17] + report.hourMinutes[18] + report.hourMinutes[19]) / 60.0;

        double longestMin = 0, weekendMin = 0, totalMin = 0, loudMin = 0;
        double longestDayHours = 0, curDayMin = 0;
        long curDay = Long.MIN_VALUE;
        TimeZone tz = TimeZone.getDefault();
        boolean hasDst = tz.useDaylightTime();
        int rawOff = tz.getRawOffset();
        // rawSessions 已按 startMs 升序：单遍 O(n) 零 Calendar/HashMap 分配完成周末与单日峰值统计
        for (int i = 0; i < report.rawSessions.size(); i++) {
            ListeningModels.Session s = report.rawSessions.get(i);
            double min = Math.max(0.0, (s.endMs - s.startMs) / 60000.0);
            totalMin += min;
            if (min > longestMin) longestMin = min;
            if (s.db >= 80.0) loudMin += min;
            long localMs = FastDateMath.toLocalMillis(s.startMs, tz, hasDst, rawOff);
            long day = FastDateMath.floorDiv(localMs, FastDateMath.DAY_MS);
            int dow = FastDateMath.dayOfWeek(day);
            if (dow == 0 || dow == 6) weekendMin += min;
            if (day == curDay) {
                curDayMin += min;
            } else {
                if (curDayMin / 60.0 > longestDayHours) longestDayHours = curDayMin / 60.0;
                curDay = day;
                curDayMin = min;
            }
        }
        if (curDayMin / 60.0 > longestDayHours) longestDayHours = curDayMin / 60.0;
        double weekdayMin = Math.max(1.0, totalMin - weekendMin);
        boolean weekendBoost = (weekendMin / 2.0) > (weekdayMin / 5.0) * 1.15 && report.activeDays >= 7;
        double longestHours = longestMin / 60.0;
        double loudHours = loudMin / 60.0;
        int devCount = report.devices.size();
        int sessions = report.rawSessions.size();
        double topShare = (devCount > 0 && report.totalSeconds > 0)
                ? (report.devices.get(0).minutes * 60.0 / report.totalSeconds) : 0.0;
        boolean hasDb = report.avgDb > 0;
        boolean quietGuard = hasDb && report.avgDb < 72.0 && report.highDbPct < 5 && totalHours >= 5.0;
        boolean whisperZen = hasDb && report.avgDb < 65.0 && totalHours >= 5.0;
        double weeklyBudget = hasDb ? 40.0 * Math.pow(2.0, (80.0 - report.avgDb) / 3.0) : 40.0;
        double weeklyActual = report.activeDays > 0 ? (totalHours / Math.max(1.0, report.activeDays / 7.0)) : 0.0;
        int whoLoadPct = hasDb ? (int) Math.min(200L, Math.round(weeklyActual / Math.max(0.5, weeklyBudget) * 100.0)) : 100;
        boolean whoSafe = hasDb && totalHours >= 5.0 && whoLoadPct < 50;
        boolean loyalReady = topShare >= 0.75 && totalHours >= 10.0;
        boolean ultraReady = longestHours >= 5.0 || longestDayHours >= 8.0;
        boolean hasLab = ReportFunSection.isLabUsed(ctx);
        boolean hasWinter = NativeTheme.autoHolidayEnabled(ctx) || "christmas".equals(NativeTheme.savedTheme(ctx));

        int hex = BadgeMedalView.SHAPE_HEXAGON;
        int ring = BadgeMedalView.SHAPE_RING;
        int shield = BadgeMedalView.SHAPE_SHIELD;
        int oct = BadgeMedalView.SHAPE_OCTAGON;
        int crest = BadgeMedalView.SHAPE_CREST;

        List<Badge> out = new ArrayList<>(24);
        // 里程碑殿堂
        out.add(new Badge("first-spark", "milestone", hex, "mint", "✦", "10H", "初声启程",
                "累计有效聆听时长突破 10 小时，开启你的声音档案",
                (float) (totalHours / 10.0), String.format(Locale.US, "%.1f / 10 h", totalHours), totalHours >= 10));
        out.add(new Badge("club-100", "milestone", hex, "glacier", "▲", "100H", "百小时俱乐部",
                "累计有效聆听时长突破 100 小时",
                (float) (totalHours / 100.0), Math.round(totalHours) + " / 100 h", totalHours >= 100));
        out.add(new Badge("master-500", "milestone", hex, "rose", "◎", "500H", "五百小时大师",
                "累计有效聆听时长突破 500 小时",
                (float) (totalHours / 500.0), Math.round(totalHours) + " / 500 h", totalHours >= 500));
        out.add(new Badge("hall-1000", "milestone", hex, "gold", "♛", "1000H", "千小时殿堂",
                "累计有效聆听时长突破 1,000 小时",
                (float) (totalHours / 1000.0), Math.round(totalHours) + " / 1,000 h", totalHours >= 1000));
        // 全勤与坚持
        out.add(new Badge("streak-7", "streak", ring, "emerald", "〰", "7D", "七日律动",
                "最长连续打卡聆听达到 7 天及以上",
                report.bestStreak / 7f, report.bestStreak + " / 7", report.bestStreak >= 7));
        out.add(new Badge("streak-14", "streak", ring, "cobalt", "✓", "14D", "全勤听友",
                "最长连续打卡聆听达到 14 天及以上",
                report.bestStreak / 14f, report.bestStreak + " / 14", report.bestStreak >= 14));
        out.add(new Badge("streak-30", "streak", ring, "amethyst", "☾", "30D", "满月长情",
                "最长连续打卡聆听达到 30 天及以上",
                report.bestStreak / 30f, report.bestStreak + " / 30", report.bestStreak >= 30));
        out.add(new Badge("active-100", "streak", ring, "gold", "☀", "100D", "百日相伴",
                "报告中累计活跃聆听天数达到 100 天",
                report.activeDays / 100f, report.activeDays + " / 100", report.activeDays >= 100));
        // 护耳与声压
        out.add(new Badge("ear-guardian", "hearing", shield, "emerald", "✓", "SAFE", "护耳卫士",
                "平均音量低于 72 dB 且 ≥80 dB 高音量占比不到 5%",
                quietGuard ? 1f : (float) Math.min(0.92, totalHours / 5.0 * 0.5 + (report.avgDb < 75 ? 0.42 : 0.1)),
                hasDb ? String.format(Locale.US, "%.1f dB", report.avgDb) : "—", quietGuard));
        out.add(new Badge("whisper-zen", "hearing", shield, "mint", "❦", "ZEN", "轻声禅意",
                "平均音量保持在 65 dB 以下且实测累计超过 5 小时",
                whisperZen ? 1f : (hasDb ? (float) Math.min(0.9, Math.max(0.1, (75 - report.avgDb) / 10.0)) : 0f),
                hasDb ? String.format(Locale.US, "%.1f dB", report.avgDb) : "—", whisperZen));
        out.add(new Badge("who-safe", "hearing", shield, "glacier", "⊕", "WHO", "WHO 安全模范",
                "基于 WHO 80 dB / 40h 模型的平均周暴露负荷低于 50%",
                whoSafe ? 1f : (hasDb ? (float) Math.max(0.15, Math.min(0.92, (100 - whoLoadPct) / 60.0)) : 0f),
                hasDb ? whoLoadPct + "%" : "—", whoSafe));
        out.add(new Badge("bass-thunder", "hearing", shield, "crimson", "▲", "80+dB", "澎湃声浪",
                "累计 ≥80 dB 高音量播放达到 5 小时（记得适时降音量哦）",
                (float) (loudHours / 5.0), String.format(Locale.US, "%.1f / 5 h", loudHours), loudHours >= 5));
        // 昼夜与节律
        out.add(new Badge("early-bird", "rhythm", ring, "amber", "☼", "AM", "清晨醒耳派",
                "在早间 06:00 至 09:00 累计聆听达到 5 小时",
                (float) (morningHours / 5.0), String.format(Locale.US, "%.1f / 5 h", morningHours), morningHours >= 5));
        out.add(new Badge("commute-pro", "rhythm", ring, "cobalt", "⇄", "RUSH", "通勤节奏师",
                "早晚通勤时段（07:00–09:00 与 17:00–19:00）累计达到 15 小时",
                (float) (commuteHours / 15.0), String.format(Locale.US, "%.1f / 15 h", commuteHours), commuteHours >= 15));
        out.add(new Badge("night-owl", "rhythm", ring, "amethyst", "☾", "LATE", "深夜电台主",
                "在 22:00 至凌晨 05:00 累计聆听达到 10 小时",
                (float) (nightHours / 10.0), String.format(Locale.US, "%.1f / 10 h", nightHours), nightHours >= 10));
        out.add(new Badge("weekend-hifi", "rhythm", ring, "rose", "♫", "WKND", "周末发烧友",
                "周末日均聆听时长比工作日高出 15% 以上",
                weekendBoost ? 1f : 0.45f, weekendBoost ? "已达成" : "差一点", weekendBoost));
        // 装备与发烧
        out.add(new Badge("loyal-pair", "gear", oct, "obsidian", "★", "MAIN", "本命主力机",
                "单一主力耳机占总聆听时长 75% 以上且累计超过 10 小时",
                loyalReady ? 1f : (float) Math.min(0.92, (topShare / 0.75) * Math.min(1.0, totalHours / 10.0)),
                Math.round(topShare * 100) + "%", loyalReady));
        out.add(new Badge("multi-rig", "gear", oct, "glacier", "♫", "3 RIG", "多修玩家",
                "报告中至少累计使用 3 款不同的耳机或音频设备",
                devCount / 3f, devCount + " / 3", devCount >= 3));
        out.add(new Badge("gear-collector", "gear", oct, "gold", "◆", "5 RIG", "耳机收藏家",
                "报告中累计体验 5 款及以上不同的音频设备",
                devCount / 5f, devCount + " / 5", devCount >= 5));
        out.add(new Badge("session-100", "gear", oct, "emerald", "⚡", "100×", "百次佩戴",
                "累计有效佩戴次数达到 100 次及以上",
                sessions / 100f, sessions + " / 100", sessions >= 100));
        // 极限与探索
        out.add(new Badge("marathon", "explore", crest, "amber", "⚡", "3H+", "马拉松听众",
                "单次连续佩戴聆听最长达到 3 小时",
                (float) (longestHours / 3.0), String.format(Locale.US, "%.1f / 3 h", longestHours), longestHours >= 3));
        out.add(new Badge("ultra-marathon", "explore", crest, "obsidian", "◎", "ULTRA", "深潜沉浸者",
                "单次连续佩戴突破 5 小时，或单日累计聆听突破 8 小时",
                (float) Math.max(longestHours / 5.0, longestDayHours / 8.0),
                String.format(Locale.US, "%.1f h", Math.max(longestHours, longestDayHours)), ultraReady));
        out.add(new Badge("care-master", "explore", crest, "mint", "✦", "LAB", "设备管家",
                "在耳机工具体验一次听音实验或除尘扫频",
                hasLab ? 1f : 0f, hasLab ? "已完成" : "待体验", hasLab));
        out.add(new Badge("winter-warm", "explore", crest, "glacier", "❄", "SNOW", "冬夜暖耳",
                "开启节日或冬日氛围主题细读聆听报告",
                hasWinter ? 1f : 0f, hasWinter ? "氛围满格" : "去外观开启", hasWinter));
        return out;
    }
}
