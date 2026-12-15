package dev.daipai.podhours;

import android.annotation.TargetApi;
import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.health.connect.AggregateRecordsRequest;
import android.health.connect.AggregateRecordsResponse;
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
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.Executor;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * 纯原生 Android 健康连接与多厂商健康 App 桥接器（零 WebView 依赖）：
 * Android 14+ 直接经由系统内置 HealthConnectManager 聚合读取近 30 天去重步数、全分页睡眠与静息心率，
 * 并准确区分未授权、读取异常与空记录状态。
 */
final class HealthConnectBridge {
    interface Callback {
        void onSummary(Summary summary);
    }

    static final int STATE_IDLE = 0;
    static final int STATE_OK = 1;
    static final int STATE_EMPTY = 2;
    static final int STATE_DENIED = 3;
    static final int STATE_ERROR = 4;

    static final class Summary {
        final boolean supported;
        final String vendorName;
        final double stepsAvg;
        final double sleepHours;
        final double restingHr;
        final int stepsState;
        final int sleepState;
        final int hrState;
        final String message;

        Summary(boolean supported, String vendorName, double stepsAvg, double sleepHours, double restingHr, String message) {
            this(supported, vendorName, stepsAvg, sleepHours, restingHr, STATE_IDLE, STATE_IDLE, STATE_IDLE, message);
        }

        Summary(boolean supported, String vendorName, double stepsAvg, double sleepHours, double restingHr,
                int stepsState, int sleepState, int hrState, String message) {
            this.supported = supported;
            this.vendorName = vendorName;
            this.stepsAvg = stepsAvg;
            this.sleepHours = sleepHours;
            this.restingHr = restingHr;
            this.stepsState = stepsState;
            this.sleepState = sleepState;
            this.hrState = hrState;
            this.message = message;
        }

        String displayLine() {
            boolean hasAnyOk = stepsState == STATE_OK || sleepState == STATE_OK || hrState == STATE_OK;
            boolean hasIssue = stepsState == STATE_DENIED || sleepState == STATE_DENIED || hrState == STATE_DENIED
                    || stepsState == STATE_ERROR || sleepState == STATE_ERROR || hrState == STATE_ERROR;
            if (hasAnyOk || hasIssue) {
                String stepsStr = formatMetric(stepsState, String.format(Locale.CHINA, "%,.0f 步", stepsAvg));
                String sleepStr = formatMetric(sleepState, String.format(Locale.CHINA, "%.1f 小时", sleepHours));
                String hrStr = formatMetric(hrState, String.format(Locale.CHINA, "%.0f bpm", restingHr));
                String line = "近 30 天 · 日均 " + stepsStr + " · 睡眠 " + sleepStr + " · 静息心率 " + hrStr;
                return (message != null && !message.isEmpty()) ? (line + "\n" + message) : line;
            }
            if (message != null && !message.isEmpty()) return message;
            return supported ? "点击读取 Android Health Connect 近 30 天步数、睡眠与心率" : "当前系统版本低于 Android 14，可导入各厂商导出文件";
        }

        private static String formatMetric(int state, String okValue) {
            if (state == STATE_OK) return okValue;
            if (state == STATE_DENIED) return "未授权";
            if (state == STATE_ERROR) return "读取失败";
            return "暂无";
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
    private final ExecutorService ioExecutor = Executors.newSingleThreadExecutor();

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
                activity.runOnUiThread(() -> {
                    if (activity.isFinishing() || activity.isDestroyed()) return;
                    callback.onSummary(summary);
                }));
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

    void close() {
        ioExecutor.shutdownNow();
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
        private static final int MAX_PAGES = 40;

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
            Map<String, Integer> states = Collections.synchronizedMap(new LinkedHashMap<>());
            AtomicInteger pending = new AtomicInteger(3);

            Runnable finish = () -> {
                if (pending.decrementAndGet() > 0) return;
                int sState = states.containsKey("steps") ? states.get("steps") : STATE_EMPTY;
                int slState = states.containsKey("sleep") ? states.get("sleep") : STATE_EMPTY;
                int hrState = states.containsKey("hr") ? states.get("hr") : STATE_EMPTY;
                int deniedCount = (sState == STATE_DENIED ? 1 : 0) + (slState == STATE_DENIED ? 1 : 0) + (hrState == STATE_DENIED ? 1 : 0);
                int errorCount = (sState == STATE_ERROR ? 1 : 0) + (slState == STATE_ERROR ? 1 : 0) + (hrState == STATE_ERROR ? 1 : 0);

                if (deniedCount == 3) {
                    openPermissions(activity);
                    cb.onSummary(new Summary(true, vendorName, 0, 0, 0, STATE_IDLE, STATE_IDLE, STATE_IDLE,
                            activity.getString(R.string.health_connect_need_permission)));
                    return;
                }
                double steps = metrics.containsKey("steps") ? metrics.get("steps") : 0.0;
                double sleep = metrics.containsKey("sleep") ? metrics.get("sleep") : 0.0;
                double hr = metrics.containsKey("hr") ? metrics.get("hr") : 0.0;

                String note = "";
                if (deniedCount > 0) {
                    openPermissions(activity);
                    note = "部分健康权限未开启，请在 Health Connect 授权后重新读取。";
                } else if (errorCount > 0) {
                    note = "部分健康指标读取异常，已保留可用项目。";
                } else if (sState != STATE_OK && slState != STATE_OK && hrState != STATE_OK) {
                    note = activity.getString(R.string.health_connect_empty);
                }
                cb.onSummary(new Summary(true, vendorName, steps, sleep, hr, sState, slState, hrState, note));
            };

            // 步数使用系统 aggregate 接口（StepsRecord.STEPS_COUNT_TOTAL），自动合并去重手机与手表多源记录
            queryAggregatedSteps(manager, executor, range, metrics, states, finish);

            queryPagedMetric(manager, executor, range, SleepSessionRecord.class, "sleep", list -> {
                long mins = 0;
                for (SleepSessionRecord r : list) mins += Math.max(0L, Duration.between(r.getStartTime(), r.getEndTime()).toMinutes());
                return !list.isEmpty() && mins > 0 ? (mins / 60.0) / list.size() : 0.0;
            }, metrics, states, finish);

            queryPagedMetric(manager, executor, range, RestingHeartRateRecord.class, "hr", list -> {
                long sum = 0;
                for (RestingHeartRateRecord r : list) sum += r.getBeatsPerMinute();
                return !list.isEmpty() ? (double) sum / list.size() : 0.0;
            }, metrics, states, finish);
        }

