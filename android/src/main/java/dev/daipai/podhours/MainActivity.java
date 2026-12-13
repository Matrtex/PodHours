package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.graphics.Rect;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.GradientDrawable;
import android.media.AudioDeviceCallback;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.Window;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.webkit.PermissionRequest;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import androidx.core.content.ContextCompat;
import androidx.core.util.Consumer;
import androidx.webkit.WebViewAssetLoader;
import androidx.webkit.WebViewCompat;
import androidx.webkit.WebViewFeature;
import androidx.window.java.layout.WindowInfoTrackerCallbackAdapter;
import androidx.window.layout.DisplayFeature;
import androidx.window.layout.FoldingFeature;
import androidx.window.layout.WindowInfoTracker;
import androidx.window.layout.WindowLayoutInfo;
import java.io.ByteArrayInputStream;
import java.util.Collections;
import java.util.Map;
import org.json.JSONObject;

public final class MainActivity extends Activity {
    private static final String HOST = WebViewAssetLoader.DEFAULT_DOMAIN;
    private static final String START_PAGE = "https://" + HOST + "/assets/index.html";
    private static final int OPEN_HEALTH_FILE = 40;

    private FrameLayout shell;
    private FrameLayout panes;
    private FrameLayout reportPane;
    private ScrollView outputPane;
    private TextView outputSummary;
    private WebView reportView;
    private ReportFileSaver reportSaver;
    private AudioOutputBridge audioBridge;
    private PlaybackMeter playbackMeter;
    private HealthConnectBridge healthBridge;
    private LocalAiBridge localAiBridge;
    private WearReportSync wearSync;
    private WorkspaceLock workspaceLock;
    private AlertDialog publicOutputs;
    private AlertDialog changelogDialog;
    private volatile String activeWebTheme = "system";
    private volatile String activeWebScheme = "dark";
    private AudioManager audio;
    private ValueCallback<Uri[]> fileChooser;
    private FoldingFeature fold;
    private WindowInfoTrackerCallbackAdapter windowTracker;
    private final Consumer<WindowLayoutInfo> windowLayoutListener = this::windowLayoutChanged;
    private final AudioDeviceCallback audioDeviceListener = new AudioDeviceCallback() {
        @Override public void onAudioDevicesAdded(AudioDeviceInfo[] added) { refreshOutputs(true); }
        @Override public void onAudioDevicesRemoved(AudioDeviceInfo[] removed) { refreshOutputs(true); }
    };

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        audio = getSystemService(AudioManager.class);
        windowTracker = new WindowInfoTrackerCallbackAdapter(WindowInfoTracker.getOrCreate(this));

        shell = new FrameLayout(this);
        panes = new FrameLayout(this);
        shell.addView(panes, new FrameLayout.LayoutParams(-1, -1));
        shell.setOnApplyWindowInsetsListener((view, insets) -> {
            if (Build.VERSION.SDK_INT >= 30) {
                android.graphics.Insets safe = insets.getInsets(
                        WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
                view.setPadding(safe.left, safe.top, safe.right, safe.bottom);
                // 外层已经避开系统栏和键盘，只向 WebView 传递剩余边距。
                return insets.inset(safe);
            }
            view.setPadding(insets.getSystemWindowInsetLeft(), insets.getSystemWindowInsetTop(),
                    insets.getSystemWindowInsetRight(), insets.getSystemWindowInsetBottom());
            return insets.replaceSystemWindowInsets(0, 0, 0, 0);
        });

        reportView = new WebView(this);
        reportSaver = new ReportFileSaver(this);
        audioBridge = new AudioOutputBridge(this);
        playbackMeter = new PlaybackMeter(this, audio);
        healthBridge = new HealthConnectBridge(this);
        localAiBridge = new LocalAiBridge(this);
        wearSync = new WearReportSync(this);

        reportPane = new FrameLayout(this);
        reportPane.addView(reportView, new FrameLayout.LayoutParams(-1, -1));
        panes.addView(reportPane);

        outputSummary = outputText();
        outputPane = new ScrollView(this);
        outputPane.setPadding(dp(16), dp(16), dp(16), dp(16));
        outputPane.addView(outputSummary);
        outputPane.setVisibility(View.GONE);
        panes.addView(outputPane);
        panes.addOnLayoutChangeListener((view, l, t, r, b, oldL, oldT, oldR, oldB) -> {
            if (l != oldL || t != oldT || r != oldR || b != oldB) layoutPanes();
        });

        workspaceLock = new WorkspaceLock(this, shell, R.string.audio_outputs, this::showPublicOutputs, this::suspendWorkspace);
        setContentView(workspaceLock.view());
        configureReportView();
        if (state == null || reportView.restoreState(state) == null) reportView.loadUrl(START_PAGE);
    }

