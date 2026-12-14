package dev.daipai.podhours;

import android.annotation.TargetApi;
import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.health.connect.HealthConnectException;
import android.health.connect.HealthConnectManager;
import android.health.connect.ReadRecordsRequestUsingFilters;
import android.health.connect.ReadRecordsResponse;
import android.health.connect.TimeInstantRangeFilter;
import android.health.connect.datatypes.Record;
import android.health.connect.datatypes.RestingHeartRateRecord;
import android.health.connect.datatypes.SleepSessionRecord;
import android.health.connect.datatypes.StepsRecord;
import android.os.Build;
import android.os.OutcomeReceiver;
import android.widget.Toast;
import java.time.Duration;
import java.time.Instant;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.Executor;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * 纯原生 Android 健康连接与多厂商健康 App 桥接器（零 WebView 依赖）：
 * Android 14+ 直接经由系统内置 HealthConnectManager 读取近 30 天步数、睡眠与静息心率，
 * 并自动探测已安装的厂商健康 App 提供一键跳转导出入口。
 */
final class HealthConnectBridge {
    interface Callback {
        void onSummary(Summary summary);
    }

    static final class Summary {
        final boolean supported;
        final String vendorName;
        final double stepsAvg;
        final double sleepHours;
        final double restingHr;
        final String message;

        Summary(boolean supported, String vendorName, double stepsAvg, double sleepHours, double restingHr, String message) {
            this.supported = supported;
            this.vendorName = vendorName;
            this.stepsAvg = stepsAvg;
            this.sleepHours = sleepHours;
            this.restingHr = restingHr;
            this.message = message;
        }

        String displayLine() {
            if (stepsAvg > 0 || sleepHours > 0 || restingHr > 0) {
                return String.format(Locale.CHINA,
                        "近 30 天 · 日均 %,.0f 步 · 睡眠 %.1f 小时 · 静息心率 %.0f bpm",
                        stepsAvg, sleepHours, restingHr);
            }
            if (message != null && !message.isEmpty()) return message;
            return supported ? "点击读取 Android Health Connect 近 30 天步数、睡眠与心率" : "当前系统版本低于 Android 14，可导入各厂商导出文件";
        }
    }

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

    HealthConnectBridge(Activity activity) {
        this.activity = activity;
    }

    String installedVendorName() {
        String[] found = detectInstalledVendor();
        return found != null ? found[1] : "";
    }

    Summary initialStatus() {
        return new Summary(Build.VERSION.SDK_INT >= 34, installedVendorName(), 0, 0, 0, "");
    }

    void readSummary(Callback callback) {
        if (Build.VERSION.SDK_INT < 34) {
            callback.onSummary(new Summary(false, installedVendorName(), 0, 0, 0,
                    activity.getString(R.string.health_connect_api_hint)));
            return;
        }
        Api34Reader.read(activity, ioExecutor, installedVendorName(), summary ->
                activity.runOnUiThread(() -> callback.onSummary(summary)));
    }

    void openInstalledVendorHealth() {
        String[] found = detectInstalledVendor();
        if (found != null) {
            Intent launch = activity.getPackageManager().getLaunchIntentForPackage(found[0]);
            if (launch != null) {
                try {
                    activity.startActivity(launch);
                    return;
                } catch (ActivityNotFoundException | SecurityException ignored) { }
            }
        }
        if (Build.VERSION.SDK_INT >= 34) {
            try {
                activity.startActivity(new Intent("android.health.connect.action.HEALTH_HOME_SETTINGS"));
                return;
            } catch (ActivityNotFoundException ignored) { }
        }
        Toast.makeText(activity, R.string.health_app_not_found, Toast.LENGTH_SHORT).show();
    }

    private String[] detectInstalledVendor() {
        PackageManager pm = activity.getPackageManager();
        for (String[] pair : VENDOR_HEALTH_APPS) {
            if (pm.getLaunchIntentForPackage(pair[0]) != null) return pair;
        }
        return null;
    }

    @TargetApi(34)
    private static final class Api34Reader {
        private interface MetricReducer<T extends Record> {
            double reduce(List<T> records);
        }

