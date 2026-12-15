package dev.daipai.podhours;

import android.app.AlertDialog;
import android.content.Context;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.view.ViewGroup;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/** 原生 Android 自定义云端 AI 终结点配置弹窗与多轮对话式聆听分析弹窗。 */
final class ReportAiDialogs {
    private static final ExecutorService EXECUTOR = Executors.newCachedThreadPool();
    private static final Handler MAIN = new Handler(Looper.getMainLooper());

    private interface TextAction {
        void run(String value);
    }

    private ReportAiDialogs() {}

    static void showConfigDialog(Context ctx, NativeTheme theme, CloudAiClient client, Runnable onSaved) {
        CloudAiClient.Config current = client.loadConfig();

        ScrollView scroll = new ScrollView(ctx);
        LinearLayout box = new LinearLayout(ctx);
        box.setOrientation(LinearLayout.VERTICAL);
        int pad = NativeUi.dp(ctx, 18);
        box.setPadding(pad, pad, pad, pad);

        CheckBox enableBox = new CheckBox(ctx);
        enableBox.setText("启用自定义云端 AI 终结点");
        enableBox.setChecked(current.enabled);
        box.addView(enableBox);

        TextView privacy = NativeUi.muted(ctx, theme, "仅在你点击云端解读或提问时发送当前报告脱敏统计汇总，绝不上传原始健康明细。", 12);
        privacy.setPadding(0, NativeUi.dp(ctx, 4), 0, NativeUi.dp(ctx, 10));
        box.addView(privacy);

        TextView presetLabel = NativeUi.heading(ctx, theme, "常见终结点预设（也可完全自定义）", 13);
        box.addView(presetLabel);

        HorizontalScrollView presetScroll = new HorizontalScrollView(ctx);
        LinearLayout presetRow = new LinearLayout(ctx);
        presetRow.setOrientation(LinearLayout.HORIZONTAL);
        presetRow.setPadding(0, NativeUi.dp(ctx, 6), 0, NativeUi.dp(ctx, 10));

        Spinner protoSpinner = new Spinner(ctx);
        String[] protoLabels = new String[CloudAiClient.Protocol.values().length];
        int selectedProtoIdx = 0;
        for (int i = 0; i < CloudAiClient.Protocol.values().length; i++) {
            protoLabels[i] = CloudAiClient.Protocol.values()[i].label;
            if (CloudAiClient.Protocol.values()[i] == current.protocol) selectedProtoIdx = i;
        }
        protoSpinner.setAdapter(new ArrayAdapter<>(ctx, android.R.layout.simple_spinner_dropdown_item, protoLabels));
        protoSpinner.setSelection(selectedProtoIdx);

        EditText urlInput = new EditText(ctx);
        urlInput.setHint("https://api.openai.com/v1");
        urlInput.setText(current.baseUrl);
        urlInput.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_URI);

        EditText modelInput = new EditText(ctx);
        modelInput.setHint("gpt-4o-mini");
        modelInput.setText(current.model);

