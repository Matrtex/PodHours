package dev.daipai.podhours;

import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;
import java.util.Locale;

/**
 * 纯原生 Android 端侧 AI 硬件算力探测与本地护耳解读引擎（零 WebView、零数据上传）：
 * 自动识别 Hexagon / Dimensity APU / Tensor TPU / Exynos / Kirin NPU 与 Google AICore，
 * 并基于聆听报告生成护耳健康指数、节律稳定度、沉浸度与可操作建议。
 */
final class LocalAiBridge {
    static final class Insight {
        final String accelerator;
        final int healthScore;
        final int rhythmScore;
        final int focusScore;
        final String summary;

        Insight(String accelerator, int healthScore, int rhythmScore, int focusScore, String summary) {
            this.accelerator = accelerator;
            this.healthScore = healthScore;
            this.rhythmScore = rhythmScore;
            this.focusScore = focusScore;
            this.summary = summary;
        }
    }

    private final Context context;

    LocalAiBridge(Context context) {
        this.context = context.getApplicationContext();
    }

    String hardwareBadge() {
        String npu = detectNpuName();
        boolean aiCore = isAiCoreInstalled();
        int cores = Math.max(1, Runtime.getRuntime().availableProcessors());
        String hw = npu.isEmpty()
                ? (cores + " 核 CPU")
                : (npu + (aiCore ? " + AICore" : "") + " / " + cores + " 核");
        return "本机离线规则分析引擎 · " + hw;
    }

    Insight analyze(ListeningModels.Report report) {
        boolean hasDb = report.avgDb > 0.0;
        int health = hasDb
                ? Math.max(35, Math.min(100, (int) Math.round(100 - Math.max(0, report.avgDb - 65) * 1.9 - report.highDbPct * 0.45)))
                : 80;
        int rhythm = Math.max(40, Math.min(100, 58 + Math.min(35, report.bestStreak * 2)));
        double dailyMin = report.activeDays > 0 ? (report.totalSeconds / 60.0) / report.activeDays : 0;
        int focus = Math.max(45, Math.min(100, (int) Math.round(52 + Math.min(48, dailyMin * 0.35))));

        String topDev = report.devices.isEmpty() ? "常用耳机" : report.devices.get(0).name;
        StringBuilder sb = new StringBuilder();
        sb.append("• 佩戴画像：属于「").append(report.personaTitle).append("」，主力设备为 ").append(topDev).append("。\n");
        if (!hasDb) {
            sb.append("• 声级提示：当前记录未包含实测分贝值（如本机音量估算或无声级导出），声级与 WHO 负荷仅供参考。\n");
        } else if (report.whoPct >= 100) {
            sb.append("• 听力预警：近 7 天 WHO 声级负荷已达 ").append(report.whoPct)
                    .append("%，建议把音量下调 3~5 dB 并优先开启主动降噪替代拉高音量。\n");
        } else if (report.avgDb > 75) {
            sb.append("• 声级提醒：平均音量 ").append(report.avgDb)
                    .append(" dB 略偏高，建议每连续佩戴 60 分钟摘下耳机休息 5 分钟。\n");
        } else {
            sb.append("• 护耳表现优秀：平均声级 ").append(report.avgDb)
                    .append(" dB、近 7 天 WHO 负荷 ").append(report.whoPct).append("%，处于舒适安全区间。\n");
        }
        sb.append("• 习惯节律：活跃 ").append(report.activeDays).append(" 天，最长连续 ")
                .append(report.bestStreak).append(" 天，活跃日均 ")
                .append(ListeningModels.formatMinutes(dailyMin)).append("。");
        return new Insight(hardwareBadge(), health, rhythm, focus, sb.toString());
    }

