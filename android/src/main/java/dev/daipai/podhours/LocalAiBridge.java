package dev.daipai.podhours;

import android.app.Activity;
import android.content.pm.PackageManager;
import android.os.Build;
import android.webkit.WebView;
import androidx.webkit.JavaScriptReplyProxy;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;
import java.util.Collections;
import java.util.Locale;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/**
 * Android 原生端侧 AI 硬件与运行时探测桥接（PodHoursLocalAI）：
 * 识别设备 SoC NPU/NNAPI 能力（Hexagon / Dimensity APU / Tensor TPU / Exynos NPU）及 Google AICore 状态，
 * 与离线工作台 WebNN / WebGPU / CPU 推理引擎协同择优。
 */
final class LocalAiBridge {
    private final Activity activity;

    LocalAiBridge(Activity activity) {
        this.activity = activity;
    }

    void install(WebView webView, String origin, WorkspaceLock lock) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        WebViewCompat.addWebMessageListener(webView, "PodHoursLocalAI", Collections.singleton(origin),
                (web, message, source, mainFrame, reply) -> {
                    if (!mainFrame || !origin.equals(source.toString()) || lock.isLocked()) return;
                    if ("probe".equals(message.getData())) {
                        sendProbe(reply);
                    }
                });
    }

    private boolean isAiCoreInstalled() {
        try {
            activity.getPackageManager().getPackageInfo("com.google.android.aicore", 0);
            return true;
        } catch (PackageManager.NameNotFoundException ignored) {
            return false;
        }
    }

    private String detectNpuName() {
        String soc = "";
        if (Build.VERSION.SDK_INT >= 31) {
            soc = (Build.SOC_MANUFACTURER + " " + Build.SOC_MODEL).trim();
        }
        String probe = (soc + " " + Build.HARDWARE + " " + Build.BOARD).toLowerCase(Locale.ROOT);
        if (probe.contains("qualcomm") || probe.contains("qcom") || probe.contains("sm8") || probe.contains("sm7")) {
            return (soc.isEmpty() ? "Snapdragon" : soc) + " · Hexagon NPU (NNAPI)";
        }
        if (probe.contains("mediatek") || probe.contains("mt6") || probe.contains("dimensity")) {
            return (soc.isEmpty() ? "MediaTek" : soc) + " · Dimensity APU (NNAPI)";
        }
        if (probe.contains("google") || probe.contains("tensor") || probe.contains("gs")) {
            return (soc.isEmpty() ? "Google Tensor" : soc) + " · Edge TPU (NNAPI)";
        }
        if (probe.contains("samsung") || probe.contains("exynos") || probe.contains("s5e")) {
            return (soc.isEmpty() ? "Exynos" : soc) + " · Samsung NPU (NNAPI)";
        }
        if (probe.contains("kirin") || probe.contains("hisilicon")) {
            return (soc.isEmpty() ? "Kirin" : soc) + " · Da Vinci NPU";
        }
        return Build.VERSION.SDK_INT >= 29 ? "Android NNAPI Accelerator" : "";
    }

    private void sendProbe(JavaScriptReplyProxy reply) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        String npuName = detectNpuName();
        boolean hasNpu = !npuName.isEmpty();
        boolean hasAiCore = isAiCoreInstalled();
        int cores = Math.max(1, Runtime.getRuntime().availableProcessors());
        String cpuLabel = Build.VERSION.SDK_INT >= 31 && !Build.SOC_MODEL.isEmpty()
                ? Build.SOC_MODEL : Build.HARDWARE;
        try {
            JSONArray npuList = new JSONArray();
            if (hasNpu) npuList.put(npuName);
            JSONArray gpuList = new JSONArray().put("Android Vulkan / Adreno·Mali GPU");
            JSONArray runtimes = new JSONArray();
            if (hasAiCore) {
                runtimes.put(new JSONObject()
                        .put("id", "android-aicore")
                        .put("label", "Google AICore (On-Device NPU)")
                        .put("accelerator", npuName));
            }
            JSONObject hardware = new JSONObject()
                    .put("platform", "android")
                    .put("arch", Build.SUPPORTED_ABIS.length > 0 ? Build.SUPPORTED_ABIS[0] : "arm64")
                    .put("cpu", new JSONObject().put("model", cpuLabel).put("cores", cores))
                    .put("npu", npuList)
                    .put("gpu", gpuList)
                    .put("hasNpu", hasNpu)
                    .put("hasGpu", true);
            reply.postMessage(new JSONObject()
                    .put("host", AudioOutputs.host())
                    .put("hardware", hardware)
                    .put("runtimes", runtimes)
                    .put("recommendedTier", hasNpu ? "npu" : "gpu")
                    .toString());
        } catch (JSONException ignored) {
            // 忽略 JSON 构造异常
        }
    }
}