        EditText keyInput = new EditText(ctx);
        keyInput.setHint("API Key（本机 Ollama 可留空）");
        keyInput.setText(current.apiKey);
        keyInput.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);

        TextView statusTv = NativeUi.muted(ctx, theme, "", 12);
        statusTv.setPadding(0, NativeUi.dp(ctx, 8), 0, 0);

        Button customBtn = NativeUi.pillButton(ctx, theme, "完全自定义", true, () -> {
            enableBox.setChecked(true);
            urlInput.setText("");
            modelInput.setText("");
            keyInput.setText("");
            statusTv.setText("已切换自定义模式并清空原 API Key：请自选协议并输入终结点 URL 与模型名。");
        });
        presetRow.addView(customBtn);

        for (CloudAiClient.Preset preset : CloudAiClient.PRESETS) {
            Button btn = NativeUi.pillButton(ctx, theme, preset.name, false, () -> {
                String oldHost = CloudAiClient.extractHost(urlInput.getText().toString());
                String newHost = CloudAiClient.extractHost(preset.baseUrl);
                boolean hostChanged = oldHost.isEmpty() || !oldHost.equals(newHost);
                enableBox.setChecked(true);
                protoSpinner.setSelection(preset.protocol.ordinal());
                urlInput.setText(preset.baseUrl);
                modelInput.setText(preset.model);
                if (hostChanged) {
                    keyInput.setText("");
                    statusTv.setText("已切换至 " + preset.name + " 并自动清空原 API Key，请填入对应密钥后再测试或保存。");
                } else {
                    statusTv.setText("已填入 " + preset.name + " 预设，补充 API Key 后即可保存或测试。");
                }
            });
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(ctx, 36));
            lp.leftMargin = NativeUi.dp(ctx, 6);
            btn.setLayoutParams(lp);
            presetRow.addView(btn);
        }
        presetScroll.addView(presetRow);
        box.addView(presetScroll);

        box.addView(NativeUi.muted(ctx, theme, "AI 接口协议", 12));
        box.addView(protoSpinner);
        box.addView(NativeUi.muted(ctx, theme, "自定义终结点 URL", 12));
        box.addView(urlInput);
        box.addView(NativeUi.muted(ctx, theme, "模型名称 / 部署名", 12));
        box.addView(modelInput);
        box.addView(NativeUi.muted(ctx, theme, "API Key", 12));
        box.addView(keyInput);

        Button testBtn = NativeUi.pillButton(ctx, theme, "测试连接", false, () -> {
            CloudAiClient.Config candidate = new CloudAiClient.Config(
                    true,
                    CloudAiClient.Protocol.values()[protoSpinner.getSelectedItemPosition()],
                    urlInput.getText().toString(),
                    modelInput.getText().toString(),
                    keyInput.getText().toString()
            );
            statusTv.setText("正在测试终结点连接…");
            EXECUTOR.execute(() -> {
                try {
                    CloudAiClient.Reply reply = client.testConnection(candidate);
                    MAIN.post(() -> statusTv.setText("连接成功 · " + reply.model + " · " + reply.elapsedMs + " ms"));
                } catch (Exception e) {
                    MAIN.post(() -> statusTv.setText("测试失败：" + e.getMessage()));
                }
            });
        });
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, NativeUi.dp(ctx, 40));
        tlp.topMargin = NativeUi.dp(ctx, 8);
        testBtn.setLayoutParams(tlp);
        box.addView(testBtn);
        box.addView(statusTv);

        scroll.addView(box);

        WorkspaceLock.trackDialog(ctx, new AlertDialog.Builder(ctx)
                .setTitle("自定义云端 AI 终结点")
                .setView(scroll)
                .setPositiveButton("保存", (dialog, which) -> {
                    CloudAiClient.Config next = new CloudAiClient.Config(
                            enableBox.isChecked(),
                            CloudAiClient.Protocol.values()[protoSpinner.getSelectedItemPosition()],
                            urlInput.getText().toString(),
                            modelInput.getText().toString(),
                            keyInput.getText().toString()
                    );
                    try {
                        client.saveConfig(next);
                        if (onSaved != null) onSaved.run();
                    } catch (Exception err) {
                        Toast.makeText(ctx, "保存失败：" + err.getMessage(), Toast.LENGTH_LONG).show();
                    }
                })
                .setNeutralButton("清除密钥", (dialog, which) -> {
                    client.clearConfig();
                    if (onSaved != null) onSaved.run();
                })
                .setNegativeButton("取消", null)
                .show());
    }

    static void showChatDialog(Context ctx, NativeTheme theme, CloudAiClient client,
                               LocalAiBridge localAi, ListeningModels.Report report) {
        CloudAiClient.Config cfg = client.loadConfig();
        List<CloudAiClient.ChatMessage> history = new ArrayList<>();

        LinearLayout root = new LinearLayout(ctx);
        root.setOrientation(LinearLayout.VERTICAL);
        int pad = NativeUi.dp(ctx, 16);
        root.setPadding(pad, NativeUi.dp(ctx, 12), pad, NativeUi.dp(ctx, 12));

        TextView modeHint = NativeUi.muted(
                ctx,
                theme,
                cfg.isReady()
                        ? "当前使用自定义云端 AI：" + cfg.protocol.label + " · " + cfg.model
                        : "未配置云端终结点，当前由本机离线问答引擎回答（可在报告页配置云端 AI）",
                12
        );
        modeHint.setPadding(0, 0, 0, NativeUi.dp(ctx, 8));
        root.addView(modeHint);

        ScrollView chatScroll = new ScrollView(ctx);
        chatScroll.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, NativeUi.dp(ctx, 280)));
        LinearLayout msgList = new LinearLayout(ctx);
        msgList.setOrientation(LinearLayout.VERTICAL);
        chatScroll.addView(msgList);

        EditText input = new EditText(ctx);
        input.setHint("针对这份聆听报告继续提问…");

        TextAction ask = (question) -> {
            String q = question == null ? "" : question.trim();
            if (q.isEmpty()) return;
            input.setText("");
            history.add(new CloudAiClient.ChatMessage("user", q, "你"));
            appendBubble(ctx, theme, msgList, true, "你", q);
            TextView loadingTv = appendBubble(ctx, theme, msgList, false, cfg.isReady() ? cfg.model : "本机 AI", "正在思考…");
            chatScroll.post(() -> chatScroll.fullScroll(ScrollView.FOCUS_DOWN));

            EXECUTOR.execute(() -> {
                try {
                    if (cfg.isReady()) {
                        CloudAiClient.Reply reply = client.chat(cfg, report, new ArrayList<>(history));
                        history.add(new CloudAiClient.ChatMessage("assistant", reply.text, reply.model));
                        MAIN.post(() -> {
                            loadingTv.setText(reply.text);
                            chatScroll.post(() -> chatScroll.fullScroll(ScrollView.FOCUS_DOWN));
                        });
                    } else {
                        String offline = localAi.answerQuestion(report, q)
                                + "\n\n提示：在报告页点击「配置云端 AI」填入自定义终结点即可体验完整多轮大模型对话。";
                        history.add(new CloudAiClient.ChatMessage("assistant", offline, "本机离线"));
                        MAIN.post(() -> {
                            loadingTv.setText(offline);
                            chatScroll.post(() -> chatScroll.fullScroll(ScrollView.FOCUS_DOWN));
                        });
                    }
                } catch (Exception e) {
                    MAIN.post(() -> loadingTv.setText("请求失败：" + e.getMessage()));
                }
            });
        };

        // 快捷问题胶囊行
        HorizontalScrollView quickScroll = new HorizontalScrollView(ctx);
        LinearLayout quickRow = new LinearLayout(ctx);
        quickRow.setOrientation(LinearLayout.HORIZONTAL);
        String[] quickPrompts = new String[] {
                "我的听力安全吗？", "如何改善夜间佩戴习惯？", "给我一份护耳计划"
        };
        for (int i = 0; i < quickPrompts.length; i++) {
            final String q = quickPrompts[i];
            Button qBtn = NativeUi.pillButton(ctx, theme, q, false, () -> ask.run(q));
            LinearLayout.LayoutParams qlp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(ctx, 34));
            if (i > 0) qlp.leftMargin = NativeUi.dp(ctx, 6);
            qBtn.setLayoutParams(qlp);
            quickRow.addView(qBtn);
        }
        quickScroll.addView(quickRow);
        quickScroll.setPadding(0, 0, 0, NativeUi.dp(ctx, 8));
        root.addView(quickScroll);
        root.addView(chatScroll);

        LinearLayout inputRow = new LinearLayout(ctx);
        inputRow.setOrientation(LinearLayout.HORIZONTAL);
        inputRow.setPadding(0, NativeUi.dp(ctx, 8), 0, 0);
        input.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        Button sendBtn = NativeUi.pillButton(ctx, theme, "发送", true, () -> ask.run(input.getText().toString()));
        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(ctx, 40));
        slp.leftMargin = NativeUi.dp(ctx, 8);
        sendBtn.setLayoutParams(slp);
        inputRow.addView(input);
        inputRow.addView(sendBtn);
        root.addView(inputRow);

        WorkspaceLock.trackDialog(ctx, new AlertDialog.Builder(ctx)
                .setTitle("对话式聆听分析")
                .setView(root)
                .setNegativeButton("关闭", null)
                .show());
    }

    private static TextView appendBubble(Context ctx, NativeTheme theme, LinearLayout container,
                                         boolean isUser, String meta, String text) {
        LinearLayout bubble = new LinearLayout(ctx);
        bubble.setOrientation(LinearLayout.VERTICAL);
        GradientDrawable bg = new GradientDrawable();
        bg.setCornerRadius(NativeUi.dp(ctx, 14));
        int userTint = Color.argb(46, Color.red(theme.accent), Color.green(theme.accent), Color.blue(theme.accent));
        bg.setColor(isUser ? userTint : theme.surfaceStrong);
        bubble.setBackground(bg);
        int p = NativeUi.dp(ctx, 10);
        bubble.setPadding(p, p, p, p);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.bottomMargin = NativeUi.dp(ctx, 8);
        bubble.setLayoutParams(lp);

        TextView metaTv = NativeUi.muted(ctx, theme, meta, 11);
        TextView bodyTv = NativeUi.muted(ctx, theme, text, 13);
        bodyTv.setTextColor(theme.text);
        bodyTv.setPadding(0, NativeUi.dp(ctx, 3), 0, 0);
        bubble.addView(metaTv);
        bubble.addView(bodyTv);
        container.addView(bubble);
        return bodyTv;
    }
}