    /** 离线问答引擎：根据用户问题意图结合报告实测指标给出针对性解答，避免不同问题返回千篇一律的摘要。 */
    String answerQuestion(ListeningModels.Report report, String question) {
        String q = question == null ? "" : question.trim().toLowerCase(Locale.ROOT);
        double totalMin = report.totalSeconds / 60.0;
        double dailyMin = report.activeDays > 0 ? totalMin / report.activeDays : 0.0;
        boolean hasDb = report.avgDb > 0.0;

        float nightMin = 0f;
        int peakHour = 0;
        float peakHourMin = -1f;
        for (int h = 0; h < report.hourMinutes.length && h < 24; h++) {
            float m = report.hourMinutes[h];
            if (h >= 23 || h < 5) nightMin += m;
            if (m > peakHourMin) {
                peakHourMin = m;
                peakHour = h;
            }
        }
        int nightPct = totalMin > 0 ? (int) Math.round((nightMin / totalMin) * 100.0) : 0;

        if (containsAny(q, "安全", "听力", "分贝", "音量", "负荷", "who", "伤害", "db", "loud", "safe")) {
            if (!hasDb) {
                return "当前导入数据缺少实测声级分贝值（仅记录了佩戴时长 "
                        + ListeningModels.formatMinutes(totalMin)
                        + "），暂时无法计算精确的 WHO 听力负荷。建议导入含分贝字段的健康记录，日常将手机媒体音量控制在 60% 以下。";
            }
            String level = report.whoPct >= 100 ? "偏高（已超出本周安全预算）"
                    : (report.whoPct >= 70 ? "中等偏紧，建议适当收紧音量" : "安全舒适区间");
            return String.format(Locale.CHINA,
                    "听力安全评估：%s。\n• 实测平均声级 %.1f dB，峰值 %.1f dB，高音量（≥80 dB）占比 %d%%。\n• 近 7 天 WHO 声级负荷为 %d%%（80 dB 标准每周上限 40 小时）。\n• 建议：%s",
                    level, report.avgDb, report.peakDb, report.highDbPct, report.whoPct,
                    report.whoPct >= 100 || report.avgDb > 75
                            ? "将常用音量调低 3–5 dB，通勤嘈杂环境优先开启主动降噪而非拉高音量。"
                            : "继续保持当前温和音量习惯，单次连续佩戴超过 60 分钟时短暂摘机放松。");
        }

        if (containsAny(q, "夜", "熬夜", "睡", "晚", "作息", "时段", "几点", "night", "sleep")) {
            return String.format(Locale.CHINA,
                    "夜间与时段节律分析：\n• 深夜时段（23:00–05:00）累计聆听 %s，占总时长 %d%%；全天最活跃高峰出现在 %02d:00 左右。\n• 改善建议：%s",
                    ListeningModels.formatMinutes(nightMin), nightPct, peakHour,
                    nightPct >= 20
                            ? "深夜佩戴偏多，建议在睡前开启 15–30 分钟定时关闭，并将音量降至 60 dB 以下，避免整夜压迫耳道。"
                            : "夜间佩戴占比控制良好，睡前如听助眠音景可搭配定时淡出功能，减少持续刺激。");
        }

        if (containsAny(q, "计划", "建议", "护耳", "怎么", "改善", "习惯", "plan", "advice")) {
            double targetDaily = Math.max(30.0, Math.min(180.0, dailyMin > 150 ? dailyMin * 0.8 : dailyMin));
            return String.format(Locale.CHINA,
                    "为你定制的 3 步护耳计划：\n1. 音量上限：%s。\n2. 佩戴节奏：当前活跃日均 %s，建议控制在 %s 内，遵循 60/60 原则（单次不超过 60 分钟、音量不超过 60%%）。\n3. 休息与晚间：高峰在 %02d:00，连续使用后安排 5 分钟护耳小憩，23:00 后减少入耳式紧闭佩戴。",
                    hasDb && report.avgDb > 75 ? "从当前 " + report.avgDb + " dB 下调 4 dB 至约 " + Math.round(report.avgDb - 4) + " dB" : "保持在 70 dB 以内",
                    ListeningModels.formatMinutes(dailyMin),
                    ListeningModels.formatMinutes(targetDaily),
                    peakHour);
        }

        if (containsAny(q, "耳机", "设备", "主力", "哪副", "对比", "device", "headphone")) {
            if (report.devices.isEmpty()) return "当前报告暂未统计到具体耳机设备分布。";
            StringBuilder sb = new StringBuilder("你的耳机使用分布（共 " + report.devices.size() + " 款）：\n");
            for (int i = 0; i < Math.min(3, report.devices.size()); i++) {
                ListeningModels.DeviceStat d = report.devices.get(i);
                sb.append(i + 1).append(". ").append(d.name).append("：")
                        .append(ListeningModels.formatMinutes(d.minutes)).append("（").append(d.percent).append("%）\n");
            }
            sb.append("• 建议：长时间办公可与头戴式或半入耳设备轮换佩戴，减轻单一耳道压迫。");
            return sb.toString();
        }

        if (containsAny(q, "多久", "时长", "趋势", "连续", "打卡", "总结", "概览", "time", "streak")) {
            return String.format(Locale.CHINA,
                    "聆听时长与连续记录总结：\n• 统计周期 %s ~ %s，累计聆听 %s（共 %d 次佩戴会话）。\n• 活跃 %d 天，活跃日均 %s，当前连续 %d 天，历史最长连续 %d 天。",
                    report.startDay, report.endDay, ListeningModels.formatMinutes(totalMin),
                    report.sessionCount, report.activeDays, ListeningModels.formatMinutes(dailyMin),
                    report.currentStreak, report.bestStreak);
        }

        return analyze(report).summary
                + "\n\n你可以继续问我：听力安全与 WHO 负荷、夜间佩戴习惯、主力耳机分布、时长趋势或专属护耳计划。";
    }

    private static boolean containsAny(String text, String... keywords) {
        for (String kw : keywords) {
            if (text.contains(kw)) return true;
        }
        return false;
    }

    private boolean isAiCoreInstalled() {
        try {
            context.getPackageManager().getPackageInfo("com.google.android.aicore", 0);
            return true;
        } catch (PackageManager.NameNotFoundException ignored) {
            return false;
        }
    }

    private String detectNpuName() {
        String soc = Build.VERSION.SDK_INT >= 31 ? (Build.SOC_MANUFACTURER + " " + Build.SOC_MODEL).trim() : "";
        String probe = (soc + " " + Build.HARDWARE + " " + Build.BOARD).toLowerCase(Locale.ROOT);
        if (probe.contains("qualcomm") || probe.contains("qcom") || probe.contains("sm8") || probe.contains("sm7")) {
            return (soc.isEmpty() ? "Snapdragon" : soc) + " Hexagon NPU";
        }
        if (probe.contains("mediatek") || probe.contains("mt6") || probe.contains("dimensity")) {
            return (soc.isEmpty() ? "MediaTek" : soc) + " Dimensity APU";
        }
        if (probe.contains("google") || probe.contains("tensor") || probe.contains("gs")) {
            return (soc.isEmpty() ? "Google Tensor" : soc) + " Edge TPU";
        }
        if (probe.contains("samsung") || probe.contains("exynos") || probe.contains("s5e")) {
            return (soc.isEmpty() ? "Exynos" : soc) + " NPU";
        }
        if (probe.contains("kirin") || probe.contains("hisilicon")) {
            return (soc.isEmpty() ? "Kirin" : soc) + " Da Vinci NPU";
        }
        return Build.VERSION.SDK_INT >= 29 ? "Android NNAPI NPU" : "";
    }
}
