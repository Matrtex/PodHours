package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.HorizontalScrollView;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Random;
import java.util.Set;

/**
 * Android 原生设备目录趣味玩法模块（与 Web 端 catalog-lab.js 1:1 同步）：
 * 1) 🎲「今天戴哪副」轮盘抽签（数据源 + 6 大场景 + 16 步减速翻牌揭晓）
 * 2) 多设备参数横评（最多 3 款并排对比）
 * 3) 「我的耳机柜」状态标签与备注编辑面板
 */
final class CatalogFunDialogs {
    private static final String[][] CABINET_TAGS = {
            { "", "未归档" },
            { "active", "正在服役" },
            { "idle", "吃灰收藏" },
            { "wish", "梦想清单" }
    };

    private static final String[][] SCENES = {
            { "all", "不限场景" },
            { "commute", "通勤降噪" },
            { "focus", "专注办公" },
            { "sport", "运动户外" },
            { "sleep", "睡前轻听" },
            { "hifi", "居家 Hi-Fi" }
    };

    interface DeviceClick { void open(CatalogRepository.Device d); }

    private CatalogFunDialogs() {}

    static String tagLabel(String tagId) {
        for (String[] pair : CABINET_TAGS) {
            if (pair[0].equals(tagId)) return pair[1];
        }
        return "";
    }

