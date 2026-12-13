package dev.daipai.podhours;

import android.annotation.TargetApi;
import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.health.connect.HealthConnectException;
import android.health.connect.HealthConnectManager;
import android.health.connect.ReadRecordsRequestUsingTimeRange;
import android.health.connect.ReadRecordsResponse;
import android.health.connect.TimeInstantRangeFilter;
import android.health.connect.datatypes.RestingHeartRateRecord;
import android.health.connect.datatypes.SleepSessionRecord;
import android.health.connect.datatypes.StepsRecord;
import android.os.Build;
import android.os.OutcomeReceiver;
import android.webkit.WebView;
import android.widget.Toast;
import androidx.webkit.JavaScriptReplyProxy;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;
import java.time.Duration;
import java.time.Instant;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.concurrent.Executor;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;
import org.json.JSONException;
import org.json.JSONObject;

/**
 * Android 原生系统健康与多厂商健康 App 桥接器：
 * 1. Android 14+ (API 34+) 直接经由隔离的 Api34Reader 调用内置 HealthConnectManager 读取步数/睡眠/静息心率；
 * 2. 自动探测华为/荣耀/三星/小米/Zepp/OPPO/vivo/Google 等各厂商健康 App 并一键跳转导出入口；
 * 3. Android 6–13 优雅降级零崩溃、零额外第三方 SDK 体积负担。
 */
final class HealthConnectBridge {
    private static final String[][] VENDOR_HEALTH_APPS = {
            { "com.huawei.health", "华为运动健康" },
            { "com.hihonor.health", "荣耀运动健康" },
            { "com.sec.android.app.shealth", "三星健康" },
            { "com.mi.health", "小米运动健康" },
            { "com.huami.watch.hmwatchmanager", "Zepp Life" },
            { "com.oplus.health", "欢太健康 OHealth" },
            { "com.heytap.health", "欢太健康" },
            { "com.vivo.health", "vivo 健康" },
            { "com.google.android.apps.healthdata", "Health Connect" },
            { "com.google.android.apps.fitness", "Google Fit" },
    };

    private final Activity activity;
    private final Executor ioExecutor = Executors.newSingleThreadExecutor();
    private JavaScriptReplyProxy client;

    HealthConnectBridge(Activity activity) {
        this.activity = activity;
    }

    void install(WebView webView, String origin, WorkspaceLock lock) {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        WebViewCompat.addWebMessageListener(webView, "PodHoursHealth", Collections.singleton(origin),
                (web, message, source, mainFrame, reply) -> {
                    if (!mainFrame || !origin.equals(source.toString()) || lock.isLocked()) return;
                    client = reply;
                    String action = message.getData();
                    if ("status".equals(action)) {
                        sendStatus("");
                    } else if ("read".equals(action)) {
                        readHealthConnectSummary();
                    } else if ("open_vendor_health".equals(action)) {
                        openInstalledVendorHealth();
                    }
                });
    }

    private String[] detectInstalledVendor() {
        PackageManager pm = activity.getPackageManager();
        for (String[] pair : VENDOR_HEALTH_APPS) {
            if (pm.getLaunchIntentForPackage(pair[0]) != null) {
                return pair;
            }
        }
        return null;
    }

    private void openInstalledVendorHealth() {
        String[] found = detectInstalledVendor();
        if (found != null) {
            Intent launch = activity.getPackageManager().getLaunchIntentForPackage(found[0]);
            if (launch != null) {
                try {
                    activity.startActivity(launch);
                    return;
                } catch (ActivityNotFoundException | SecurityException ignored) {
                    // 回退打开 Health Connect 设置
                }
            }
        }
        if (Build.VERSION.SDK_INT >= 34) {
            try {
                Intent hc = new Intent("android.health.connect.action.HEALTH_HOME_SETTINGS");
                activity.startActivity(hc);
                return;
            } catch (ActivityNotFoundException | SecurityException ignored) {
                // 设备无独立 Health Connect 设置页面
            }
        }
        Toast.makeText(activity, R.string.health_app_not_found, Toast.LENGTH_LONG).show();
    }

    private void readHealthConnectSummary() {
        if (Build.VERSION.SDK_INT < 34) {
            sendStatus(activity.getString(R.string.health_connect_api_hint));
            return;
        }
        Api34Reader.read(activity, ioExecutor, this);
    }

    void sendStatus(String note) {
        sendMetrics(0, 0, 0, 0, note);
    }

