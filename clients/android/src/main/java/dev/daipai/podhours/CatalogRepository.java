package dev.daipai.podhours;

import android.content.Context;
import android.content.SharedPreferences;
import android.content.res.AssetManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.util.LruCache;
import java.io.BufferedReader;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import org.json.JSONObject;

/**
 * 纯原生 1,777 款音频设备目录加载器：直接从打包进 APK 的共享设备文本与 53 张透明 WebP 图读取，零 WebView。
 */
final class CatalogRepository {
    static final class Device {
        final String brand;
        final String categoryKey;
        final String categoryLabel;
        final String name;
        final String aliases;
        final String release;
        final String summaryZh;
        final String photoFile;
        final String searchHaystack;

        Device(String brand, String catKey, String catLabel, String name, String aliases,
               String release, String summaryZh, String photoFile) {
            this.brand = brand;
            this.categoryKey = catKey;
            this.categoryLabel = catLabel;
            this.name = name;
            this.aliases = aliases;
            this.release = release;
            this.summaryZh = summaryZh;
            this.photoFile = photoFile;
            this.searchHaystack = (brand + " " + name + " " + catLabel + " " + aliases).toLowerCase(Locale.ROOT);
        }
    }

    static final Map<String, String> CATEGORIES = new LinkedHashMap<>();
    static {
        CATEGORIES.put("all", "全部分类");
        CATEGORIES.put("buds", "半入耳");
        CATEGORIES.put("inEar", "入耳式");
        CATEGORIES.put("overEar", "包耳式");
        CATEGORIES.put("onEar", "贴耳式");
        CATEGORIES.put("open", "开放式");
        CATEGORIES.put("bone", "骨传导");
        CATEGORIES.put("clip", "耳夹式");
        CATEGORIES.put("hook", "耳挂式");
        CATEGORIES.put("glasses", "智能音频眼镜");
        CATEGORIES.put("monitor", "监听耳机");
        CATEGORIES.put("gaming", "游戏耳机");
        CATEGORIES.put("car", "车载音响");
        CATEGORIES.put("speaker", "音箱");
        CATEGORIES.put("soundbar", "回音壁");
        CATEGORIES.put("receiver", "功放与接收器");
        CATEGORIES.put("television", "电视");
        CATEGORIES.put("hearingAid", "助听设备");
        CATEGORIES.put("digital", "数字音频");
        CATEGORIES.put("builtIn", "内置输出");
    }

    private static final String PREFS = "podhours_catalog_favs";
    private static final String KEY_FAVS = "favorite_names";
    private static final String KEY_CABINET = "cabinet_json";

    static final class CabinetEntry {
        final String tag;
        final String note;
        CabinetEntry(String tag, String note) {
            this.tag = tag == null ? "" : tag;
            this.note = note == null ? "" : note;
        }
    }

    private final Context context;
    private final List<Device> devices = new ArrayList<>(1850);
    private Set<String> cachedFavorites;
    private Map<String, CabinetEntry> cachedCabinet;
    // 受控内存 LruCache（上限 8 MB），缓存已解码的透明 WebP 实物图，翻阅设备详情瞬开无反复磁盘解码
    private final LruCache<String, Bitmap> photoCache = new LruCache<String, Bitmap>(
            (int) Math.min(8192L, Math.max(2048L, Runtime.getRuntime().maxMemory() / 16384L))) {
        @Override
        protected int sizeOf(String key, Bitmap value) {
            return Math.max(1, value.getByteCount() / 1024);
        }
    };
    private boolean loaded;

    CatalogRepository(Context context) {
        this.context = context.getApplicationContext();
    }

    synchronized List<Device> loadAll() {
        if (loaded) return devices;
        AssetManager am = context.getAssets();
        Map<String, String> aliasMap = readAliases(am);
        JSONObject specsRoot = readJson(am, "device-specs.json");
        JSONObject photosRoot = readJson(am, "device-photos.json");
        JSONObject modelsSpec = specsRoot != null ? specsRoot.optJSONObject("models") : null;
        JSONObject catSpec = specsRoot != null ? specsRoot.optJSONObject("categories") : null;
        JSONObject brandFormPhotos = specsRoot != null ? specsRoot.optJSONObject("brandFormPhotos") : null;

        Set<String> seen = new HashSet<>(2048);
        try (BufferedReader br = new BufferedReader(new InputStreamReader(am.open("headphone-models.txt"), StandardCharsets.UTF_8), 16384)) {
            String line;
            while ((line = br.readLine()) != null) {
                line = line.trim();
                if (line.isEmpty() || line.startsWith("#")) continue;
                int sep1 = line.indexOf('|');
                if (sep1 <= 0) continue;
                int sep2 = line.indexOf('|', sep1 + 1);
                if (sep2 <= sep1 + 1 || line.indexOf('|', sep2 + 1) >= 0) continue;
                String brand = line.substring(0, sep1).trim();
                String cat = line.substring(sep1 + 1, sep2).trim();
                String catLabel = CATEGORIES.get(cat);
                if (catLabel == null) continue;
                int start = sep2 + 1;
                int len = line.length();
                while (start <= len) {
                    int slash = line.indexOf('/', start);
                    int end = slash < 0 ? len : slash;
                    String name = line.substring(start, end).trim();
                    start = slash < 0 ? len + 1 : slash + 1;
                    if (name.isEmpty() || !seen.add(brand + "|" + cat + "|" + name)) continue;
                    JSONObject spec = modelsSpec != null ? modelsSpec.optJSONObject(name) : null;
                    String release = spec != null ? spec.optString("release", "") : "";
                    String zh = spec != null ? spec.optString("zh", "") : "";
                    String photo = resolvePhoto(brand, cat, name, photosRoot, brandFormPhotos, catSpec);
                    String alias = aliasMap.get(name);
                    devices.add(new Device(brand, cat, catLabel, name, alias != null ? alias : "", release, zh, photo));
                }
            }
        } catch (Exception ignored) { }

        Collections.sort(devices, (a, b) -> {
            int c = a.brand.compareToIgnoreCase(b.brand);
            return c != 0 ? c : a.name.compareToIgnoreCase(b.name);
        });
        loaded = true;
        return devices;
    }

