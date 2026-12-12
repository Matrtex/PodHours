package dev.daipai.podhours;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.res.ColorStateList;
import android.graphics.Rect;
import android.media.AudioAttributes;
import android.media.AudioDeviceCallback;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.text.TextUtils;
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
import android.widget.ImageButton;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import androidx.core.content.ContextCompat;
import androidx.core.util.Consumer;
import androidx.window.java.layout.WindowInfoTrackerCallbackAdapter;
import androidx.window.layout.DisplayFeature;
import androidx.window.layout.FoldingFeature;
import androidx.window.layout.WindowInfoTracker;
import androidx.window.layout.WindowLayoutInfo;
import androidx.webkit.WebViewAssetLoader;
import java.io.ByteArrayInputStream;
import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

public final class MainActivity extends Activity {
    private static final String HOST = WebViewAssetLoader.DEFAULT_DOMAIN;
    private static final String START_PAGE = "https://" + HOST + "/assets/index.html";
    private static final int OPEN_HEALTH_FILE = 40;
    private static final AudioAttributes MEDIA = new AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .build();

    private FrameLayout panes;
    private LinearLayout reportPane;
    private ScrollView outputPane;
    private TextView outputSummary;
    private TextView dialogSummary;
    private WebView reportView;
    private ReportFileSaver reportSaver;
    private AudioManager audio;
    private ValueCallback<Uri[]> fileChooser;
    private FoldingFeature fold;
    private WindowInfoTrackerCallbackAdapter windowTracker;
    private final Consumer<WindowLayoutInfo> windowLayoutListener = this::windowLayoutChanged;
    private final AudioDeviceCallback audioDeviceListener = new AudioDeviceCallback() {
        @Override public void onAudioDevicesAdded(AudioDeviceInfo[] added) { refreshOutputs(); }
        @Override public void onAudioDevicesRemoved(AudioDeviceInfo[] removed) { refreshOutputs(); }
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
                        WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                view.setPadding(safe.left, safe.top, safe.right, safe.bottom);
            } else {
                view.setPadding(insets.getSystemWindowInsetLeft(), insets.getSystemWindowInsetTop(),
                        insets.getSystemWindowInsetRight(), insets.getSystemWindowInsetBottom());
            }
            return insets;
        });

        reportView = new WebView(this);
        reportSaver = new ReportFileSaver(this);
        reportPane = new LinearLayout(this);
        reportPane.setOrientation(LinearLayout.VERTICAL);
        FrameLayout toolbar = new FrameLayout(this);
        LinearLayout tools = new LinearLayout(this);
        WearReportSync wear = new WearReportSync(this);
        ImageButton watch = new ImageButton(this);
        watch.setImageResource(R.drawable.ic_watch);
        watch.setContentDescription(getString(R.string.watch_sync_action));
        if (Build.VERSION.SDK_INT >= 26) watch.setTooltipText(getString(R.string.watch_sync_action));
        watch.setOnClickListener(view -> {
            String page = reportView.getUrl();
            if (page != null && isReportOrigin(Uri.parse(page))) {
                reportView.evaluateJavascript(
                        "typeof window.podHoursWearSummary === 'function' ? window.podHoursWearSummary() : null",
                        value -> wear.chooseWatch(WearSummary.read(value)));
            }
        });
        tools.addView(watch, new LinearLayout.LayoutParams(dp(48), dp(48)));
        ImageButton outputs = new ImageButton(this);
        outputs.setImageResource(android.R.drawable.ic_lock_silent_mode_off);
        outputs.setImageTintList(ColorStateList.valueOf(getColor(android.R.color.black)));
        outputs.setContentDescription(getString(R.string.audio_outputs));
        if (Build.VERSION.SDK_INT >= 26) outputs.setTooltipText(getString(R.string.audio_outputs));
        outputs.setOnClickListener(view -> showOutputs());
        tools.addView(outputs, new LinearLayout.LayoutParams(dp(48), dp(48)));
        toolbar.addView(tools, new FrameLayout.LayoutParams(-2, -2, Gravity.END));
        reportPane.addView(toolbar);
        reportPane.addView(reportView, new LinearLayout.LayoutParams(-1, 0, 1));
        panes.addView(reportPane);

        outputSummary = outputText();
        outputPane = new ScrollView(this);
        outputPane.addView(outputSummary);
        outputPane.setVisibility(View.GONE);
        panes.addView(outputPane);
        panes.addOnLayoutChangeListener((view, l, t, r, b, oldL, oldT, oldR, oldB) -> {
            if (r - l != oldR - oldL || b - t != oldB - oldT) layoutPanes();
        });

        setContentView(shell);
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
        reportSaver.install(reportView, "https://" + HOST);
        reportView.setWebViewClient(new WebViewClient() {
            @Override
            public WebResourceResponse shouldInterceptRequest(WebView view, WebResourceRequest request) {
                Uri uri = request.getUrl();
                if (isReportOrigin(uri)) {
                    if ("/".equals(uri.getPath())) uri = Uri.parse(START_PAGE);
                    WebResourceResponse response = loader.shouldInterceptRequest(uri);
                    if (response != null) return response;
                }
                return new WebResourceResponse("text/plain", "UTF-8", 404, "Not Found",
                        java.util.Collections.emptyMap(), new ByteArrayInputStream(new byte[0]));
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
        refreshOutputs();
    }

    @Override
    protected void onStop() {
        windowTracker.removeWindowLayoutInfoListener(windowLayoutListener);
        if (audio != null) audio.unregisterAudioDeviceCallback(audioDeviceListener);
        super.onStop();
    }

    @Override
    protected void onDestroy() {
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
                place(reportPane, 0, 0, left, height);
                place(outputPane, right, 0, width - right, height);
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
        TextView label = new TextView(this);
        label.setTextSize(16);
        label.setPadding(dp(20), dp(20), dp(20), dp(20));
        return label;
    }

    private void showOutputs() {
        dialogSummary = outputText();
        ScrollView content = new ScrollView(this);
        content.addView(dialogSummary);
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(R.string.audio_outputs)
                .setView(content)
                .setPositiveButton(R.string.close, null)
                .setNeutralButton(R.string.refresh, null)
                .create();
        dialog.setOnDismissListener(ignored -> dialogSummary = null);
        dialog.show();
        dialog.getButton(AlertDialog.BUTTON_NEUTRAL).setOnClickListener(view -> refreshOutputs());
        refreshOutputs();
    }

    private void refreshOutputs() {
        if (outputSummary == null || audio == null) return;
        Set<String> available = outputNames(Arrays.asList(audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS)));
        Set<String> media = Build.VERSION.SDK_INT >= 33
                ? outputNames(audio.getAudioDevicesForAttributes(MEDIA))
                : java.util.Collections.emptySet();
        StringBuilder result = new StringBuilder();
        if (!media.isEmpty()) {
            result.append(getString(R.string.selected_media_outputs)).append("\n")
                    .append(TextUtils.join("\n", media)).append("\n\n");
        }
        if (available.isEmpty()) result.append(getString(R.string.no_audio_outputs));
        else result.append(getString(R.string.available_outputs)).append("\n").append(TextUtils.join("\n", available));
        outputSummary.setText(result);
        if (dialogSummary != null) dialogSummary.setText(result);
    }

    private Set<String> outputNames(List<AudioDeviceInfo> devices) {
        Set<String> names = new LinkedHashSet<>();
        for (AudioDeviceInfo device : devices) {
            String kind = getString(switch (device.getType()) {
                case AudioDeviceInfo.TYPE_BUILTIN_SPEAKER, AudioDeviceInfo.TYPE_BUILTIN_EARPIECE ->
                        R.string.internal_output;
                case AudioDeviceInfo.TYPE_WIRED_HEADPHONES, AudioDeviceInfo.TYPE_WIRED_HEADSET,
                        AudioDeviceInfo.TYPE_LINE_ANALOG -> R.string.wired_output;
                case AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
                        AudioDeviceInfo.TYPE_BLE_HEADSET, AudioDeviceInfo.TYPE_BLE_SPEAKER,
                        AudioDeviceInfo.TYPE_HEARING_AID -> R.string.bluetooth_output;
                case AudioDeviceInfo.TYPE_USB_DEVICE, AudioDeviceInfo.TYPE_USB_HEADSET,
                        AudioDeviceInfo.TYPE_USB_ACCESSORY -> R.string.usb_output;
                case AudioDeviceInfo.TYPE_HDMI, AudioDeviceInfo.TYPE_HDMI_ARC,
                        AudioDeviceInfo.TYPE_HDMI_EARC -> R.string.hdmi_output;
                default -> R.string.other_output;
            });
            String name = String.valueOf(device.getProductName()).trim();
            names.add(name.isEmpty() || name.equals(kind) ? kind : getString(R.string.output_kind, name, kind));
        }
        return names;
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
