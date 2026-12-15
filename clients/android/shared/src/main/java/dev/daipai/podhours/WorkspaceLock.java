package dev.daipai.podhours;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.app.AlertDialog;
import android.app.KeyguardManager;
import android.content.Intent;
import android.content.SharedPreferences;
import android.hardware.biometrics.BiometricManager;
import android.hardware.biometrics.BiometricPrompt;
import android.os.Build;
import android.os.CancellationSignal;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.text.InputFilter;
import android.text.InputType;
import android.util.Base64;
import android.view.Gravity;
import android.view.View;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import java.lang.ref.WeakReference;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.security.MessageDigest;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import java.util.Map;
import java.util.WeakHashMap;
import javax.crypto.KeyGenerator;
import javax.crypto.Mac;
import javax.crypto.SecretKey;

public final class WorkspaceLock {
    private static final String KEY_ALIAS = "podhours.workspace.pin.v1";
    private static final int DEVICE_REQUEST = 736;
    private static final int[] BACKGROUND_CHOICES = {0, 30, 60, 300, 900, -1};
    private static final int[] SESSION_CHOICES = {0, 60, 300, 900, 1800, 3600};
    private static final Map<Activity, List<WeakReference<AlertDialog>>> TRACKED_DIALOGS = new WeakHashMap<>();
    private final Activity activity;
    private final SharedPreferences preferences;
    private final KeyguardManager keyguard;
    private final View workspace;
    private final FrameLayout root;
    private final ScrollView gate;
    private final LinearLayout actions;
    private final Runnable publicTool;
    private final int publicToolLabel;
    private final Runnable onLocked;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable sessionTimer = this::checkSession;
    private long unlockedAt;
    private long backgroundedAt = -1;
    private boolean locked;
    private boolean credentialPending;
    private boolean enablingCredential;
    private boolean openSettingsAfterUnlock;
    private CancellationSignal biometric;
    private AlertDialog dialog;
    private String[] tabNames;
    private Runnable onStateChanged;

    public WorkspaceLock(Activity activity, View workspace, int publicToolLabel,
                         Runnable publicTool, Runnable onLocked) {
        this.activity = activity;
        this.workspace = workspace;
        this.publicToolLabel = publicToolLabel;
        this.publicTool = publicTool;
        this.onLocked = onLocked;
        preferences = activity.getSharedPreferences("workspace_lock", Activity.MODE_PRIVATE);
        keyguard = activity.getSystemService(KeyguardManager.class);
        root = new FrameLayout(activity);
        gate = new ScrollView(activity);
        gate.setFillViewport(true);
        actions = new LinearLayout(activity);
        actions.setGravity(Gravity.CENTER);
        actions.setOrientation(LinearLayout.VERTICAL);
        int padding = Math.round(24 * activity.getResources().getDisplayMetrics().density);
        actions.setPadding(padding, padding, padding, padding);
        gate.addView(actions);
        root.addView(workspace, new FrameLayout.LayoutParams(-1, -1));
        root.addView(gate, new FrameLayout.LayoutParams(-1, -1));
        locked = enabled();
        render();
    }

    public View view() { return root; }

    public boolean isLocked() { return locked; }

    /** 启用按底部标签页划分保护范围（全选时等同锁整应用；未配置时兼容手表整屏锁定）。 */
    public void configureTabs(String[] names, Runnable stateChanged) {
        this.tabNames = names;
        this.onStateChanged = stateChanged;
        render();
    }

    public boolean protectsAllTabs() {
        if (tabNames == null || tabNames.length == 0) return true;
        boolean[] flags = readProtectedTabs();
        for (boolean f : flags) {
            if (!f) return false;
        }
        return true;
    }

    public boolean isTabLocked(int tabIndex) {
        if (!locked) return false;
        if (tabNames == null || tabIndex < 0 || tabIndex >= tabNames.length) return true;
        return readProtectedTabs()[tabIndex];
    }

    private boolean[] readProtectedTabs() {
        int count = tabNames == null ? 0 : tabNames.length;
        boolean[] flags = new boolean[count];
        String saved = preferences.getString("protected_tabs", null);
        if (saved != null && !saved.trim().isEmpty()) {
            boolean any = false;
            for (String part : saved.split(",")) {
                try {
                    int idx = Integer.parseInt(part.trim());
                    if (idx >= 0 && idx < count) {
                        flags[idx] = true;
                        any = true;
                    }
                } catch (NumberFormatException ignored) {
                    // 忽略损坏索引项。
                }
            }
            if (any) return flags;
        }
        boolean legacyReportsOnly = preferences.getBoolean("reports_only", false);
        for (int i = 0; i < count; i++) {
            flags[i] = !legacyReportsOnly || i < Math.min(2, count);
        }
        return flags;
    }