        private static void queryAggregatedSteps(
                HealthConnectManager manager, Executor executor, TimeInstantRangeFilter range,
                Map<String, Double> metrics, Map<String, Integer> states, Runnable finish) {
            AggregateRecordsRequest<Long> req = new AggregateRecordsRequest.Builder<Long>(range)
                    .addAggregationType(StepsRecord.STEPS_COUNT_TOTAL)
                    .build();
            manager.aggregate(req, executor, new OutcomeReceiver<AggregateRecordsResponse<Long>, HealthConnectException>() {
                @Override public void onResult(AggregateRecordsResponse<Long> res) {
                    Long total = res.get(StepsRecord.STEPS_COUNT_TOTAL);
                    if (total != null && total > 0L) {
                        metrics.put("steps", total / 30.0);
                        states.put("steps", STATE_OK);
                    } else {
                        states.put("steps", STATE_EMPTY);
                    }
                    finish.run();
                }

                @Override public void onError(HealthConnectException err) {
                    states.put("steps", err.getErrorCode() == HealthConnectException.ERROR_SECURITY ? STATE_DENIED : STATE_ERROR);
                    finish.run();
                }
            });
        }

        private static <T extends Record> void queryPagedMetric(
                HealthConnectManager manager, Executor executor, TimeInstantRangeFilter range,
                Class<T> cls, String key, MetricReducer<T> reducer,
                Map<String, Double> metrics, Map<String, Integer> states, Runnable finish) {
            fetchPage(manager, executor, range, cls, key, reducer, metrics, states, finish, -1L, new ArrayList<>(), 0);
        }

        private static <T extends Record> void fetchPage(
                HealthConnectManager manager, Executor executor, TimeInstantRangeFilter range,
                Class<T> cls, String key, MetricReducer<T> reducer,
                Map<String, Double> metrics, Map<String, Integer> states, Runnable finish,
                long pageToken, List<T> accumulated, int pageCount) {
            ReadRecordsRequestUsingFilters.Builder<T> builder = new ReadRecordsRequestUsingFilters.Builder<>(cls)
                    .setTimeRangeFilter(range);
            if (pageToken >= 0L) builder.setPageToken(pageToken);
            manager.readRecords(builder.build(), executor, new OutcomeReceiver<ReadRecordsResponse<T>, HealthConnectException>() {
                @Override public void onResult(ReadRecordsResponse<T> res) {
                    accumulated.addAll(res.getRecords());
                    long nextToken = res.getNextPageToken();
                    if (nextToken >= 0L && pageCount + 1 < MAX_PAGES) {
                        fetchPage(manager, executor, range, cls, key, reducer, metrics, states, finish,
                                nextToken, accumulated, pageCount + 1);
                        return;
                    }
                    double v = reducer.reduce(accumulated);
                    if (v > 0.0) {
                        metrics.put(key, v);
                        states.put(key, STATE_OK);
                    } else {
                        states.put(key, STATE_EMPTY);
                    }
                    finish.run();
                }

                @Override public void onError(HealthConnectException err) {
                    states.put(key, err.getErrorCode() == HealthConnectException.ERROR_SECURITY ? STATE_DENIED : STATE_ERROR);
                    finish.run();
                }
            });
        }

        private static void openPermissions(Activity activity) {
            activity.runOnUiThread(() -> {
                if (activity.isFinishing() || activity.isDestroyed()) return;
                try {
                    activity.startActivity(new Intent(HealthConnectManager.ACTION_MANAGE_HEALTH_PERMISSIONS)
                            .putExtra(Intent.EXTRA_PACKAGE_NAME, activity.getPackageName()));
                } catch (ActivityNotFoundException | SecurityException ignored) { }
            });
        }
    }
}
