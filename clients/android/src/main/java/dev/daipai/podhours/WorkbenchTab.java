package dev.daipai.podhours;

import android.content.Context;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.util.Locale;

/**
 * 原生「工作台」标签页：文件导入（ZIP/XML/JSON/CSV）、180 天示例报告、
 * 实时本机耳机佩戴记录、Android Health Connect 健康摘要与多厂商导出指南。
 */
final class WorkbenchTab {
    interface Host {
        void pickHealthFile();
        void loadSampleReport();
        void importLocalRecordedSessions();
        void openReportTab();
        void togglePlaybackMeter();
        void clearPlaybackMeter();
        void readHealthConnect();
        void openVendorHealthApp();
    }

    private static final String[][] VENDOR_GUIDES = {
            { "Apple 健康", "1. 打开 iPhone「健康」点右上角头像\n2. 轻点「导出所有健康数据」生成 export.zip\n3. 传到本机后点击上方「选择健康文件」直接流式解析" },
            { "华为 / 鸿蒙", "1. 打开「华为运动健康」→ 我的 → 隐私管理 → 导出健康数据\n2. 将导出的 JSON / ZIP 保存到手机本地\n3. 也可直接开启下方「本机佩戴记录」持续追踪耳机" },
            { "三星健康", "1. 打开「Samsung Health」→ 设置 → 下载个人数据\n2. 导出包内含双表头 CSV，直接选择导入即可自动识别" },
            { "小米 / Zepp", "1. 在小米运动健康 / Zepp 官网申请隐私数据导出\n2. 导入 ZIP / JSON / CSV，或使用本机实时佩戴计时" },
            { "OPPO / vivo / 荣耀", "1. 在欢太健康 / vivo 健康 / 荣耀运动健康导出个人数据\n2. 开启下方「本机佩戴记录」与 Android Health Connect 获取完整指标" },
    };

    private final Context ctx;
    private final NativeTheme theme;
    private final Host host;
    private TextView reportBannerText;
    private View reportBannerCard;
    private TextView meterInfo;
    private Button meterToggleBtn;
    private Button meterImportBtn;
    private TextView healthSummaryTv;
    private int selectedVendor;

    WorkbenchTab(Context ctx, NativeTheme theme, Host host) {
        this.ctx = ctx;
        this.theme = theme;
        this.host = host;
    }