    /** 生成用于单个受保护 Tab 内容区的内联解锁面板（底部导航栏保持可切换至未锁定 Tab）。 */
    public View createTabLockView(String tabName) {
        ScrollView scroll = new ScrollView(activity);
        scroll.setFillViewport(true);
        LinearLayout panel = new LinearLayout(activity);
        panel.setGravity(Gravity.CENTER);
        panel.setOrientation(LinearLayout.VERTICAL);
        int pad = Math.round(24 * activity.getResources().getDisplayMetrics().density);
        panel.setPadding(pad, pad, pad, pad);
        TextView title = new TextView(activity);
        title.setText(activity.getString(resource("lock_title")) + " · " + tabName);
        title.setTextSize(19);
        title.setGravity(Gravity.CENTER);
        title.setPadding(0, 0, 0, Math.round(14 * activity.getResources().getDisplayMetrics().density));
        if (Build.VERSION.SDK_INT >= 28) title.setAccessibilityHeading(true);
        panel.addView(title);
        if (hasDevice()) addActionButton(panel, resource("lock_device"), () -> authenticate(false));
        if (hasPin()) addActionButton(panel, resource("lock_unlock_pin"), () -> editPin(false));
        scroll.addView(panel);
        return scroll;
    }

    private boolean hasPin() { return preferences.contains("pin"); }

    private boolean hasDevice() { return preferences.getBoolean("device", false); }

    private boolean enabled() { return hasPin() || hasDevice(); }

    /** 登记独立业务弹窗（如 AI 对话、海报预览、设备详情），锁定或切后台时统一关闭防信息外泄。 */
    public static AlertDialog trackDialog(android.content.Context context, AlertDialog dlg) {
        if (dlg == null || !(context instanceof Activity)) return dlg;
        Activity host = (Activity) context;
        SharedPreferences sp = host.getSharedPreferences("workspace_lock", Activity.MODE_PRIVATE);
        if ((sp.contains("pin") || sp.getBoolean("device", false)) && dlg.getWindow() != null) {
            dlg.getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
        }
        synchronized (TRACKED_DIALOGS) {
            List<WeakReference<AlertDialog>> list = TRACKED_DIALOGS.get(host);
            if (list == null) {
                list = new ArrayList<>();
                TRACKED_DIALOGS.put(host, list);
            }
            list.add(new WeakReference<>(dlg));
        }
        return dlg;
    }

    public static void dismissTrackedDialogs(Activity host) {
        if (host == null) return;
        List<AlertDialog> toDismiss = new ArrayList<>();
        synchronized (TRACKED_DIALOGS) {
            List<WeakReference<AlertDialog>> list = TRACKED_DIALOGS.get(host);
            if (list == null) return;
            Iterator<WeakReference<AlertDialog>> it = list.iterator();
            while (it.hasNext()) {
                AlertDialog dlg = it.next().get();
                if (dlg == null || !dlg.isShowing()) {
                    it.remove();
                } else {
                    toDismiss.add(dlg);
                    it.remove();
                }
            }
        }
        for (AlertDialog dlg : toDismiss) {
            try { dlg.dismiss(); } catch (Exception ignored) { }
        }
    }

    public void background() {
        if (dialog != null) dialog.dismiss();
        if (backgroundedAt < 0) backgroundedAt = SystemClock.elapsedRealtime();
        if (preferences.getInt("background", 0) == 0) lock();
    }

    public void foreground() {
        long now = SystemClock.elapsedRealtime();
        int grace = preferences.getInt("background", 0);
        if (backgroundedAt >= 0 && grace >= 0 && now - backgroundedAt >= grace * 1000L) lock();
        backgroundedAt = -1;
        checkSession();
    }

    public void close() {
        handler.removeCallbacks(sessionTimer);
        cancelPrompt();
        openSettingsAfterUnlock = false;
        if (dialog != null) dialog.dismiss();
        dismissTrackedDialogs(activity);
    }

    private void checkSession() {
        handler.removeCallbacks(sessionTimer);
        int seconds = preferences.getInt("session", 0);
        if (!enabled() || locked || seconds == 0 || unlockedAt == 0) return;
        long remaining = unlockedAt + seconds * 1000L - SystemClock.elapsedRealtime();
        if (remaining <= 0) lock();
        else handler.postDelayed(sessionTimer, remaining);
    }

