package dev.daipai.podhours;

import android.app.Activity;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Switch;
import android.widget.TextView;
import android.widget.Toast;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * 原生「排行榜」标签页：周/月/年公开榜单、群体统计、自愿发布参榜、每次自动更新榜单开关与退出删除。
 */
final class LeaderboardTab {
    private final Activity activity;
    private final NativeTheme theme;
    private final ExecutorService net = Executors.newSingleThreadExecutor();
    private volatile boolean released;

    private String period = "month";
    private LinearLayout statsHost;
    private LinearLayout rowsHost;
    private TextView statusTv;

    LeaderboardTab(Activity activity, NativeTheme theme) {
        this.activity = activity;
        this.theme = theme;
    }

    View build(ListeningModels.Report currentReport) {
        ScrollView scroll = new ScrollView(activity);
        LinearLayout root = new LinearLayout(activity);
        root.setOrientation(LinearLayout.VERTICAL);
        int pad = NativeUi.dp(activity, 16);
        root.setPadding(pad, NativeUi.dp(activity, 12), pad, NativeUi.dp(activity, 28));

        // 1. 周期切换与群体统计卡
        LinearLayout topCard = NativeUi.card(activity, theme);
        topCard.addView(NativeUi.heading(activity, theme, "聆听排行榜", 20));
        LinearLayout seg = new LinearLayout(activity);
        seg.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        slp.topMargin = NativeUi.dp(activity, 12);
        seg.setLayoutParams(slp);
        String[][] tabs = { { "week", "本周" }, { "month", "本月" }, { "year", "本年" } };
        for (int i = 0; i < tabs.length; i++) {
            String key = tabs[i][0];
            Button b = NativeUi.pillButton(activity, theme, tabs[i][1], key.equals(period), () -> {
                period = key;
                for (int k = 0; k < seg.getChildCount(); k++) {
                    Button item = (Button) seg.getChildAt(k);
                    boolean active = key.equals(item.getTag());
                    item.setTextColor(active ? theme.accentInk : theme.text);
                    item.setBackground(NativeTheme.pillDrawable(activity, active ? theme.accent : theme.surfaceStrong,
                            active ? Color.TRANSPARENT : theme.stroke));
                }
                loadBoard();
            });
            b.setTag(key);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 38), 1f);
            if (i > 0) lp.leftMargin = NativeUi.dp(activity, 8);
            b.setLayoutParams(lp);
            seg.addView(b);
        }
        topCard.addView(seg);
        statsHost = new LinearLayout(activity);
        statsHost.setOrientation(LinearLayout.VERTICAL);
        topCard.addView(statsHost);
        root.addView(topCard);

        // 2. 榜单列表卡
        LinearLayout listCard = NativeUi.card(activity, theme);
        listCard.addView(NativeUi.heading(activity, theme, "公开时长排名", 16));
        statusTv = NativeUi.muted(activity, theme, "正在获取排行榜…", 13);
        statusTv.setPadding(0, NativeUi.dp(activity, 8), 0, NativeUi.dp(activity, 4));
        listCard.addView(statusTv);
        rowsHost = new LinearLayout(activity);
        rowsHost.setOrientation(LinearLayout.VERTICAL);
        listCard.addView(rowsHost);
        root.addView(listCard);

        // 3. 参与排行榜卡（含每次自动更新榜单开关）
        LinearLayout joinCard = NativeUi.card(activity, theme);
        joinCard.addView(NativeUi.heading(activity, theme, "加入排行榜", 16));
        TextView note = NativeUi.muted(activity, theme,
                "自愿参与：仅上传昵称及当前 UTC 周、月、年汇总分钟数，不上传原始健康记录或耳机型号。", 12);
        note.setPadding(0, NativeUi.dp(activity, 4), 0, NativeUi.dp(activity, 10));
        joinCard.addView(note);

        EditText nickInput = new EditText(activity);
        nickInput.setHint("输入公开昵称（1~24 字）");
        nickInput.setText(LeaderboardClient.savedNickname(activity));
        nickInput.setTextColor(theme.text);
        nickInput.setHintTextColor(theme.muted);
        nickInput.setSingleLine(true);
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(theme.surfaceStrong);
        bg.setCornerRadius(NativeUi.dp(activity, 14));
        bg.setStroke(NativeUi.dp(activity, 1), theme.stroke);
        nickInput.setBackground(bg);
        int ip = NativeUi.dp(activity, 12);
        nickInput.setPadding(ip, ip, ip, ip);
        joinCard.addView(nickInput);

        Switch autoSyncSw = new Switch(activity);
        autoSyncSw.setText("导入新记录时自动更新榜单");
        autoSyncSw.setTextColor(theme.text);
        autoSyncSw.setTextSize(13);
        autoSyncSw.setChecked(LeaderboardClient.autoSyncEnabled(activity));
        autoSyncSw.setMinHeight(NativeUi.dp(activity, 46));
        autoSyncSw.setOnCheckedChangeListener((v, checked) -> LeaderboardClient.setAutoSync(activity, checked));
        joinCard.addView(autoSyncSw);

        boolean canPublish = currentReport != null && !currentReport.isSample
                && (currentReport.weekMinutes > 0 || currentReport.monthMinutes > 0 || currentReport.yearMinutes > 0);
        final Button[] delBtnHolder = new Button[1];
        Runnable syncMemberUi = () -> {
            if (delBtnHolder[0] != null) {
                boolean joined = !LeaderboardClient.savedToken(activity).isEmpty();
                delBtnHolder[0].setVisibility(joined ? View.VISIBLE : View.GONE);
            }
        };

        Button submitBtn = NativeUi.pillButton(activity, theme,
                canPublish ? "同意公开并发布到排行榜" : "请先导入真实健康文件再参榜", true, () -> {
                    if (!canPublish) {
                        Toast.makeText(activity, "示例报告不参与公开榜单，请导入真实健康包", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    String nick = nickInput.getText().toString().trim();
                    if (nick.isEmpty() || nick.length() > 24) {
                        Toast.makeText(activity, "请输入 1~24 字的公开昵称", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    LeaderboardClient.runSerialized(() -> {
                        try {
                            LeaderboardClient.submitEntry(activity, nick,
                                    currentReport.weekMinutes, currentReport.monthMinutes, currentReport.yearMinutes);
                            activity.runOnUiThread(() -> {
                                if (released || activity.isFinishing() || activity.isDestroyed()) return;
                                syncMemberUi.run();
                                Toast.makeText(activity, "已发布到公开排行榜", Toast.LENGTH_SHORT).show();
                                loadBoard();
                            });
                        } catch (Exception err) {
                            activity.runOnUiThread(() -> {
                                if (released || activity.isFinishing() || activity.isDestroyed()) return;
                                Toast.makeText(activity, "提交失败：" + err.getMessage(), Toast.LENGTH_LONG).show();
                            });
                        }
                    });
                });
        joinCard.addView(submitBtn);

        Button delBtn = NativeUi.pillButton(activity, theme, "退出排行榜并删除记录", false, () ->
                LeaderboardClient.runSerialized(() -> {
                    try {
                        LeaderboardClient.deleteEntry(activity);
                        activity.runOnUiThread(() -> {
                            if (released || activity.isFinishing() || activity.isDestroyed()) return;
                            autoSyncSw.setChecked(false);
                            syncMemberUi.run();
                            Toast.makeText(activity, "已删除本机上榜记录", Toast.LENGTH_SHORT).show();
                            loadBoard();
                        });
                    } catch (Exception err) {
                        activity.runOnUiThread(() -> {
                            if (released || activity.isFinishing() || activity.isDestroyed()) return;
                            Toast.makeText(activity, "删除失败：" + err.getMessage(), Toast.LENGTH_LONG).show();
                        });
                    }
                }));
        LinearLayout.LayoutParams dlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        dlp.topMargin = NativeUi.dp(activity, 8);
        delBtn.setLayoutParams(dlp);
        delBtnHolder[0] = delBtn;
        syncMemberUi.run();
        joinCard.addView(delBtn);
        root.addView(joinCard);

        loadBoard();
        scroll.addView(root);
        return scroll;
    }

    void release() {
        released = true;
        net.shutdownNow();
    }

    private void loadBoard() {
        if (released || net.isShutdown()) return;
        final String target = period;
        statusTv.setVisibility(View.VISIBLE);
        statusTv.setText("正在加载榜单…");
        rowsHost.removeAllViews();
        try {
            net.execute(() -> {
                try {
                    LeaderboardClient.BoardResult res = LeaderboardClient.fetchBoard(target);
                    activity.runOnUiThread(() -> {
                        if (released || !target.equals(period) || activity.isFinishing() || activity.isDestroyed()) return;
                        statsHost.removeAllViews();
                        statsHost.addView(NativeUi.metricGrid(activity, theme, new String[][] {
                                { String.valueOf(res.participants), "参与人数" },
                                { res.avgMinutes > 0 ? ListeningModels.formatMinutes(res.avgMinutes) : "—", "群体平均" },
                                { res.medianMinutes > 0 ? ListeningModels.formatMinutes(res.medianMinutes) : "—", "中位数" },
                                { res.p90Minutes > 0 ? ListeningModels.formatMinutes(res.p90Minutes) : "—", "前 10% 线" }
                        }));
                        if (res.entries.isEmpty()) {
                            statusTv.setText("本周期还没有上榜记录");
                            return;
                        }
                        statusTv.setVisibility(View.GONE);
                        for (LeaderboardClient.Entry e : res.entries) {
                            LinearLayout row = new LinearLayout(activity);
                            row.setOrientation(LinearLayout.HORIZONTAL);
                            row.setGravity(Gravity.CENTER_VERTICAL);
                            row.setPadding(0, NativeUi.dp(activity, 10), 0, NativeUi.dp(activity, 10));
                            TextView rank = NativeUi.heading(activity, theme, String.valueOf(e.rank), 15);
                            rank.setTextColor(e.rank <= 3 ? theme.accent : theme.muted);
                            rank.setWidth(NativeUi.dp(activity, 34));
                            TextView nick = NativeUi.heading(activity, theme, e.nickname, 15);
                            nick.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
                            TextView mins = NativeUi.muted(activity, theme, ListeningModels.formatMinutes(e.minutes), 13);
                            mins.setTextColor(theme.accent);
                            row.addView(rank);
                            row.addView(nick);
                            row.addView(mins);
                            rowsHost.addView(row);
                        }
                    });
                } catch (Exception err) {
                    activity.runOnUiThread(() -> {
                        if (released || activity.isFinishing() || activity.isDestroyed()) return;
                        statusTv.setText("暂时无法连接榜单服务，请检查网络后重试。");
                    });
                }
            });
        } catch (java.util.concurrent.RejectedExecutionException ignored) { }
    }
}
