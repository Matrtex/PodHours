package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.widget.Toast;
import com.google.android.gms.wearable.CapabilityClient;
import com.google.android.gms.wearable.Node;
import com.google.android.gms.wearable.Wearable;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

final class WearReportSync {
    private final Activity activity;
    private AlertDialog dialog;
    private int request;

    WearReportSync(Activity activity) {
        this.activity = activity;
    }

    void chooseWatch(WearSummary summary) {
        if (!active()) return;
        int current = ++request;
        if (summary == null) {
            announce(R.string.watch_sync_no_report);
            return;
        }
        Wearable.getCapabilityClient(activity).getCapability(WearSummary.CAPABILITY, CapabilityClient.FILTER_REACHABLE)
                .addOnCompleteListener(activity, task -> {
                    if (!active() || request != current) return;
                    if (!task.isSuccessful()) {
                        announce(R.string.watch_sync_unavailable);
                        return;
                    }
                    List<Node> nearby = new ArrayList<>();
                    for (Node node : task.getResult().getNodes()) {
                        if (node.isNearby()) nearby.add(node);
                    }
                    // Android 6.0 尚无 List.sort 和 Comparator.comparing。
                    Collections.sort(nearby, (left, right) -> {
                        int byName = left.getDisplayName().compareTo(right.getDisplayName());
                        return byName != 0 ? byName : left.getId().compareTo(right.getId());
                    });
                    if (nearby.isEmpty()) announce(R.string.watch_sync_no_watch);
                    else if (nearby.size() == 1) confirm(nearby.get(0), summary);
                    else {
                        String[] names = new String[nearby.size()];
                        for (int index = 0; index < names.length; index++) names[index] = nearby.get(index).getDisplayName();
                        dialog = WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                                .setTitle(R.string.watch_sync_choose)
                                .setItems(names, (dialog, index) -> confirm(nearby.get(index), summary))
                                .setNegativeButton(android.R.string.cancel, null)
                                .show());
                    }
                });
    }

    private void confirm(Node watch, WearSummary summary) {
        dialog = WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                .setTitle(R.string.watch_sync_confirm_title)
                .setMessage(activity.getString(R.string.watch_sync_consent, watch.getDisplayName(), summary.start, summary.end))
                .setPositiveButton(R.string.watch_sync_send, (dialog, button) -> send(watch, summary))
                .setNegativeButton(android.R.string.cancel, null)
                .show());
    }

    private void send(Node watch, WearSummary summary) {
        int current = request;
        // 确认后重新核对附近连接，避免向已经远离的手表发起请求。
        Wearable.getCapabilityClient(activity).getCapability(WearSummary.CAPABILITY, CapabilityClient.FILTER_REACHABLE)
                .addOnCompleteListener(activity, result -> {
                    if (!active() || request != current) return;
                    if (result.isSuccessful()) {
                        for (Node node : result.getResult().getNodes()) {
                            if (node.isNearby() && node.getId().equals(watch.getId())) {
                                sendConfirmed(node, summary);
                                return;
                            }
                        }
                    }
                    announce(R.string.watch_sync_failed);
                });
    }

    private void sendConfirmed(Node watch, WearSummary summary) {
        Wearable.getMessageClient(activity).sendRequest(watch.getId(), WearSummary.PATH,
                        summary.toJson().getBytes(StandardCharsets.UTF_8))
                .addOnCompleteListener(activity, task -> {
                    byte[] reply = task.isSuccessful() ? task.getResult() : null;
                    announce(reply != null && reply.length == 1 && reply[0] == WearSummary.ACK
                            ? R.string.watch_sync_done : R.string.watch_sync_failed);
                });
    }

    private boolean active() {
        return !activity.isFinishing() && !activity.isDestroyed();
    }

    void close() {
        request++;
        if (dialog != null) {
            dialog.dismiss();
            dialog = null;
        }
    }

    private void announce(int message) {
        if (active()) Toast.makeText(activity, message, Toast.LENGTH_LONG).show();
    }
}
