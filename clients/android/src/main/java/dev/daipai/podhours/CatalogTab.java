package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Handler;
import android.os.Looper;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.HorizontalScrollView;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.RejectedExecutionException;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * 原生「设备目录」标签页：使用 RecyclerView 承载 1,777 款音频设备（120Hz 高刷丝滑滚动），
 * 支持关键词检索、19 分类筛选、仅看收藏与透明实物图详情弹窗。
 */
final class CatalogTab {
    private final Activity activity;
    private final NativeTheme theme;
    private final CatalogRepository repo;
    private final ExecutorService loader = Executors.newSingleThreadExecutor();
    private final Handler mainHandler = new Handler(Looper.getMainLooper());
    private final AtomicInteger filterSeq = new AtomicInteger(0);
    private volatile boolean released;
    private Runnable pendingSearch;

    private List<CatalogRepository.Device> allDevices = new ArrayList<>();
    private final List<CatalogRepository.Device> visible = new ArrayList<>();
    private final List<CatalogRepository.Device> compareQueue = new ArrayList<>();
    private Set<String> favs;
    private Set<String> cabinetSet;
    private String query = "";
    private String selectedCat = "all";
    private boolean onlyFav;
    private boolean onlyCabinet;
    private TextView countTv;
    private Button compareBtn;
    private DeviceAdapter adapter;

    CatalogTab(Activity activity, NativeTheme theme, CatalogRepository repo) {
        this.activity = activity;
        this.theme = theme;
        this.repo = repo;
        this.favs = repo.favorites();
        this.cabinetSet = repo.cabinetNames();
    }