        static void read(Activity activity, Executor executor, String vendorName, Callback cb) {
            HealthConnectManager manager = activity.getSystemService(HealthConnectManager.class);
            if (manager == null) {
                cb.onSummary(new Summary(false, vendorName, 0, 0, 0, activity.getString(R.string.health_connect_unavailable)));
                return;
            }
            Instant end = Instant.now();
            Instant start = end.minus(Duration.ofDays(30));
            TimeInstantRangeFilter range = new TimeInstantRangeFilter.Builder().setStartTime(start).setEndTime(end).build();
            Map<String, Double> metrics = Collections.synchronizedMap(new LinkedHashMap<>());
            AtomicInteger pending = new AtomicInteger(3);
            AtomicInteger permErrors = new AtomicInteger(0);

            Runnable finish = () -> {
                if (pending.decrementAndGet() > 0) return;
                if (permErrors.get() == 3) {
                    openPermissions(activity);
                    cb.onSummary(new Summary(true, vendorName, 0, 0, 0, activity.getString(R.string.health_connect_need_permission)));
                    return;
                }
                double steps = metrics.containsKey("steps") ? metrics.get("steps") : 0.0;
                double sleep = metrics.containsKey("sleep") ? metrics.get("sleep") : 0.0;
                double hr = metrics.containsKey("hr") ? metrics.get("hr") : 0.0;
                String note = (steps == 0 && sleep == 0 && hr == 0) ? activity.getString(R.string.health_connect_empty) : "";
                cb.onSummary(new Summary(true, vendorName, steps, sleep, hr, note));
            };

            queryMetric(manager, executor, range, StepsRecord.class, "steps", list -> {
                long total = 0;
                for (StepsRecord r : list) total += r.getCount();
                return total > 0 ? total / 30.0 : 0.0;
            }, metrics, permErrors, finish);

            queryMetric(manager, executor, range, SleepSessionRecord.class, "sleep", list -> {
                long mins = 0;
                for (SleepSessionRecord r : list) mins += Math.max(0L, Duration.between(r.getStartTime(), r.getEndTime()).toMinutes());
                return !list.isEmpty() && mins > 0 ? (mins / 60.0) / list.size() : 0.0;
            }, metrics, permErrors, finish);

            queryMetric(manager, executor, range, RestingHeartRateRecord.class, "hr", list -> {
                long sum = 0;
                for (RestingHeartRateRecord r : list) sum += r.getBeatsPerMinute();
                return !list.isEmpty() ? (double) sum / list.size() : 0.0;
            }, metrics, permErrors, finish);
        }

        private static <T extends Record> void queryMetric(
                HealthConnectManager manager, Executor executor, TimeInstantRangeFilter range,
                Class<T> cls, String key, MetricReducer<T> reducer,
                Map<String, Double> metrics, AtomicInteger permErrors, Runnable finish) {
            ReadRecordsRequestUsingFilters<T> req = new ReadRecordsRequestUsingFilters.Builder<>(cls).setTimeRangeFilter(range).build();
            manager.readRecords(req, executor, new OutcomeReceiver<ReadRecordsResponse<T>, HealthConnectException>() {
                @Override public void onResult(ReadRecordsResponse<T> res) {
                    double v = reducer.reduce(res.getRecords());
                    if (v > 0) metrics.put(key, v);
                    finish.run();
                }
                @Override public void onError(HealthConnectException err) {
                    if (err.getErrorCode() == HealthConnectException.ERROR_SECURITY) permErrors.incrementAndGet();
                    finish.run();
                }
            });
        }

        private static void openPermissions(Activity activity) {
            activity.runOnUiThread(() -> {
                try {
                    activity.startActivity(new Intent(HealthConnectManager.ACTION_MANAGE_HEALTH_PERMISSIONS)
                            .putExtra(Intent.EXTRA_PACKAGE_NAME, activity.getPackageName()));
                } catch (ActivityNotFoundException | SecurityException ignored) { }
            });
        }
    }
}