    private void lock() {
        if (!enabled()) return;
        cancelPrompt();
        openSettingsAfterUnlock = false;
        if (dialog != null) dialog.dismiss();
        dismissTrackedDialogs(activity);
        onLocked.run();
        handler.removeCallbacks(sessionTimer);
        locked = true;
        render();
    }

    private void cancelPrompt() {
        if (biometric != null) {
            CancellationSignal attempt = biometric;
            biometric = null;
            attempt.cancel();
        }
    }

    public boolean receiveCredential(int request, int result) {
        if (request != DEVICE_REQUEST) return false;
        if (credentialPending && result == Activity.RESULT_OK) verifiedDevice(enablingCredential);
        credentialPending = false;
        return true;
    }

    private void render() {
        if (enabled()) activity.getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
        else activity.getWindow().clearFlags(WindowManager.LayoutParams.FLAG_SECURE);
        boolean fullScreenGate = locked && protectsAllTabs();
        workspace.setVisibility(fullScreenGate ? View.GONE : View.VISIBLE);
        gate.setVisibility(fullScreenGate ? View.VISIBLE : View.GONE);
        if (fullScreenGate) {
            actions.removeAllViews();
            TextView title = new TextView(activity);
            title.setText(resource("lock_title"));
            title.setTextSize(20);
            if (Build.VERSION.SDK_INT >= 28) title.setAccessibilityHeading(true);
            actions.addView(title);
            if (hasDevice()) addActionButton(actions, resource("lock_device"), () -> authenticate(false));
            if (hasPin()) addActionButton(actions, resource("lock_unlock_pin"), () -> editPin(false));
            if (tabNames == null && preferences.getBoolean("reports_only", false)) {
                addActionButton(actions, publicToolLabel, publicTool);
            }
        }
        if (onStateChanged != null) onStateChanged.run();
    }

    private void addActionButton(LinearLayout parent, int title, Runnable action) {
        Button button = new Button(activity);
        button.setText(title);
        button.setMinimumHeight(Math.round(48 * activity.getResources().getDisplayMetrics().density));
        button.setOnClickListener(view -> action.run());
        parent.addView(button, new LinearLayout.LayoutParams(-1, -2));
    }

    public void settings() {
        if (locked) {
            // 未锁定 Tab 内进入应用锁设置前，须先验证解锁，避免绕过锁保护。
            openSettingsAfterUnlock = true;
            if (hasDevice()) authenticate(false);
            else if (hasPin()) editPin(false);
            return;
        }
        ArrayList<Integer> options = new ArrayList<>();
        options.add(hasPin() ? resource("lock_change_pin") : resource("lock_set_pin"));
        options.add(hasDevice() ? resource("lock_remove_device") : resource("lock_enable_device"));
        if (hasPin()) options.add(resource("lock_remove_pin"));
        if (enabled()) {
            options.add(resource("lock_scope"));
            options.add(resource("lock_background"));
            options.add(resource("lock_session"));
            options.add(resource("lock_now"));
        }
        String[] labels = new String[options.size()];
        for (int index = 0; index < labels.length; index++) labels[index] = activity.getString(options.get(index));
        show(new AlertDialog.Builder(activity)
                .setTitle(resource("lock_settings"))
                .setItems(labels, (window, option) -> {
                    int selected = options.get(option);
                    if (selected == resource("lock_set_pin") || selected == resource("lock_change_pin")) editPin(true);
                    else if (selected == resource("lock_remove_device")) store(preferences.edit().remove("device"));
                    else if (selected == resource("lock_enable_device")) authenticate(true);
                    else if (selected == resource("lock_remove_pin")) store(preferences.edit().remove("pin").remove("failures").remove("retry"));
                    else if (selected == resource("lock_scope")) scopeSettings();
                    else if (selected == resource("lock_background")) timeSettings("background", resource("lock_background"), BACKGROUND_CHOICES);
                    else if (selected == resource("lock_session")) timeSettings("session", resource("lock_session"), SESSION_CHOICES);
                    else if (selected == resource("lock_now")) lock();
                })
                .setNegativeButton(android.R.string.cancel, null));
    }