    View build() {
        LinearLayout root = new LinearLayout(activity);
        root.setOrientation(LinearLayout.VERTICAL);
        int pad = NativeUi.dp(activity, 16);
        root.setPadding(pad, NativeUi.dp(activity, 12), pad, NativeUi.dp(activity, 8));

        // 顶部筛选卡
        LinearLayout filterCard = NativeUi.card(activity, theme);
        EditText search = new EditText(activity);
        search.setHint("搜索 1,777 款型号、品牌或编号（如 AirPods / XM6）");
        search.setTextColor(theme.text);
        search.setHintTextColor(theme.muted);
        search.setSingleLine(true);
        search.setTextSize(14);
        GradientDrawable inputBg = new GradientDrawable();
        inputBg.setColor(theme.surfaceStrong);
        inputBg.setCornerRadius(NativeUi.dp(activity, 14));
        inputBg.setStroke(NativeUi.dp(activity, 1), theme.stroke);
        search.setBackground(inputBg);
        int ip = NativeUi.dp(activity, 12);
        search.setPadding(ip, ip, ip, ip);
        search.addTextChangedListener(new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int a, int b, int c) { }
            @Override public void onTextChanged(CharSequence s, int a, int b, int c) {
                query = s == null ? "" : s.toString().trim().toLowerCase(Locale.ROOT);
                if (pendingSearch != null) mainHandler.removeCallbacks(pendingSearch);
                pendingSearch = CatalogTab.this::applyFilter;
                mainHandler.postDelayed(pendingSearch, 120);
            }
            @Override public void afterTextChanged(Editable s) { }
        });
        filterCard.addView(search);

        HorizontalScrollView catScroll = new HorizontalScrollView(activity);
        catScroll.setHorizontalScrollBarEnabled(false);
        LinearLayout catRow = new LinearLayout(activity);
        catRow.setOrientation(LinearLayout.HORIZONTAL);
        catRow.setPadding(0, NativeUi.dp(activity, 10), 0, NativeUi.dp(activity, 8));
        for (Map.Entry<String, String> e : CatalogRepository.CATEGORIES.entrySet()) {
            String key = e.getKey();
            Button pill = NativeUi.pillButton(activity, theme, e.getValue(), key.equals(selectedCat), () -> {
                selectedCat = key;
                for (int i = 0; i < catRow.getChildCount(); i++) {
                    Button b = (Button) catRow.getChildAt(i);
                    boolean active = key.equals(b.getTag());
                    b.setTextColor(active ? theme.accentInk : theme.text);
                    b.setBackground(NativeTheme.pillDrawable(activity, active ? theme.accent : theme.surfaceStrong,
                            active ? Color.TRANSPARENT : theme.stroke));
                }
                applyFilter();
            });
            pill.setTag(key);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(activity, 34));
            lp.rightMargin = NativeUi.dp(activity, 6);
            pill.setLayoutParams(lp);
            catRow.addView(pill);
        }
        catScroll.addView(catRow);
        filterCard.addView(catScroll);

        LinearLayout metaRow = new LinearLayout(activity);
        metaRow.setOrientation(LinearLayout.HORIZONTAL);
        metaRow.setGravity(Gravity.CENTER_VERTICAL);
        countTv = NativeUi.muted(activity, theme, "正在加载设备目录…", 12);
        countTv.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        Button favToggle = NativeUi.pillButton(activity, theme, onlyFav ? "★ 仅看收藏" : "☆ 仅看收藏", onlyFav, () -> { });
        favToggle.setOnClickListener(v -> {
            onlyFav = !onlyFav;
            favToggle.setText(onlyFav ? "★ 仅看收藏" : "☆ 仅看收藏");
            favToggle.setTextColor(onlyFav ? theme.accentInk : theme.text);
            favToggle.setBackground(NativeTheme.pillDrawable(activity, onlyFav ? theme.accent : theme.surfaceStrong,
                    onlyFav ? Color.TRANSPARENT : theme.stroke));
            applyFilter();
        });
        favToggle.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, NativeUi.dp(activity, 34)));
        metaRow.addView(countTv);
        metaRow.addView(favToggle);
        filterCard.addView(metaRow);

        // 趣味工具行：只看耳机柜 + 🎲 今天戴哪副 + 多设备横评
        LinearLayout funRow = new LinearLayout(activity);
        funRow.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams flp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        flp.topMargin = NativeUi.dp(activity, 8);
        funRow.setLayoutParams(flp);

        Button cabToggle = NativeUi.pillButton(activity, theme, "只看耳机柜", onlyCabinet, () -> {});
        cabToggle.setOnClickListener(v -> {
            onlyCabinet = !onlyCabinet;
            cabToggle.setTextColor(onlyCabinet ? theme.accentInk : theme.text);
            cabToggle.setBackground(NativeTheme.pillDrawable(activity, onlyCabinet ? theme.accent : theme.surfaceStrong,
                    onlyCabinet ? Color.TRANSPARENT : theme.stroke));
            applyFilter();
        });
        Button rouletteBtn = NativeUi.pillButton(activity, theme, "🎲 今天戴哪副", false, () ->
                CatalogFunDialogs.showRouletteDialog(activity, theme, repo, allDevices, favs, this::showDetail));
        compareBtn = NativeUi.pillButton(activity, theme, "横评 (0/3)", false, () ->
                CatalogFunDialogs.showCompareDialog(activity, theme, repo, compareQueue, () -> {
                    compareQueue.clear();
                    updateCompareButton();
                }));

        LinearLayout.LayoutParams cLp1 = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 34), 1f);
        LinearLayout.LayoutParams cLp2 = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 34), 1.15f);
        cLp2.leftMargin = NativeUi.dp(activity, 6);
        LinearLayout.LayoutParams cLp3 = new LinearLayout.LayoutParams(0, NativeUi.dp(activity, 34), 0.95f);
        cLp3.leftMargin = NativeUi.dp(activity, 6);
        cabToggle.setLayoutParams(cLp1);
        rouletteBtn.setLayoutParams(cLp2);
        compareBtn.setLayoutParams(cLp3);
        funRow.addView(cabToggle);
        funRow.addView(rouletteBtn);
        funRow.addView(compareBtn);
        filterCard.addView(funRow);
        root.addView(filterCard);

        // 高帧率 RecyclerView 列表
        RecyclerView rv = new RecyclerView(activity);
        rv.setLayoutManager(new LinearLayoutManager(activity));
        rv.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        adapter = new DeviceAdapter();
        rv.setAdapter(adapter);
        root.addView(rv);

        try {
            loader.execute(() -> {
                List<CatalogRepository.Device> loaded = repo.loadAll();
                activity.runOnUiThread(() -> {
                    if (released || activity.isFinishing() || activity.isDestroyed()) return;
                    allDevices = loaded;
                    applyFilter();
                });
            });
        } catch (RejectedExecutionException ignored) { }
        return root;
    }

    void release() {
        released = true;
        filterSeq.incrementAndGet();
        mainHandler.removeCallbacksAndMessages(null);
        loader.shutdownNow();
    }

    private void applyFilter() {
        if (released || loader.isShutdown()) return;
        final int seq = filterSeq.incrementAndGet();
        final String q = query;
        final String cat = selectedCat;
        final boolean favOnly = onlyFav;
        final boolean cabOnly = onlyCabinet;
        final Set<String> favSnap = favs;
        final Set<String> cabSnap = cabinetSet;
        final List<CatalogRepository.Device> src = allDevices;
        // 1,777 款设备筛选放后台线程执行，保持 120Hz 高刷 UI 线程零阻塞
        try {
            loader.execute(() -> {
                List<CatalogRepository.Device> next = new ArrayList<>();
                for (CatalogRepository.Device d : src) {
                    if (released) return;
                    if (!"all".equals(cat) && !cat.equals(d.categoryKey)) continue;
                    if (favOnly && !favSnap.contains(d.name)) continue;
                    if (cabOnly && !cabSnap.contains(d.name)) continue;
                    if (!q.isEmpty() && !d.searchHaystack.contains(q)) continue;
                    next.add(d);
                }
                mainHandler.post(() -> {
                    if (released || seq != filterSeq.get() || activity.isFinishing() || activity.isDestroyed()) return;
                    visible.clear();
                    visible.addAll(next);
                    if (countTv != null) countTv.setText("匹配 " + visible.size() + " / " + src.size() + " 款设备");
                    if (adapter != null) adapter.notifyDataSetChanged();
                });
            });
        } catch (RejectedExecutionException ignored) { }
    }

    private void showDetail(CatalogRepository.Device d) {
        ScrollView scroll = new ScrollView(activity);
        LinearLayout box = new LinearLayout(activity);
        box.setOrientation(LinearLayout.VERTICAL);
        int p = NativeUi.dp(activity, 18);
        box.setPadding(p, p, p, p);
        box.setBackgroundColor(theme.background);

        Bitmap photo = repo.loadPhoto(d.photoFile);
        if (photo != null) {
            ImageView iv = new ImageView(activity);
            iv.setImageBitmap(photo);
            iv.setScaleType(ImageView.ScaleType.FIT_CENTER);
            LinearLayout.LayoutParams ilp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, NativeUi.dp(activity, 160));
            ilp.bottomMargin = NativeUi.dp(activity, 12);
            iv.setLayoutParams(ilp);
            box.addView(iv);
        }
        box.addView(NativeUi.heading(activity, theme, d.name, 18));
        String meta = d.brand + " · " + d.categoryLabel + (d.release.isEmpty() ? "" : " · " + d.release);
        TextView mTv = NativeUi.muted(activity, theme, meta, 13);
        mTv.setPadding(0, NativeUi.dp(activity, 4), 0, NativeUi.dp(activity, 8));
        box.addView(mTv);
        if (!d.aliases.isEmpty()) {
            TextView al = NativeUi.muted(activity, theme, "型号标识：" + d.aliases, 12);
            al.setTextColor(theme.accent);
            al.setPadding(0, 0, 0, NativeUi.dp(activity, 8));
            box.addView(al);
        }
        box.addView(NativeUi.muted(activity, theme,
                d.summaryZh.isEmpty() ? "已收录于 PodHours 全品牌音频设备目录，可用于健康报告设备识别与对比。" : d.summaryZh, 14));
        box.addView(CatalogFunDialogs.buildCabinetEditor(activity, theme, repo, d, () -> {
            cabinetSet = repo.cabinetNames();
            applyFilter();
        }));
        scroll.addView(box);

        boolean isFav = favs.contains(d.name);
        boolean inCompare = isInCompare(d.name);
        WorkspaceLock.trackDialog(activity, new AlertDialog.Builder(activity)
                .setView(scroll)
                .setNegativeButton(inCompare ? "移出横评" : "＋ 加入横评", (dlg, w) -> toggleCompare(d))
                .setNeutralButton(isFav ? "取消收藏" : "收藏设备", (dlg, w) -> {
                    repo.toggleFavorite(d.name);
                    favs = repo.favorites();
                    applyFilter();
                })
                .setPositiveButton("关闭", null)
                .show());
    }

    private boolean isInCompare(String name) {
        for (CatalogRepository.Device item : compareQueue) {
            if (item.name.equals(name)) return true;
        }
        return false;
    }

    private void toggleCompare(CatalogRepository.Device d) {
        for (int i = 0; i < compareQueue.size(); i++) {
            if (compareQueue.get(i).name.equals(d.name)) {
                compareQueue.remove(i);
                updateCompareButton();
                return;
            }
        }
        if (compareQueue.size() >= 3) compareQueue.remove(0);
        compareQueue.add(d);
        updateCompareButton();
    }

    private void updateCompareButton() {
        if (compareBtn == null) return;
        int n = compareQueue.size();
        compareBtn.setText("横评 (" + n + "/3)");
        boolean active = n >= 2;
        compareBtn.setTextColor(active ? theme.accentInk : theme.text);
        compareBtn.setBackground(NativeTheme.pillDrawable(activity, active ? theme.accent : theme.surfaceStrong,
                active ? Color.TRANSPARENT : theme.stroke));
    }

    private final class DeviceAdapter extends RecyclerView.Adapter<DeviceHolder> {
        @Override
        public DeviceHolder onCreateViewHolder(ViewGroup parent, int viewType) {
            LinearLayout row = new LinearLayout(activity);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setGravity(Gravity.CENTER_VERTICAL);
            row.setBackground(NativeTheme.cardDrawable(activity, theme, 16));
            int p = NativeUi.dp(activity, 14);
            row.setPadding(p, p, p, p);
            RecyclerView.LayoutParams lp = new RecyclerView.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = NativeUi.dp(activity, 8);
            row.setLayoutParams(lp);

            LinearLayout col = new LinearLayout(activity);
            col.setOrientation(LinearLayout.VERTICAL);
            col.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
            TextView title = NativeUi.heading(activity, theme, "", 15);
            TextView sub = NativeUi.muted(activity, theme, "", 12);
            col.addView(title);
            col.addView(sub);

            TextView star = new TextView(activity);
            star.setTextSize(19);
            star.setTextColor(theme.accent);
            star.setPadding(NativeUi.dp(activity, 10), 0, NativeUi.dp(activity, 4), 0);

            row.addView(col);
            row.addView(star);
            return new DeviceHolder(row, title, sub, star);
        }

        @Override
        public void onBindViewHolder(DeviceHolder h, int pos) {
            CatalogRepository.Device d = visible.get(pos);
            h.title.setText(d.name);
            h.sub.setText(d.brand + " · " + d.categoryLabel + (d.release.isEmpty() ? "" : " · " + d.release));
            h.star.setText(favs.contains(d.name) ? "★" : "☆");
            h.itemView.setOnClickListener(v -> showDetail(d));
            h.star.setOnClickListener(v -> {
                repo.toggleFavorite(d.name);
                favs = repo.favorites();
                applyFilter();
            });
        }

        @Override
        public int getItemCount() {
            return visible.size();
        }
    }

    private static final class DeviceHolder extends RecyclerView.ViewHolder {
        final TextView title;
        final TextView sub;
        final TextView star;

        DeviceHolder(View itemView, TextView title, TextView sub, TextView star) {
            super(itemView);
            this.title = title;
            this.sub = sub;
            this.star = star;
        }
    }
}