    /** 🎲「今天戴哪副」耳机轮盘抽签弹窗。 */
    static void showRouletteDialog(Activity activity, NativeTheme theme, CatalogRepository repo,
                                   List<CatalogRepository.Device> allDevices, Set<String> favs,
                                   DeviceClick onInspect) {
        if (allDevices == null || allDevices.isEmpty()) {
            Toast.makeText(activity, "设备目录尚未加载完成", Toast.LENGTH_SHORT).show();
            return;
        }
        ScrollView scroll = new ScrollView(activity);
        LinearLayout body = new LinearLayout(activity);
        body.setOrientation(LinearLayout.VERTICAL);
        int pad = NativeUi.dp(activity, 18);
        body.setPadding(pad, pad, pad, pad);
        body.setBackgroundColor(theme.background);

        final boolean[] personalOnly = { false };
        final String[] sceneKey = { "all" };
        final CatalogRepository.Device[] picked = { null };
        final Handler handler = new Handler(Looper.getMainLooper());
        final boolean[] spinning = { false };

        // 范围切换
        LinearLayout scopeRow = new LinearLayout(activity);
        scopeRow.setOrientation(LinearLayout.HORIZONTAL);
        Button allBtn = NativeUi.pillButton(activity, theme, "全部设备目录", true, () -> {});
        Button favBtn = NativeUi.pillButton(activity, theme, "收藏与耳机柜", false, () -> {});
        LinearLayout.LayoutParams lp1 = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 36), 1f);
        LinearLayout.LayoutParams lp2 = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 36), 1f);
        lp2.leftMargin = NativeUi.dp(activity, 8);
        allBtn.setLayoutParams(lp1);
        favBtn.setLayoutParams(lp2);
        Runnable syncScope = () -> {
            styleToggle(activity, theme, allBtn, !personalOnly[0]);
            styleToggle(activity, theme, favBtn, personalOnly[0]);
        };
        allBtn.setOnClickListener(v -> { personalOnly[0] = false; syncScope.run(); });
        favBtn.setOnClickListener(v -> { personalOnly[0] = true; syncScope.run(); });
        scopeRow.addView(allBtn);
        scopeRow.addView(favBtn);
        body.addView(scopeRow);

        // 6 大使用场景胶囊栏
        HorizontalScrollView sceneScroll = new HorizontalScrollView(activity);
        sceneScroll.setHorizontalScrollBarEnabled(false);
        LinearLayout sceneRow = new LinearLayout(activity);
        sceneRow.setOrientation(LinearLayout.HORIZONTAL);
        sceneRow.setPadding(0, NativeUi.dp(activity, 10), 0, NativeUi.dp(activity, 10));
        final List<Button> sceneBtns = new ArrayList<>();
        for (String[] sc : SCENES) {
            Button sb = NativeUi.pillButton(activity, theme, sc[1], "all".equals(sc[0]), () -> {
                sceneKey[0] = sc[0];
                for (Button b : sceneBtns) styleToggle(activity, theme, b, sc[0].equals(b.getTag()));
            });
            sb.setTag(sc[0]);
            LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(activity, 34));
            slp.rightMargin = NativeUi.dp(activity, 6);
            sb.setLayoutParams(slp);
            sceneBtns.add(sb);
            sceneRow.addView(sb);
        }
        sceneScroll.addView(sceneRow);
        body.addView(sceneScroll);

        // 揭晓舞台卡片
        LinearLayout stage = NativeUi.card(activity, theme);
        stage.setGravity(Gravity.CENTER_HORIZONTAL);
        ImageView photoView = new ImageView(activity);
        photoView.setScaleType(ImageView.ScaleType.FIT_CENTER);
        photoView.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, NativeUi.dp(activity, 118)));
        TextView nameTv = NativeUi.heading(activity, theme, "准备就绪", 18);
        nameTv.setGravity(Gravity.CENTER);
        nameTv.setPadding(0, NativeUi.dp(activity, 8), 0, NativeUi.dp(activity, 4));
        TextView metaTv = NativeUi.muted(activity, theme, "选好范围与场景，转动抽签选一副今日佩戴的设备", 13);
        metaTv.setGravity(Gravity.CENTER);
        stage.addView(photoView);
        stage.addView(nameTv);
        stage.addView(metaTv);
        body.addView(stage);

        Button inspectBtn = NativeUi.pillButton(activity, theme, "查看设备详情", false, () -> {});
        inspectBtn.setVisibility(android.view.View.GONE);
        LinearLayout.LayoutParams ilp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, NativeUi.dp(activity, 42));
        ilp.topMargin = NativeUi.dp(activity, 8);
        inspectBtn.setLayoutParams(ilp);

        Button spinBtn = NativeUi.pillButton(activity, theme, "🎲 转动轮盘抽签", true, () -> {
            if (spinning[0]) return;
            List<CatalogRepository.Device> pool = filterRoulettePool(allDevices, favs, repo.cabinetNames(), personalOnly[0], sceneKey[0]);
            if (pool.isEmpty()) pool = allDevices;
            spinning[0] = true;
            inspectBtn.setVisibility(android.view.View.GONE);
            Random rng = new Random();
            final List<CatalogRepository.Device> finalPool = pool;
            final int totalSteps = 16;
            final int[] step = { 0 };
            Runnable tick = new Runnable() {
                @Override public void run() {
                    if (activity.isFinishing()) return;
                    step[0]++;
                    CatalogRepository.Device d = finalPool.get(rng.nextInt(finalPool.size()));
                    picked[0] = d;
                    nameTv.setText(d.name);
                    metaTv.setText(d.brand + " · " + d.categoryLabel);
                    Bitmap bmp = repo.loadPhoto(d.photoFile);
                    photoView.setImageBitmap(bmp);
                    if (step[0] < totalSteps) {
                        handler.postDelayed(this, 55L + step[0] * 10L);
                    } else {
                        spinning[0] = false;
                        inspectBtn.setVisibility(android.view.View.VISIBLE);
                    }
                }
            };
            handler.post(tick);
        });
        body.addView(spinBtn);
        body.addView(inspectBtn);

        scroll.addView(body);
        AlertDialog dialog = WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                .setTitle("🎲 今天戴哪副")
                .setView(scroll)
                .setPositiveButton("关闭", null)
                .show());
        inspectBtn.setOnClickListener(v -> {
            if (picked[0] != null) {
                dialog.dismiss();
                onInspect.open(picked[0]);
            }
        });
        dialog.setOnDismissListener(d -> handler.removeCallbacksAndMessages(null));
    }

    /** 多设备参数横评弹窗（最多 3 款并排对比）。 */
    static void showCompareDialog(Activity activity, NativeTheme theme, CatalogRepository repo,
                                  List<CatalogRepository.Device> queue, Runnable onClear) {
        if (queue.size() < 2) {
            Toast.makeText(activity, "请在设备详情中至少加入 2 款设备开始横评（最多 3 款）", Toast.LENGTH_LONG).show();
            return;
        }
        HorizontalScrollView hScroll = new HorizontalScrollView(activity);
        LinearLayout row = new LinearLayout(activity);
        row.setOrientation(LinearLayout.HORIZONTAL);
        int pad = NativeUi.dp(activity, 14);
        row.setPadding(pad, pad, pad, pad);
        row.setBackgroundColor(theme.background);

        for (CatalogRepository.Device d : queue) {
            LinearLayout col = NativeUi.card(activity, theme);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(NativeUi.dp(activity, 220), ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.rightMargin = NativeUi.dp(activity, 10);
            col.setLayoutParams(lp);
            Bitmap bmp = repo.loadPhoto(d.photoFile);
            if (bmp != null) {
                ImageView iv = new ImageView(activity);
                iv.setImageBitmap(bmp);
                iv.setScaleType(ImageView.ScaleType.FIT_CENTER);
                iv.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, NativeUi.dp(activity, 90)));
                col.addView(iv);
            }
            col.addView(NativeUi.heading(activity, theme, d.name, 15));
            addSpecLine(activity, theme, col, "品牌", d.brand);
            addSpecLine(activity, theme, col, "分类", d.categoryLabel);
            addSpecLine(activity, theme, col, "发布定位", d.release.isEmpty() ? "—" : d.release);
            addSpecLine(activity, theme, col, "型号标识", d.aliases.isEmpty() ? "—" : d.aliases);
            addSpecLine(activity, theme, col, "简介", d.summaryZh.isEmpty() ? "已收录于 PodHours 音频设备目录" : d.summaryZh);
            row.addView(col);
        }
        hScroll.addView(row);

        WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                .setTitle("多设备参数横评（" + queue.size() + " 款）")
                .setView(hScroll)
                .setNeutralButton("清空对比栏", (dlg, w) -> onClear.run())
                .setPositiveButton("关闭", null)
                .show());
    }

    /** 构建设备详情弹窗里的「我的耳机柜」状态标签与备注编辑块。 */
    static LinearLayout buildCabinetEditor(Activity activity, NativeTheme theme, CatalogRepository repo,
                                           CatalogRepository.Device device, Runnable onChanged) {
        CatalogRepository.CabinetEntry current = repo.cabinetEntry(device.name);
        final String[] selectedTag = { current.tag };

        LinearLayout box = new LinearLayout(activity);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(0, NativeUi.dp(activity, 14), 0, NativeUi.dp(activity, 4));
        box.addView(NativeUi.heading(activity, theme, "我的耳机柜归档", 14));

        LinearLayout tagRow = new LinearLayout(activity);
        tagRow.setOrientation(LinearLayout.HORIZONTAL);
        tagRow.setPadding(0, NativeUi.dp(activity, 8), 0, NativeUi.dp(activity, 8));
        final List<Button> tagBtns = new ArrayList<>();

        EditText noteInput = new EditText(activity);
        noteInput.setHint("记录入手时间、耳套尺寸或听感备注…");
        noteInput.setText(current.note);
        noteInput.setTextColor(theme.text);
        noteInput.setHintTextColor(theme.muted);
        noteInput.setTextSize(13);

        for (int i = 0; i < CABINET_TAGS.length; i++) {
            String id = CABINET_TAGS[i][0];
            String label = CABINET_TAGS[i][1];
            Button tb = NativeUi.pillButton(activity, theme, label, id.equals(selectedTag[0]), () -> {
                selectedTag[0] = id;
                for (Button b : tagBtns) styleToggle(activity, theme, b, id.equals(b.getTag()));
                repo.saveCabinetEntry(device.name, selectedTag[0], noteInput.getText().toString());
                onChanged.run();
            });
            tb.setTag(id);
            tb.setTextSize(11);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 34), 1f);
            if (i > 0) lp.leftMargin = NativeUi.dp(activity, 4);
            tb.setLayoutParams(lp);
            tagBtns.add(tb);
            tagRow.addView(tb);
        }
        box.addView(tagRow);
        box.addView(noteInput);

        Button saveNoteBtn = NativeUi.pillButton(activity, theme, "保存耳机柜备注", false, () -> {
            repo.saveCabinetEntry(device.name, selectedTag[0], noteInput.getText().toString());
            Toast.makeText(activity, "已保存到我的耳机柜", Toast.LENGTH_SHORT).show();
            onChanged.run();
        });
        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(activity, 36));
        slp.topMargin = NativeUi.dp(activity, 6);
        saveNoteBtn.setLayoutParams(slp);
        box.addView(saveNoteBtn);
        return box;
    }

    private static List<CatalogRepository.Device> filterRoulettePool(
            List<CatalogRepository.Device> all, Set<String> favs, Set<String> cab, boolean personalOnly, String scene) {
        Set<String> personal = new HashSet<>(favs);
        personal.addAll(cab);
        Set<String> allowed = allowedCats(scene);
        List<CatalogRepository.Device> base = new ArrayList<>();
        for (CatalogRepository.Device d : all) {
            if (personalOnly && !personal.contains(d.name)) continue;
            base.add(d);
        }
        if (base.isEmpty()) base = all;
        if (allowed == null) return base;
        List<CatalogRepository.Device> scoped = new ArrayList<>();
        for (CatalogRepository.Device d : base) {
            if (allowed.contains(d.categoryKey)) scoped.add(d);
        }
        return scoped.isEmpty() ? base : scoped;
    }

    private static Set<String> allowedCats(String scene) {
        if ("commute".equals(scene)) return new HashSet<>(Arrays.asList("inEar", "buds", "overEar"));
        if ("focus".equals(scene)) return new HashSet<>(Arrays.asList("overEar", "monitor", "onEar"));
        if ("sport".equals(scene)) return new HashSet<>(Arrays.asList("bone", "clip", "hook", "open"));
        if ("sleep".equals(scene)) return new HashSet<>(Arrays.asList("buds", "inEar", "open"));
        if ("hifi".equals(scene)) return new HashSet<>(Arrays.asList("speaker", "soundbar", "receiver", "monitor", "overEar"));
        return null;
    }

    private static void addSpecLine(Activity activity, NativeTheme theme, LinearLayout parent, String k, String v) {
        TextView kt = NativeUi.muted(activity, theme, k, 11);
        kt.setPadding(0, NativeUi.dp(activity, 6), 0, 0);
        TextView vt = NativeUi.muted(activity, theme, v, 13);
        vt.setTextColor(theme.text);
        parent.addView(kt);
        parent.addView(vt);
    }

    private static void styleToggle(Activity activity, NativeTheme theme, Button b, boolean active) {
        b.setTextColor(active ? theme.accentInk : theme.text);
        b.setBackground(NativeTheme.pillDrawable(activity,
                active ? theme.accent : theme.surfaceStrong,
                active ? Color.TRANSPARENT : theme.stroke));
    }
}