    private void configureReportView() {
        WebViewAssetLoader loader = new WebViewAssetLoader.Builder()
                .addPathHandler("/assets/", new WebViewAssetLoader.AssetsPathHandler(this))
                .build();
        WebSettings settings = reportView.getSettings();
        settings.setJavaScriptEnabled(true);
        settings.setDomStorageEnabled(true);
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);

        String origin = "https://" + HOST;
        reportSaver.install(reportView, origin);
        audioBridge.install(reportView, origin, () -> refreshOutputs(false));
        playbackMeter.install(reportView, origin, workspaceLock);
        healthBridge.install(reportView, origin, workspaceLock);
        localAiBridge.install(reportView, origin, workspaceLock);
        if (WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) {
            WebViewCompat.addWebMessageListener(reportView, "PodHoursWear", Collections.singleton(origin),
                    (web, message, source, mainFrame, reply) -> {
                        if (!mainFrame || !origin.equals(source.toString()) || workspaceLock.isLocked()) return;
                        wearSync.chooseWatch(WearSummary.read(message.getData()));
                    });
            WebViewCompat.addWebMessageListener(reportView, "PodHoursAppLock", Collections.singleton(origin),
                    (web, message, source, mainFrame, reply) -> {
                        if (mainFrame && origin.equals(source.toString()) && "settings".equals(message.getData())) {
                            workspaceLock.settings();
                        }
                    });
            WebViewCompat.addWebMessageListener(reportView, "PodHoursAppearance", Collections.singleton(origin),
                    (web, message, source, mainFrame, reply) -> {
                        if (!mainFrame || !origin.equals(source.toString())) return;
                        applyWebThemeChrome(message.getData());
                    });
        }

