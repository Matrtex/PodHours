package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.Rect;
import android.graphics.drawable.GradientDrawable;
import android.media.AudioDeviceCallback;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.WindowInsets;
import android.webkit.PermissionRequest;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;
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

public final class MainActivity extends Activity {
    private static final String HOST = WebViewAssetLoader.DEFAULT_DOMAIN;
    private static final String START_PAGE = "https://" + HOST + "/assets/index.html";
    private static final int OPEN_HEALTH_FILE = 40;

    private FrameLayout panes;
    private FrameLayout reportPane;
    private ScrollView outputPane;
    private TextView outputSummary;
    private WebView reportView;
    private ReportFileSaver reportSaver;
    private AudioOutputBridge audioBridge;
    private PlaybackMeter playbackMeter;
    private WearReportSync wearSync;
    private WorkspaceLock workspaceLock;
    private AlertDialog publicOutputs;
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

        FrameLayout shell = new FrameLayout(this);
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
        playbackMeter = new PlaybackMeter(audio);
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
                                "application/zip", "application/x-zip-compressed", "application/xml", "text/xml"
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
        boolean dark = (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK)
                == Configuration.UI_MODE_NIGHT_YES;
        GradientDrawable card = new GradientDrawable();
        card.setCornerRadius(dp(20));
        card.setColor(dark ? 0xB8182028 : 0xD4FFFFFF);
        card.setStroke(dp(1), dark ? 0x26FFFFFF : 0x220E282A);

        TextView label = new TextView(this);
        label.setTextSize(15);
        label.setLineSpacing(dp(4), 1f);
        label.setTextColor(dark ? 0xFFF3F6FA : 0xFF101F22);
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
        publicOutputs = new AlertDialog.Builder(this)
                .setTitle(R.string.audio_outputs)
                .setView(content)
                .setPositiveButton(android.R.string.ok, null)
                .show();
    }

    private void suspendWorkspace() {
        playbackMeter.stop();
        wearSync.close();
        if (publicOutputs != null) {
            publicOutputs.dismiss();
            publicOutputs = null;
        }
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