    View build(ListeningModels.Report currentReport, PlaybackMeter.Status meterStatus, HealthConnectBridge.Summary health) {
        ScrollView scroll = new ScrollView(ctx);
        LinearLayout root = new LinearLayout(ctx);
        root.setOrientation(LinearLayout.VERTICAL);
        int pad = NativeUi.dp(ctx, 16);
        root.setPadding(pad, NativeUi.dp(ctx, 12), pad, NativeUi.dp(ctx, 28));

        // 1. Hero 介绍卡
        LinearLayout hero = NativeUi.card(ctx, theme);
        TextView title = NativeUi.heading(ctx, theme, "耳机聆听报告", 24);
        title.setTextColor(theme.accent);
        hero.addView(title);
        TextView sub = NativeUi.muted(ctx, theme, "纯原生离线解析 Apple 健康、华为、三星、小米等多厂商导出记录，统计聆听时长、常用耳机与安全声级。", 13);
        sub.setPadding(0, NativeUi.dp(ctx, 6), 0, NativeUi.dp(ctx, 8));
        hero.addView(sub);
        TextView privacy = NativeUi.muted(ctx, theme, "🔒 原始健康文件仅在本机解析，绝不上传服务器", 12);
        privacy.setTextColor(theme.accent);
        hero.addView(privacy);
        root.addView(hero);

        // 2. 已有报告快捷卡片
        LinearLayout banner = NativeUi.card(ctx, theme);
        reportBannerCard = banner;
        banner.addView(NativeUi.heading(ctx, theme, "当前已加载报告", 15));
        reportBannerText = NativeUi.muted(ctx, theme, "", 13);
        reportBannerText.setPadding(0, NativeUi.dp(ctx, 4), 0, NativeUi.dp(ctx, 10));
        banner.addView(reportBannerText);
        banner.addView(NativeUi.pillButton(ctx, theme, "查看完整报告", true, host::openReportTab));
        root.addView(banner);
        bindReport(currentReport);

        // 3. 文件导入与示例报告卡片
        LinearLayout imp = NativeUi.card(ctx, theme);
        imp.addView(NativeUi.heading(ctx, theme, "导入健康记录", 16));
        TextView impSub = NativeUi.muted(ctx, theme, "原生流式解析 ZIP / XML / JSON / CSV，大体积 export.zip 也不卡顿。", 13);
        impSub.setPadding(0, NativeUi.dp(ctx, 4), 0, NativeUi.dp(ctx, 12));
        imp.addView(impSub);
        Button pickBtn = NativeUi.pillButton(ctx, theme, "选择健康文件（ZIP / XML / JSON / CSV）", true, host::pickHealthFile);
        LinearLayout.LayoutParams bLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        bLp.bottomMargin = NativeUi.dp(ctx, 10);
        pickBtn.setLayoutParams(bLp);
        imp.addView(pickBtn);
        imp.addView(NativeUi.pillButton(ctx, theme, "没有健康包？加载 180 天示例报告", false, host::loadSampleReport));
        root.addView(imp);

        // 4. 本机实时耳机佩戴计时卡
        LinearLayout meterCard = NativeUi.card(ctx, theme);
        meterCard.addView(NativeUi.heading(ctx, theme, "Android 本机耳机佩戴记录", 16));
        meterInfo = NativeUi.muted(ctx, theme, "", 13);
        meterInfo.setPadding(0, NativeUi.dp(ctx, 4), 0, NativeUi.dp(ctx, 12));
        meterCard.addView(meterInfo);
        LinearLayout mRow = new LinearLayout(ctx);
        mRow.setOrientation(LinearLayout.HORIZONTAL);
        meterToggleBtn = NativeUi.pillButton(ctx, theme, "开始记录", true, host::togglePlaybackMeter);
        meterImportBtn = NativeUi.pillButton(ctx, theme, "导入本机记录", false, host::importLocalRecordedSessions);
        LinearLayout.LayoutParams half1 = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        LinearLayout.LayoutParams half2 = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        half2.leftMargin = NativeUi.dp(ctx, 8);
        meterToggleBtn.setLayoutParams(half1);
        meterImportBtn.setLayoutParams(half2);
        mRow.addView(meterToggleBtn);
        mRow.addView(meterImportBtn);
        meterCard.addView(mRow);
        Button clearMeter = NativeUi.pillButton(ctx, theme, "清空已保存的本机片段", false, host::clearPlaybackMeter);
        LinearLayout.LayoutParams cLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        cLp.topMargin = NativeUi.dp(ctx, 8);
        clearMeter.setLayoutParams(cLp);
        meterCard.addView(clearMeter);
        root.addView(meterCard);
        bindMeter(meterStatus);

        // 5. Android Health Connect 与厂商健康直通卡
        LinearLayout hcCard = NativeUi.card(ctx, theme);
        hcCard.addView(NativeUi.heading(ctx, theme, "系统健康与厂商 App 联动", 16));
        healthSummaryTv = NativeUi.muted(ctx, theme, health != null ? health.displayLine() : "", 13);
        healthSummaryTv.setPadding(0, NativeUi.dp(ctx, 4), 0, NativeUi.dp(ctx, 12));
        hcCard.addView(healthSummaryTv);
        LinearLayout hRow = new LinearLayout(ctx);
        hRow.setOrientation(LinearLayout.HORIZONTAL);
        Button readHc = NativeUi.pillButton(ctx, theme, "读取 Health Connect", false, host::readHealthConnect);
        String vendorBtnLabel = (health != null && !health.vendorName.isEmpty())
                ? "打开" + health.vendorName : "打开厂商健康 App";
        Button openVendor = NativeUi.pillButton(ctx, theme, vendorBtnLabel, false, host::openVendorHealthApp);
        LinearLayout.LayoutParams hcLp1 = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        LinearLayout.LayoutParams hcLp2 = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        hcLp2.leftMargin = NativeUi.dp(ctx, 8);
        readHc.setLayoutParams(hcLp1);
        openVendor.setLayoutParams(hcLp2);
        hRow.addView(readHc);
        hRow.addView(openVendor);
        hcCard.addView(hRow);
        root.addView(hcCard);

        // 6. 多厂商导出指南
        LinearLayout guideCard = NativeUi.card(ctx, theme);
        guideCard.addView(NativeUi.heading(ctx, theme, "各品牌健康数据导出指南", 16));
        HorizontalScrollView hsv = new HorizontalScrollView(ctx);
        hsv.setHorizontalScrollBarEnabled(false);
        LinearLayout chips = new LinearLayout(ctx);
        chips.setOrientation(LinearLayout.HORIZONTAL);
        chips.setPadding(0, NativeUi.dp(ctx, 10), 0, NativeUi.dp(ctx, 10));
        TextView guideBody = NativeUi.muted(ctx, theme, VENDOR_GUIDES[selectedVendor][1], 13);
        for (int i = 0; i < VENDOR_GUIDES.length; i++) {
            int idx = i;
            Button chip = NativeUi.pillButton(ctx, theme, VENDOR_GUIDES[i][0], i == selectedVendor, () -> {
                selectedVendor = idx;
                guideBody.setText(VENDOR_GUIDES[idx][1]);
                for (int k = 0; k < chips.getChildCount(); k++) {
                    Button b = (Button) chips.getChildAt(k);
                    boolean active = k == idx;
                    b.setTextColor(active ? theme.accentInk : theme.text);
                    b.setBackground(NativeTheme.pillDrawable(ctx, active ? theme.accent : theme.surfaceStrong,
                            active ? android.graphics.Color.TRANSPARENT : theme.stroke));
                }
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(ctx, 36));
            lp.rightMargin = NativeUi.dp(ctx, 8);
            chip.setLayoutParams(lp);
            chips.addView(chip);
        }
        hsv.addView(chips);
        guideCard.addView(hsv);
        guideCard.addView(guideBody);
        root.addView(guideCard);

        scroll.addView(root);
        return scroll;
    }

    void bindReport(ListeningModels.Report report) {
        if (reportBannerCard == null) return;
        if (report == null) {
            reportBannerCard.setVisibility(View.GONE);
        } else {
            reportBannerCard.setVisibility(View.VISIBLE);
            reportBannerText.setText(String.format(Locale.CHINA,
                    "%s · 累计 %s · %s · 活跃 %d 天",
                    report.sourceLabel, ListeningModels.formatMinutes(report.totalSeconds / 60.0),
                    report.avgDb > 0.0 ? String.format(Locale.US, "平均 %.1f dB", report.avgDb) : "无实测分贝",
                    report.activeDays));
        }
    }

    void bindMeter(PlaybackMeter.Status s) {
        if (meterInfo == null || s == null) return;
        String dev = s.activeDevice.isEmpty() ? "未检测到外接耳机" : s.activeDevice;
        meterInfo.setText(String.format(Locale.CHINA,
                "当前输出：%s（估算 %.1f dB）\n本次计时：%d 秒（%s） · 本机累计保存：%d 段 / %s",
                dev, s.estimatedDb, s.activeSeconds, s.playing ? "正在播放" : (s.running ? "待机监听" : "未开启"),
                s.savedCount, ListeningModels.formatMinutes(s.savedSeconds / 60.0)));
        meterToggleBtn.setText(s.running ? "停止记录" : "开始本机记录");
        meterImportBtn.setEnabled(s.savedCount > 0);
    }

    void bindHealth(HealthConnectBridge.Summary summary) {
        if (healthSummaryTv != null && summary != null) {
            healthSummaryTv.setText(summary.displayLine());
        }
    }
}