    private String resolvePhoto(String brand, String cat, String name, JSONObject photos,
                                JSONObject brandForm, JSONObject catSpec) {
        if (photos != null && photos.optJSONObject(name) != null) {
            String f = photos.optJSONObject(name).optString("file", "");
            if (!f.isEmpty()) return f;
        }
        if (brandForm != null) {
            String bf = brandForm.optString(brand + "|" + cat, "");
            if (!bf.isEmpty()) return bf;
        }
        if (catSpec != null && catSpec.optJSONObject(cat) != null) {
            return catSpec.optJSONObject(cat).optString("defaultPhoto", "");
        }
        return "";
    }

    Bitmap loadPhoto(String photoFile) {
        if (photoFile == null || photoFile.isEmpty()) return null;
        Bitmap cached = photoCache.get(photoFile);
        if (cached != null && !cached.isRecycled()) return cached;
        try (InputStream in = context.getAssets().open("device-photos/" + photoFile)) {
            BitmapFactory.Options opts = new BitmapFactory.Options();
            opts.inPreferredConfig = Bitmap.Config.ARGB_8888;
            Bitmap bmp = BitmapFactory.decodeStream(in, null, opts);
            if (bmp != null) photoCache.put(photoFile, bmp);
            return bmp;
        } catch (Exception ignored) {
            return null;
        }
    }

    synchronized Set<String> favorites() {
        if (cachedFavorites == null) {
            SharedPreferences sp = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
            cachedFavorites = new HashSet<>(sp.getStringSet(KEY_FAVS, Collections.emptySet()));
        }
        return new HashSet<>(cachedFavorites);
    }

    synchronized boolean toggleFavorite(String name) {
        if (cachedFavorites == null) favorites();
        boolean added = !cachedFavorites.remove(name);
        if (added) cachedFavorites.add(name);
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putStringSet(KEY_FAVS, new HashSet<>(cachedFavorites)).apply();
        return added;
    }

    synchronized Map<String, CabinetEntry> cabinetAll() {
        if (cachedCabinet != null) return cachedCabinet;
        Map<String, CabinetEntry> map = new HashMap<>();
        String raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_CABINET, "");
        if (raw != null && !raw.isEmpty()) {
            try {
                JSONObject obj = new JSONObject(raw);
                java.util.Iterator<String> it = obj.keys();
                while (it.hasNext()) {
                    String k = it.next();
                    JSONObject item = obj.optJSONObject(k);
                    if (item != null) {
                        map.put(k, new CabinetEntry(item.optString("tag", ""), item.optString("note", "")));
                    }
                }
            } catch (Exception ignored) { }
        }
        cachedCabinet = map;
        return cachedCabinet;
    }

    Set<String> cabinetNames() {
        return new HashSet<>(cabinetAll().keySet());
    }

    CabinetEntry cabinetEntry(String name) {
        CabinetEntry e = cabinetAll().get(name);
        return e != null ? e : new CabinetEntry("", "");
    }

    synchronized void saveCabinetEntry(String name, String tag, String note) {
        Map<String, CabinetEntry> all = cabinetAll();
        String cleanTag = tag == null ? "" : tag.trim();
        String cleanNote = note == null ? "" : note.trim();
        if (cleanTag.isEmpty() && cleanNote.isEmpty()) {
            all.remove(name);
        } else {
            all.put(name, new CabinetEntry(cleanTag, cleanNote));
        }
        try {
            JSONObject root = new JSONObject();
            for (Map.Entry<String, CabinetEntry> entry : all.entrySet()) {
                JSONObject item = new JSONObject();
                item.put("tag", entry.getValue().tag);
                item.put("note", entry.getValue().note);
                root.put(entry.getKey(), item);
            }
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                    .putString(KEY_CABINET, root.toString()).apply();
        } catch (Exception ignored) { }
    }

    private static Map<String, String> readAliases(AssetManager am) {
        Map<String, String> map = new HashMap<>();
        try (BufferedReader br = new BufferedReader(new InputStreamReader(am.open("headphone-aliases.txt"), StandardCharsets.UTF_8))) {
            String line;
            while ((line = br.readLine()) != null) {
                line = line.trim();
                int idx = line.indexOf('|');
                if (idx > 0 && !line.startsWith("#")) {
                    map.put(line.substring(0, idx).trim(), line.substring(idx + 1).trim());
                }
            }
        } catch (Exception ignored) { }
        return map;
    }

    private static JSONObject readJson(AssetManager am, String asset) {
        try (InputStream in = am.open(asset)) {
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[8192];
            int r;
            while ((r = in.read(buf)) > 0) out.write(buf, 0, r);
            return new JSONObject(new String(out.toByteArray(), StandardCharsets.UTF_8));
        } catch (Exception ignored) {
            return null;
        }
    }
}
