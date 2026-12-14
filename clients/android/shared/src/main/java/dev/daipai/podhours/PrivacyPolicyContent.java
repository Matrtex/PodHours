package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import java.util.Locale;

/** 全 Android 端（主应用 / Lite / Wear OS）共享原生隐私声明内容与对话框。 */
public final class PrivacyPolicyContent {
    public static final String PRIVACY_URL = "https://github.com/Matrtex/PodHours/blob/main/PRIVACY.md";
    public static final String PRIVACY_URL_EN = "https://github.com/Matrtex/PodHours/blob/main/docs/PRIVACY.en.md";

    private PrivacyPolicyContent() { }

    public static String title(boolean prefersZh) {
        return prefersZh ? "隐私声明" : "Privacy Policy";
    }

    public static String body(boolean prefersZh) {
        if (!prefersZh) {
            return "1. Local-First Processing\n"
                    + "All health exports (ZIP/XML/JSON/CSV), local headphone playback records, and Health Connect summaries are parsed strictly on your device and never uploaded.\n\n"
                    + "2. No Accounts, No Trackers, Local AI\n"
                    + "No login, no third-party analytics or ad SDKs, and no tracking cookies. On-device AI insights run locally via device NPU/GPU/CPU without calling external cloud LLMs.\n\n"
                    + "3. Optional Networking Only\n"
                    + "• Public Leaderboard: opt-in only; sends nickname, local token, and aggregated UTC minutes (no headphone names or raw logs). Leave anytime to delete.\n"
                    + "• Updates & Changelog: read-only GET to public Releases API (auto-check can be disabled).\n"
                    + "• GitHub Feedback: strictly user-initiated.\n\n"
                    + "4. Permissions & Control\n"
                    + "Health Connect is read-only; biometric & PIN hashes stay in local private storage. Clear records or uninstall anytime to wipe all local data. Audio checks and WHO budgets are for reference only and not medical advice.";
        }
        return "1. 核心承诺：原始健康数据绝不离开本机\n"
                + "无论导入 Apple、华为/鸿蒙、三星、小米、OPPO、vivo、荣耀或 Google 健康导出文件（ZIP/XML/JSON/CSV），还是本机耳机记录与 Android Health Connect 摘要，均仅在当前设备沙箱内解析计算，绝不上传服务器。\n\n"
                + "2. 零账号、零广告、零追踪与端侧 AI\n"
                + "无需注册登录，未接入任何第三方统计或广告 SDK。本机 AI 聆听解读仅在当前设备（NPU / GPU / CPU）本地运行，绝不向外部云端发送统计明细。\n\n"
                + "3. 仅在主动触发时发生的可选联网\n"
                + "• 公开排行榜：仅主动加入时上传自定义昵称、本地随机凭据与 UTC 周/月/年汇总分钟数（不含耳机型号与明细），可随时一键退出删除；\n"
                + "• 更新日志与检查更新：仅只读拉取公开版本信息，可在设置中关闭启动自动检查；\n"
                + "• GitHub 意见反馈：仅由您主动确认提交。\n\n"
                + "4. 系统权限与数据控制权\n"
                + "Health Connect 仅申请只读权限；指纹与 PIN 哈希仅存于本机私有存储；可随时一键清除本地记录或卸载应用彻底删除数据。听力测验与 WHO 参考仅供护耳提醒，不构成医疗诊断。";
    }

    public static AlertDialog showDialog(Activity activity, boolean isWatch) {
        boolean prefersZh = Locale.getDefault().getLanguage().startsWith("zh");
        AlertDialog.Builder builder = new AlertDialog.Builder(activity)
                .setTitle(title(prefersZh))
                .setMessage(body(prefersZh))
                .setPositiveButton(prefersZh ? "我知道了" : "OK", null);
        if (!isWatch) {
            builder.setNeutralButton(prefersZh ? "在线查看完整版" : "Read Full Policy", (d, w) -> {
                try {
                    activity.startActivity(new Intent(Intent.ACTION_VIEW,
                            Uri.parse(prefersZh ? PRIVACY_URL : PRIVACY_URL_EN)));
                } catch (ActivityNotFoundException ignored) { }
            });
        }
        return builder.show();
    }
}