        reportView.setWebViewClient(new WebViewClient() {
            @Override
            public void onPageStarted(WebView view, String url, Bitmap favicon) {
                playbackMeter.clear();
            }

            @Override
            public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest request) {
                Uri uri = request.getUrl();
                if (isReportOrigin(uri)) {
                    String reqPath = uri.getPath();
                    if ("/".equals(reqPath) || "/import".equals(reqPath) || "/report".equals(reqPath)
                            || "/catalog".equals(reqPath) || "/tools".equals(reqPath) || "/leaderboard".equals(reqPath)) {
                        uri = Uri.parse(START_PAGE);
                    }
                    WebResourceResponse response = loader.shouldInterceptRequest(uri);
                    if (response != null) return response;
                }
                return new WebResourceResponse("text/plain", "UTF-8", 404, "Not Found",
                        Collections.emptyMap(), new ByteArrayInputStream(new byte[0]));
            }

            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                Uri uri = request.getUrl();
                if (isReportOrigin(uri)) return false;
                if (request.isForMainFrame() && "https".equals(uri.getScheme())) {
                    try {
                        startActivity(new Intent(Intent.ACTION_VIEW, uri));
                    } catch (ActivityNotFoundException ignored) {
                        // 设备没有可处理外部链接的浏览器。
                    }
                }
                return true;
            }
        });
        reportView.setWebChromeClient(new WebChromeClient() {
            @Override public void onPermissionRequest(PermissionRequest request) { request.deny(); }

            @Override
            public boolean onShowFileChooser(WebView view, ValueCallback<Uri[]> result, FileChooserParams params) {
                if (fileChooser != null) fileChooser.onReceiveValue(null);
                fileChooser = result;
                Intent picker = new Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .addCategory(Intent.CATEGORY_OPENABLE)
                        .setType("*/*")
                        .putExtra(Intent.EXTRA_MIME_TYPES, new String[]{
                                "application/zip", "application/x-zip-compressed",
                                "application/xml", "text/xml",
                                "application/json", "text/csv", "text/comma-separated-values", "text/plain"
                        });
                try {
                    startActivityForResult(picker, OPEN_HEALTH_FILE);
                } catch (ActivityNotFoundException error) {
                    fileChooser.onReceiveValue(null);
                    fileChooser = null;
                    Toast.makeText(MainActivity.this, R.string.open_file_error, Toast.LENGTH_LONG).show();
                }
                return true;
            }
        });
    }

    private static boolean isReportOrigin(Uri uri) {
        return "https".equals(uri.getScheme()) && HOST.equals(uri.getHost())
                && (uri.getPort() == -1 || uri.getPort() == 443) && uri.getUserInfo() == null;
    }

    @Override
    protected void onActivityResult(int request, int result, Intent data) {
        super.onActivityResult(request, result, data);
        if (workspaceLock.receiveCredential(request, result)) return;
        if (request == ReportFileSaver.REQUEST) {
            reportSaver.finish(result, data);
            return;
        }
        if (request != OPEN_HEALTH_FILE || fileChooser == null) return;
        Uri uri = result == RESULT_OK && data != null ? data.getData() : null;
        fileChooser.onReceiveValue(uri != null && "content".equals(uri.getScheme()) ? new Uri[]{uri} : null);
        fileChooser = null;
    }

    @Override
    protected void onSaveInstanceState(Bundle state) {
        super.onSaveInstanceState(state);
        reportView.saveState(state);
    }

    @Override
    protected void onStart() {
        super.onStart();
        windowTracker.addWindowLayoutInfoListener(this, ContextCompat.getMainExecutor(this), windowLayoutListener);
        if (audio != null) audio.registerAudioDeviceCallback(audioDeviceListener, null);
    }

    @Override
    protected void onResume() {
        super.onResume();
        workspaceLock.foreground();
        playbackMeter.setForeground(true);
        refreshOutputs(false);
    }

    @Override
    protected void onPause() {
        playbackMeter.setForeground(false);
        audioBridge.send(true);
        super.onPause();
    }

    @Override
    protected void onStop() {
        workspaceLock.background();
        suspendWorkspace();
        windowTracker.removeWindowLayoutInfoListener(windowLayoutListener);
        if (audio != null) audio.unregisterAudioDeviceCallback(audioDeviceListener);
        super.onStop();
    }

    @Override
    protected void onDestroy() {
        playbackMeter.clear();
        workspaceLock.close();
        if (fileChooser != null) fileChooser.onReceiveValue(null);
        reportPane.removeView(reportView);
        reportView.destroy();
        super.onDestroy();
    }

    private void windowLayoutChanged(WindowLayoutInfo info) {
        fold = null;
        for (DisplayFeature feature : info.getDisplayFeatures()) {
            if (feature instanceof FoldingFeature candidate && candidate.isSeparating()) {
                fold = candidate;
                break;
            }
        }
        layoutPanes();
    }

    private void layoutPanes() {
        int width = panes.getWidth();
        int height = panes.getHeight();
        if (width == 0 || height == 0) return;
        if (fold == null) {
            place(reportPane, 0, 0, width, height);
            outputPane.setVisibility(View.GONE);
            return;
        }
        int[] location = new int[2];
        panes.getLocationInWindow(location);
        Rect hinge = new Rect(fold.getBounds());
        hinge.offset(-location[0], -location[1]);
        // 双屏或折叠边界可能正好落在安全区外，只有两侧都可用时才拆分。
        if (fold.getOrientation() == FoldingFeature.Orientation.VERTICAL) {
            int left = Math.max(0, Math.min(width, hinge.left));
            int right = Math.max(0, Math.min(width, hinge.right));
            if (left >= dp(240) && width - right >= dp(240)) {
                boolean rtl = panes.getLayoutDirection() == View.LAYOUT_DIRECTION_RTL;
                place(rtl ? outputPane : reportPane, 0, 0, left, height);
                place(rtl ? reportPane : outputPane, right, 0, width - right, height);
                outputPane.setVisibility(View.VISIBLE);
            } else {
                if (left >= width - right) place(reportPane, 0, 0, left, height);
                else place(reportPane, right, 0, width - right, height);
                outputPane.setVisibility(View.GONE);
            }
        } else {
            int top = Math.max(0, Math.min(height, hinge.top));
            int bottom = Math.max(0, Math.min(height, hinge.bottom));
            if (top >= dp(180) && height - bottom >= dp(180)) {
                place(reportPane, 0, 0, width, top);
                place(outputPane, 0, bottom, width, height - bottom);
                outputPane.setVisibility(View.VISIBLE);
            } else {
                if (top >= height - bottom) place(reportPane, 0, 0, width, top);
                else place(reportPane, 0, bottom, width, height - bottom);
                outputPane.setVisibility(View.GONE);
            }
        }
    }

    private void place(View view, int left, int top, int width, int height) {
        FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(width, height, Gravity.TOP | Gravity.LEFT);
        params.leftMargin = left;
        params.topMargin = top;
        view.setLayoutParams(params);
    }

    private TextView outputText() {
        boolean dark = "dark".equals(activeWebScheme)
                || ("system".equals(activeWebTheme) && (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES);
        FestivalChrome chrome = FestivalChrome.resolve(activeWebTheme, dark);
        GradientDrawable card = new GradientDrawable();
        card.setCornerRadius(dp(20));
        card.setColor(chrome.surfaceFill);
        card.setStroke(dp(1), chrome.stroke);

        TextView label = new TextView(this);
        label.setTextSize(15);
        label.setLineSpacing(dp(4), 1f);
        label.setTextColor(chrome.textColor);
        label.setPadding(dp(20), dp(20), dp(20), dp(20));
        label.setBackground(card);
        return label;
    }

    private void refreshOutputs(boolean changed) {
        String result = audioBridge.update(new AudioOutputs(audio), changed);
        outputSummary.setText(result);
    }

    private void showPublicOutputs() {
        TextView content = outputText();
        content.setText(audioBridge.update(new AudioOutputs(audio), false));
        if (publicOutputs != null) publicOutputs.dismiss();
        publicOutputs = new AlertDialog.Builder(this)
                .setTitle(R.string.audio_outputs)
                .setView(content)
                .setNegativeButton(R.string.changelog_action, (dialog, which) -> showChangelog())
                .setNeutralButton(R.string.feedback_action, (dialog, which) -> openGitHubFeedback())
                .setPositiveButton(android.R.string.ok, null)
                .show();
    }

    private String installedVersionName() {
        try {
            String pkgVer = getPackageManager().getPackageInfo(getPackageName(), 0).versionName;
            if (pkgVer != null && !pkgVer.isEmpty()) return pkgVer;
        } catch (Exception ignored) {
            // 读取包版本异常时回退默认主版本号。
        }
        return "3.2.0";
    }

    // 弹出原生液态玻璃卡片样式的更新日志对话框，离线亦可查阅。
    private void showChangelog() {
        boolean dark = "dark".equals(activeWebScheme)
                || ("system".equals(activeWebTheme) && (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES);
        FestivalChrome chrome = FestivalChrome.resolve(activeWebTheme, dark);
        ScrollView scroll = new ScrollView(this);
        scroll.setPadding(dp(16), dp(8), dp(16), dp(8));
        LinearLayout container = new LinearLayout(this);
        container.setOrientation(LinearLayout.VERTICAL);
        scroll.addView(container);

        String installed = installedVersionName();
        String[] rawEntries = getResources().getStringArray(R.array.changelog_entries);
        for (String raw : rawEntries) {
            String[] parts = raw.split("\\|", 4);
            if (parts.length < 4) continue;
            String ver = parts[0];
            String stage = parts[1];
            String title = parts[2];
            String bullets = parts[3].replace("\\n", "\n");
            boolean isCurrent = ver.equals(installed);

            GradientDrawable cardBg = new GradientDrawable();
            cardBg.setCornerRadius(dp(18));
            cardBg.setColor(isCurrent ? chrome.currentCardFill : chrome.surfaceFill);
            cardBg.setStroke(dp(1), isCurrent ? chrome.currentStroke : chrome.stroke);

            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setPadding(dp(16), dp(14), dp(16), dp(14));
            card.setBackground(cardBg);
            card.setFocusable(true);

            TextView headerView = new TextView(this);
            headerView.setText(isCurrent
                    ? "v" + ver + " · " + getString(R.string.changelog_current_badge) + " (" + stage + ")"
                    : "v" + ver + " · " + stage);
            headerView.setTextSize(15);
            headerView.getPaint().setFakeBoldText(true);
            if (Build.VERSION.SDK_INT >= 28) headerView.setAccessibilityHeading(true);
            headerView.setTextColor(isCurrent ? chrome.accentPrimary : chrome.accentSecondary);
            card.addView(headerView);

            TextView titleView = new TextView(this);
            titleView.setText(title);
            titleView.setTextSize(14);
            titleView.getPaint().setFakeBoldText(true);
            titleView.setTextColor(chrome.titleColor);
            titleView.setPadding(0, dp(4), 0, dp(6));
            card.addView(titleView);

            TextView bodyView = new TextView(this);
            bodyView.setText(bullets);
            bodyView.setTextSize(13);
            bodyView.setLineSpacing(dp(3), 1f);
            bodyView.setTextColor(chrome.bodyColor);
            card.addView(bodyView);

            LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-1, -2);
            params.bottomMargin = dp(10);
            container.addView(card, params);
        }

        if (changelogDialog != null) changelogDialog.dismiss();
        changelogDialog = new AlertDialog.Builder(this)
                .setTitle(R.string.changelog_title)
                .setView(scroll)
                .setNeutralButton(R.string.changelog_github, (dialog, which) -> openExternalUri("https://github.com/Matrtex/PodHours/releases"))
                .setPositiveButton(R.string.close, null)
                .show();
    }

    private void openExternalUri(String url) {
        try {
            startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(url)));
        } catch (ActivityNotFoundException ignored) {
            Toast.makeText(this, R.string.device_action_error, Toast.LENGTH_LONG).show();
        }
    }

    private void openGitHubFeedback() {
        String env = "PodHours Android v" + installedVersionName() + " (" + AudioOutputs.host() + ", Android " + Build.VERSION.RELEASE + ")";
        Uri uri = Uri.parse("https://github.com/Matrtex/PodHours/issues/new").buildUpon()
                .appendQueryParameter("template", "feedback.yml")
                .appendQueryParameter("environment", env)
                .build();
        openExternalUri(uri.toString());
    }

    @SuppressWarnings("deprecation")
    private void applyWebThemeChrome(String payload) {
        if (payload == null) return;
        try {
            JSONObject json = new JSONObject(payload);
            String bg = json.optString("background", "");
            if (!bg.matches("^#[0-9a-fA-F]{6}$")) return;
            activeWebTheme = json.optString("theme", "system");
            boolean light = "light".equals(json.optString("scheme", "dark"));
            activeWebScheme = light ? "light" : "dark";
            int color = Color.parseColor(bg);
            runOnUiThread(() -> {
                shell.setBackgroundColor(color);
                Window window = getWindow();
                window.setBackgroundDrawable(new ColorDrawable(color));
                if (Build.VERSION.SDK_INT < 35) {
                    window.setStatusBarColor(color);
                    window.setNavigationBarColor(color);
                }
                if (Build.VERSION.SDK_INT >= 30) {
                    WindowInsetsController controller = window.getInsetsController();
                    if (controller != null) {
                        int mask = WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS
                                | WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS;
                        controller.setSystemBarsAppearance(light ? mask : 0, mask);
                    }
                } else if (Build.VERSION.SDK_INT >= 23) {
                    View decor = window.getDecorView();
                    int flags = decor.getSystemUiVisibility();
                    if (light) flags |= View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
                    else flags &= ~View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR;
                    if (Build.VERSION.SDK_INT >= 26) {
                        if (light) flags |= View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
                        else flags &= ~View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
                    }
                    decor.setSystemUiVisibility(flags);
                }
            });
        } catch (Exception ignored) {
            // 忽略异常主题消息格式。
        }
    }

    private void suspendWorkspace() {
        playbackMeter.stop();
        wearSync.close();
        if (publicOutputs != null) {
            publicOutputs.dismiss();
            publicOutputs = null;
        }
        if (changelogDialog != null) {
            changelogDialog.dismiss();
            changelogDialog = null;
        }
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }

    /** 将 Web 下发的 15 大全球节日样式统一映射到原生弹窗的表面底色、边框和高亮文本。 */
    private static final class FestivalChrome {
        final int surfaceFill;
        final int currentCardFill;
        final int stroke;
        final int currentStroke;
        final int textColor;
        final int titleColor;
        final int bodyColor;
        final int accentPrimary;
        final int accentSecondary;

        FestivalChrome(int surfaceFill, int currentCardFill, int stroke, int currentStroke,
                       int textColor, int titleColor, int bodyColor, int accentPrimary, int accentSecondary) {
            this.surfaceFill = surfaceFill;
            this.currentCardFill = currentCardFill;
            this.stroke = stroke;
            this.currentStroke = currentStroke;
            this.textColor = textColor;
            this.titleColor = titleColor;
            this.bodyColor = bodyColor;
            this.accentPrimary = accentPrimary;
            this.accentSecondary = accentSecondary;
        }

        private static final Map<String, FestivalChrome> FESTIVALS = Map.ofEntries(
                Map.entry("christmas", darkFest(0xDF0B1C14, 0xEC102B1D, 0x66F7C96E, 0xCCEF4B57, 0xFFF7C96E, 0xFFEF4B57)),
                Map.entry("newyear", darkFest(0xDF101324, 0xEC1B1D36, 0x55F7C96E, 0xCCF7C96E, 0xFFF7C96E, 0xFFA5B4FC)),
                Map.entry("orthodox", darkFest(0xDF0D1B2A, 0xEC12263C, 0x55F4C86C, 0xCC7DD3FC, 0xFF7DD3FC, 0xFFF4C86C)),
                Map.entry("spring", darkFest(0xDF23090C, 0xEC320C10, 0x66F7C96E, 0xCCEF4444, 0xFFF7C96E, 0xFFF87171)),
                Map.entry("valentine", darkFest(0xDF220E19, 0xEC311223, 0x55F9A8D4, 0xCCF472B6, 0xFFF9A8D4, 0xFFF472B6)),
                Map.entry("lantern", darkFest(0xDF22100C, 0xEC331810, 0x66FDBA74, 0xCCFB923C, 0xFFFDBA74, 0xFFFB7185)),
                Map.entry("stpatrick", darkFest(0xDF0A1E14, 0xEC0E2E1D, 0x55FACC15, 0xCC34D399, 0xFF34D399, 0xFFFDE047)),
                Map.entry("sakurafest", darkFest(0xDF22131F, 0xEC311A2C, 0x55FBCFE8, 0xCCF472B6, 0xFFFBCFE8, 0xFFF472B6)),
                Map.entry("easter", darkFest(0xDF161428, 0xEC1D1E36, 0x556EE7B7, 0xCCA78BFA, 0xFFA78BFA, 0xFF6EE7B7)),
                Map.entry("musicday", darkFest(0xDF0D132B, 0xEC18183D, 0x55E879F9, 0xCC60A5FA, 0xFF60A5FA, 0xFFE879F9)),
                Map.entry("duanwu", darkFest(0xDF0A1E1C, 0xEC0D2B27, 0x5586EFAC, 0xCC2DD4BF, 0xFF2DD4BF, 0xFFA7F3D0)),
                Map.entry("midautumn", darkFest(0xDF0B1426, 0xEC131F3A, 0x66FDE047, 0xCC93C5FD, 0xFFFCD34D, 0xFFBAE6FD)),
                Map.entry("halloween", darkFest(0xDF1A0E20, 0xEC261312, 0x55A855F7, 0xCCF97316, 0xFFFB923C, 0xFFC084FC)),
                Map.entry("thanksgiving", darkFest(0xDF22130B, 0xEC301B0D, 0x55FBBF24, 0xCCEA580C, 0xFFFBBF24, 0xFFFB923C)),
                Map.entry("eid", darkFest(0xDF081E17, 0xEC0D2B21, 0x66FACC15, 0xCC34D399, 0xFFFDE047, 0xFF6EE7B7))
        );

        private static FestivalChrome darkFest(int fill, int currFill, int stroke, int currStroke, int accent1, int accent2) {
            return new FestivalChrome(fill, currFill, stroke, currStroke, 0xFFFAF9F5, 0xFFF8FAFC, 0xFFD1D5DB, accent1, accent2);
        }

        static FestivalChrome resolve(String theme, boolean dark) {
            if (theme != null) {
                FestivalChrome fest = FESTIVALS.get(theme);
                if (fest != null) return fest;
            }
            return new FestivalChrome(
                    dark ? 0xB8182028 : 0xD4FFFFFF,
                    dark ? 0xD81A2A32 : 0xEEFFFFFF,
                    dark ? 0x26FFFFFF : 0x220E282A,
                    dark ? 0x8042E5C6 : 0x880B8F7C,
                    dark ? 0xFFF3F6FA : 0xFF101F22,
                    dark ? 0xFFE2E8F0 : 0xFF1E293B,
                    dark ? 0xFFCBD5E1 : 0xFF475569,
                    dark ? 0xFF5EEAD4 : 0xFF0A7C6A,
                    dark ? 0xFFF3F6FA : 0xFF101F22
            );
        }
    }
}