    void sendMetrics(double stepsAvg, double sleepHours, double restingHr, int days, String note) {
        if (client == null || !WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return;
        String[] vendor = detectInstalledVendor();
        String vendorName = vendor != null ? vendor[1] : "";
        activity.runOnUiThread(() -> {
            try {
                client.postMessage(new JSONObject()
                        .put("provider", "Health Connect")
                        .put("vendorName", vendorName)
                        .put("available", Build.VERSION.SDK_INT >= 34)
                        .put("stepsAvg", stepsAvg)
                        .put("sleepHours", sleepHours)
                        .put("restingHr", restingHr)
                        .put("days", days)
                        .put("note", note)
                        .toString());
            } catch (JSONException ignored) {
                // 忽略序列化错误
            }
        });
    }

    @TargetApi(34)
    private static final class Api34Reader {
        static void read(Activity activity, Executor executor, HealthConnectBridge bridge) {
            HealthConnectManager manager = activity.getSystemService(HealthConnectManager.class);
            if (manager == null) {
                bridge.sendStatus(activity.getString(R.string.health_connect_unavailable));
                return;
            }
            Instant end = Instant.now();
            Instant start = end.minus(Duration.ofDays(30));
            TimeInstantRangeFilter range = new TimeInstantRangeFilter.Builder()
                    .setStartTime(start)
                    .setEndTime(end)
                    .build();

            final Map<String, Double> metrics = Collections.synchronizedMap(new LinkedHashMap<>());
            final AtomicInteger pending = new AtomicInteger(3);
            final AtomicInteger permErrors = new AtomicInteger(0);

            Runnable finish = () -> {
                if (pending.decrementAndGet() > 0) return;
                if (permErrors.get() == 3) {
                    openPermissions(activity);
                    bridge.sendStatus(activity.getString(R.string.health_connect_need_permission));
                    return;
                }
                double stepsAvg = metrics.getOrDefault("stepsAvg", 0.0);
                double sleepHours = metrics.getOrDefault("sleepHours", 0.0);
                double restingHr = metrics.getOrDefault("restingHr", 0.0);
                String note = (stepsAvg == 0 && sleepHours == 0 && restingHr == 0)
                        ? activity.getString(R.string.health_connect_empty)
                        : "";
                bridge.sendMetrics(stepsAvg, sleepHours, restingHr, 30, note);
            };

            ReadRecordsRequestUsingTimeRange<StepsRecord> stepsReq =
                    new ReadRecordsRequestUsingTimeRange.Builder<>(StepsRecord.class).setTimeRangeFilter(range).build();
            manager.readRecords(stepsReq, executor, new OutcomeReceiver<ReadRecordsResponse<StepsRecord>, HealthConnectException>() {
                @Override public void onResult(ReadRecordsResponse<StepsRecord> response) {
                    long total = 0;
                    for (StepsRecord record : response.getRecords()) total += record.getCount();
                    if (total > 0) metrics.put("stepsAvg", total / 30.0);
                    finish.run();
                }
                @Override public void onError(HealthConnectException error) {
                    if (error.getErrorCode() == HealthConnectException.ERROR_SECURITY) permErrors.incrementAndGet();
                    finish.run();
                }
            });

            ReadRecordsRequestUsingTimeRange<SleepSessionRecord> sleepReq =
                    new ReadRecordsRequestUsingTimeRange.Builder<>(SleepSessionRecord.class).setTimeRangeFilter(range).build();
            manager.readRecords(sleepReq, executor, new OutcomeReceiver<ReadRecordsResponse<SleepSessionRecord>, HealthConnectException>() {
                @Override public void onResult(ReadRecordsResponse<SleepSessionRecord> response) {
                    long mins = 0;
                    int count = response.getRecords().size();
                    for (SleepSessionRecord record : response.getRecords()) {
                        mins += Math.max(0L, Duration.between(record.getStartTime(), record.getEndTime()).toMinutes());
                    }
                    if (count > 0 && mins > 0) metrics.put("sleepHours", (mins / 60.0) / count);
                    finish.run();
                }
                @Override public void onError(HealthConnectException error) {
                    if (error.getErrorCode() == HealthConnectException.ERROR_SECURITY) permErrors.incrementAndGet();
                    finish.run();
                }
            });

            ReadRecordsRequestUsingTimeRange<RestingHeartRateRecord> hrReq =
                    new ReadRecordsRequestUsingTimeRange.Builder<>(RestingHeartRateRecord.class).setTimeRangeFilter(range).build();
            manager.readRecords(hrReq, executor, new OutcomeReceiver<ReadRecordsResponse<RestingHeartRateRecord>, HealthConnectException>() {
                @Override public void onResult(ReadRecordsResponse<RestingHeartRateRecord> response) {
                    long sum = 0;
                    int count = response.getRecords().size();
                    for (RestingHeartRateRecord record : response.getRecords()) sum += record.getBeatsPerMinute();
                    if (count > 0) metrics.put("restingHr", (double) sum / count);
                    finish.run();
                }
                @Override public void onError(HealthConnectException error) {
                    if (error.getErrorCode() == HealthConnectException.ERROR_SECURITY) permErrors.incrementAndGet();
                    finish.run();
                }
            });
        }

        private static void openPermissions(Activity activity) {
            activity.runOnUiThread(() -> {
                try {
                    Intent perm = new Intent(HealthConnectManager.ACTION_MANAGE_HEALTH_PERMISSIONS)
                            .putExtra(Intent.EXTRA_PACKAGE_NAME, activity.getPackageName());
                    activity.startActivity(perm);
                } catch (ActivityNotFoundException | SecurityException ignored) {
                    // 忽略无权限管理界面的机型
                }
            });
        }
    }
}
