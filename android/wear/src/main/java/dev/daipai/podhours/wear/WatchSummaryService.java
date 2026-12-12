package dev.daipai.podhours.wear;

import android.content.Context;
import android.content.SharedPreferences;
import com.google.android.gms.tasks.Task;
import com.google.android.gms.tasks.Tasks;
import com.google.android.gms.wearable.Wearable;
import com.google.android.gms.wearable.WearableListenerService;
import dev.daipai.podhours.WearSummary;

public final class WatchSummaryService extends WearableListenerService {
    static final String SUMMARY_KEY = "latest";

    static SharedPreferences store(Context context) {
        return context.getSharedPreferences("listening_summary", Context.MODE_PRIVATE);
    }

    @Override
    public Task<byte[]> onRequest(String nodeId, String path, byte[] data) {
        WearSummary summary = WearSummary.PATH.equals(path) ? WearSummary.read(data) : null;
        if (summary == null) return Tasks.forResult(new byte[0]);
        // 发送与接收端均核对邻近状态，只有本机持久化后才回执。
        return Wearable.getNodeClient(this).getConnectedNodes().continueWith(task -> {
            if (task.isSuccessful()) {
                for (var node : task.getResult()) {
                    if (node.isNearby() && node.getId().equals(nodeId)
                            && store(this).edit().putString(SUMMARY_KEY, summary.toJson()).commit()) {
                        return new byte[]{WearSummary.ACK};
                    }
                }
            }
            return new byte[0];
        });
    }
}