    private void scopeSettings() {
        if (tabNames != null && tabNames.length > 0) {
            boolean[] checked = readProtectedTabs();
            show(new AlertDialog.Builder(activity)
                    .setTitle(resource("lock_scope"))
                    .setMultiChoiceItems(tabNames, checked, (window, which, isChecked) -> checked[which] = isChecked)
                    .setPositiveButton(android.R.string.ok, (window, which) -> {
                        StringBuilder sb = new StringBuilder();
                        int selectedCount = 0;
                        for (int i = 0; i < checked.length; i++) {
                            if (checked[i]) {
                                if (sb.length() > 0) sb.append(',');
                                sb.append(i);
                                selectedCount++;
                            }
                        }
                        if (selectedCount == 0) {
                            Toast.makeText(activity, "请至少保留一个受保护的标签页。", Toast.LENGTH_SHORT).show();
                            return;
                        }
                        store(preferences.edit()
                                .putString("protected_tabs", sb.toString())
                                .putBoolean("reports_only", selectedCount < checked.length));
                    })
                    .setNegativeButton(android.R.string.cancel, null));
            return;
        }
        String[] options = {activity.getString(resource("lock_entire_app")), activity.getString(resource("lock_reports"))};
        show(new AlertDialog.Builder(activity).setTitle(resource("lock_scope"))
                .setSingleChoiceItems(options, preferences.getBoolean("reports_only", false) ? 1 : 0, (window, option) -> {
                    window.dismiss();
                    store(preferences.edit().putBoolean("reports_only", option == 1));
                })
                .setNegativeButton(android.R.string.cancel, null));
    }

    private void timeSettings(String key, int title, int[] choices) {
        String[] options = new String[choices.length];
        int selected = 0;
        for (int index = 0; index < choices.length; index++) {
            int seconds = choices[index];
            if (seconds == preferences.getInt(key, 0)) selected = index;
            if (seconds < 0) options[index] = activity.getString(resource("lock_cold_launch"));
            else if (seconds == 0) options[index] = activity.getString(
                    title == resource("lock_session") ? resource("lock_unlimited") : resource("lock_immediate"));
            else if (seconds < 60) options[index] = activity.getString(resource("lock_seconds"), seconds);
            else options[index] = activity.getString(resource("lock_minutes"), seconds / 60);
        }
        show(new AlertDialog.Builder(activity).setTitle(title)
                .setSingleChoiceItems(options, selected, (window, option) -> {
                    window.dismiss();
                    if (store(preferences.edit().putInt(key, choices[option]))) checkSession();
                })
                .setNegativeButton(android.R.string.cancel, null));
    }

    private boolean store(SharedPreferences.Editor change) {
        if (!change.commit()) {
            announce(resource("lock_storage_error"));
            return false;
        }
        render();
        return true;
    }

    private void show(AlertDialog.Builder builder) {
        if (dialog != null) dialog.dismiss();
        AlertDialog shown = builder.create();
        dialog = shown;
        shown.setOnDismissListener(window -> { if (dialog == shown) dialog = null; });
        shown.show();
        if (shown.getWindow() != null) {
            shown.getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
        }
    }

    // 此处只校验用户在本机设置的四位应用锁 PIN，手表不收集或传输账户密码。
    @SuppressLint("WearPasswordInput")
    private EditText pinField(int label) {
        EditText field = new EditText(activity);
        field.setHint(label);
        field.setSaveEnabled(false);
        field.setInputType(InputType.TYPE_CLASS_NUMBER | InputType.TYPE_NUMBER_VARIATION_PASSWORD);
        field.setFilters(new InputFilter[]{new InputFilter.LengthFilter(4)});
        if (Build.VERSION.SDK_INT >= 26) field.setImportantForAutofill(View.IMPORTANT_FOR_AUTOFILL_NO);
        return field;
    }

    private void editPin(boolean changing) {
        long remaining = retrySeconds();
        if (!changing && remaining > 0) {
            Toast.makeText(activity, activity.getString(resource("lock_retry"), remaining), Toast.LENGTH_SHORT).show();
            return;
        }
        LinearLayout fields = new LinearLayout(activity);
        fields.setOrientation(LinearLayout.VERTICAL);
        EditText pin = pinField(resource("lock_pin"));
        EditText confirmation = pinField(resource("lock_confirm_pin"));
        fields.addView(pin);
        if (changing) fields.addView(confirmation);
        show(new AlertDialog.Builder(activity)
                .setTitle(changing ? resource("lock_set_pin") : resource("lock_title"))
                .setView(fields)
                .setPositiveButton(changing ? resource("lock_save") : resource("lock_unlock"), null)
                .setNegativeButton(android.R.string.cancel, null));
        AlertDialog prompt = dialog;
        prompt.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(view -> {
            String code = pin.getText().toString();
            if (!code.matches("[0-9]{4}") || (changing && !code.contentEquals(confirmation.getText()))) {
                pin.setError(activity.getString(resource("lock_invalid_pin")));
                return;
            }
            prompt.dismiss();
            if (changing) setPin(code);
            else verifyPin(code);
        });
    }

    private long retrySeconds() {
        long deadline = preferences.getLong("retry", 0);
        long remaining = Math.max(0, deadline - System.currentTimeMillis());
        return (remaining + 999) / 1000;
    }

    private byte[] digest(String code, boolean createKey) throws Exception {
        KeyStore store = KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        SecretKey key = (SecretKey) store.getKey(KEY_ALIAS, null);
        if (key == null && createKey) {
            KeyGenerator generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_HMAC_SHA256, "AndroidKeyStore");
            generator.init(new KeyGenParameterSpec.Builder(KEY_ALIAS, KeyProperties.PURPOSE_SIGN).build());
            key = generator.generateKey();
        }
        if (key == null) throw new IllegalStateException("PIN key is unavailable");
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(key);
        return mac.doFinal(code.getBytes(StandardCharsets.US_ASCII));
    }

    private void setPin(String code) {
        try {
            String verifier = Base64.encodeToString(digest(code, true), Base64.NO_WRAP);
            if (store(preferences.edit().putString("pin", verifier).remove("retry").remove("failures"))) unlock();
        } catch (Exception error) {
            announce(resource("lock_storage_error"));
        }
    }

    private void verifyPin(String code) {
        if (!locked || retrySeconds() > 0) return;
        try {
            byte[] expected = Base64.decode(preferences.getString("pin", ""), Base64.NO_WRAP);
            if (MessageDigest.isEqual(expected, digest(code, false))) {
                if (store(preferences.edit().remove("retry").remove("failures"))) unlock();
                return;
            }
            int failures = Math.min(20, preferences.getInt("failures", 0) + 1);
            SharedPreferences.Editor change = preferences.edit().putInt("failures", failures);
            if (failures >= 5) {
                long wait = failures >= 10 ? 300_000L : 30_000L;
                change.putLong("retry", System.currentTimeMillis() + wait);
            }
            if (store(change)) announce(resource("lock_wrong_pin"));
        } catch (Exception error) {
            announce(resource("lock_storage_error"));
        }
    }

    private void authenticate(boolean enabling) {
        if (credentialPending || biometric != null) return;
        if (keyguard == null || !keyguard.isDeviceSecure()) {
            announce(resource("lock_device_unavailable"));
            return;
        }
        if (Build.VERSION.SDK_INT < 28) {
            systemCredential(enabling);
            return;
        }
        CancellationSignal attempt = new CancellationSignal();
        biometric = attempt;
        BiometricPrompt.Builder prompt = new BiometricPrompt.Builder(activity).setTitle(activity.getString(resource("lock_title")));
        if (Build.VERSION.SDK_INT >= 30) {
            prompt.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG
                    | BiometricManager.Authenticators.DEVICE_CREDENTIAL);
        } else {
            prompt.setNegativeButton(activity.getString(resource("lock_device_password")), activity.getMainExecutor(),
                    (window, button) -> { biometric = null; systemCredential(enabling); });
        }
        prompt.build().authenticate(attempt, activity.getMainExecutor(), new BiometricPrompt.AuthenticationCallback() {
            @Override public void onAuthenticationSucceeded(BiometricPrompt.AuthenticationResult result) {
                if (biometric != attempt) return;
                biometric = null;
                verifiedDevice(enabling);
            }

            @Override public void onAuthenticationError(int code, CharSequence message) {
                if (biometric != attempt) return;
                biometric = null;
                if (Build.VERSION.SDK_INT < 30 && code != BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED
                        && code != BiometricPrompt.BIOMETRIC_ERROR_CANCELED) systemCredential(enabling);
            }
        });
    }

    private void systemCredential(boolean enabling) {
        Intent intent = keyguard.createConfirmDeviceCredentialIntent(activity.getString(resource("lock_title")), null);
        if (intent == null) {
            announce(resource("lock_device_unavailable"));
            return;
        }
        enablingCredential = enabling;
        credentialPending = true;
        activity.startActivityForResult(intent, DEVICE_REQUEST);
    }

    private void verifiedDevice(boolean enabling) {
        if (!enabling || store(preferences.edit().putBoolean("device", true))) unlock();
    }

    private void unlock() {
        locked = false;
        unlockedAt = SystemClock.elapsedRealtime();
        backgroundedAt = -1;
        boolean shouldOpenSettings = openSettingsAfterUnlock;
        openSettingsAfterUnlock = false;
        render();
        checkSession();
        if (shouldOpenSettings) settings();
    }

    private void announce(int text) { Toast.makeText(activity, text, Toast.LENGTH_SHORT).show(); }

    private int resource(String name) {
        // 手机和手表使用不同的 Gradle namespace，共用同一份资源定义。
        return activity.getResources().getIdentifier(name, "string", activity.getPackageName());
    }
}
