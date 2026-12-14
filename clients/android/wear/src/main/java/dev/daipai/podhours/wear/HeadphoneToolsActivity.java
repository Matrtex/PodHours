package dev.daipai.podhours.wear;

import android.app.Activity;
import android.app.AlertDialog;
import android.graphics.Color;
import android.media.AudioDeviceCallback;
import android.media.AudioDeviceInfo;
import android.media.AudioManager;
import android.os.Bundle;
import android.text.format.DateFormat;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.SeekBar;
import android.widget.TextView;
import dev.daipai.podhours.AudioOutputs;
import java.util.Date;

/** 所有检查都可在手表独立进行，只有用户确认的护理日期留在本机。 */
public final class HeadphoneToolsActivity extends Activity {
    private static final String LAST_CARE = "lastCare";
    private WatchPage page;
    private AudioManager audio;
    private HeadphoneTone tone;
    private TextView deviceLabel;
    private AudioDeviceInfo displayedDevice;
    private Button playButton;
    private CheckBox sweepConsent;
    private boolean playing;

    private final AudioDeviceCallback devices = new AudioDeviceCallback() {
        @Override public void onAudioDevicesAdded(AudioDeviceInfo[] added) { refreshDevice(); }
        @Override public void onAudioDevicesRemoved(AudioDeviceInfo[] removed) { refreshDevice(); }
    };

    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        audio = getSystemService(AudioManager.class);
        tone = new HeadphoneTone(audio);
        page = new WatchPage(this);
        setContentView(page);
        menu();
    }

    @Override
    protected void onResume() {
        super.onResume();
        if (audio != null) audio.registerAudioDeviceCallback(devices, null);
        refreshDevice();
    }

    @Override
    protected void onPause() {
        if (audio != null) audio.unregisterAudioDeviceCallback(devices);
        if (playing) menu();
        super.onPause();
    }

    private void startPage(int title) {
        if (playing) tone.stop();
        playing = false;
        deviceLabel = null;
        playButton = null;
        sweepConsent = null;
        page.content.removeAllViews();
        page.scrollTo(0, 0);
        page.heading(getString(title), 17, 0xFF79DDC5, 6);
    }

    private void menu() {
        startPage(R.string.tools);
        page.line(AudioOutputs.host(), 13, Color.WHITE, 4);
        deviceLabel = page.line("", 13, 0xFFC6D1CC, 6);
        deviceLabel.setAccessibilityLiveRegion(android.view.View.ACCESSIBILITY_LIVE_REGION_POLITE);
        refreshDevice();
        page.button(R.string.anc_check, () -> noiseScore(null));
        page.button(R.string.fit_check, () -> fit(null));
        page.button(R.string.care, this::care);
    }

    private void refreshDevice() {
        if (playing) {
            menu();
            return;
        }
        if (deviceLabel == null) return;
        if (sweepConsent != null) sweepConsent.setChecked(false);
        displayedDevice = new AudioOutputs(audio).listeningDevice();
        deviceLabel.setText(displayedDevice == null ? getString(R.string.check_connection)
                : getString(R.string.headphone_name, displayedDevice.getProductName()));
        if (playButton != null) playButton.setEnabled(sweepConsent == null && displayedDevice != null);
    }

    private void noiseScore(Integer before) {
        startPage(R.string.anc_check);
        page.line(getString(before == null ? R.string.anc_off : R.string.anc_on), 14, Color.WHITE, 4);
        TextView score = page.line(getString(R.string.noise_score, 5), 15, 0xFF79DDC5, 0);
        score.setAccessibilityLiveRegion(android.view.View.ACCESSIBILITY_LIVE_REGION_POLITE);
        SeekBar slider = new SeekBar(this);
        slider.setMax(10);
        slider.setProgress(5);
        slider.setContentDescription(getString(R.string.noise_scale));
        slider.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override public void onProgressChanged(SeekBar bar, int value, boolean user) {
                score.setText(getString(R.string.noise_score, value));
            }
            @Override public void onStartTrackingTouch(SeekBar bar) {}
            @Override public void onStopTrackingTouch(SeekBar bar) {}
        });
        page.content.addView(slider);
        page.line(getString(R.string.noise_scale), 12, 0xFFC6D1CC, 4);
        page.button(R.string.confirm_score, () -> {
            if (before == null) noiseScore(slider.getProgress());
            else noiseResult(before, slider.getProgress());
        });
        page.button(R.string.back_tools, this::menu);
    }

    private void noiseResult(int before, int after) {
        startPage(R.string.anc_check);
        page.line(getString(R.string.anc_scores, before, after), 17, Color.WHITE, 6);
        int change = before - after;
        String summary = change == 0 ? getString(R.string.anc_same)
                : getString(change > 0 ? R.string.anc_quieter : R.string.anc_louder, Math.abs(change));
        page.line(summary, 14, Color.WHITE, 6);
        page.button(R.string.repeat_check, () -> noiseScore(null));
        page.button(R.string.back_tools, this::menu);
    }

    private void fit(Boolean leftFits) {
        startPage(leftFits == null ? R.string.fit_left : R.string.fit_right);
        deviceLabel = page.line("", 13, 0xFFC6D1CC, 4);
        page.line(getString(R.string.fit_prepare), 14, Color.WHITE, 4);
        playButton = page.button(R.string.play, () -> play(leftFits));
        refreshDevice();
        page.button(R.string.manual_check, () -> rateFit(leftFits));
        page.button(R.string.back_tools, this::menu);
    }

    private void play(Boolean leftFits) {
        playTone(leftFits == null ? HeadphoneTone.Mode.LEFT : HeadphoneTone.Mode.RIGHT,
                () -> fit(leftFits), () -> rateFit(leftFits));
    }

    private void rateFit(Boolean leftFits) {
        startPage(leftFits == null ? R.string.fit_left : R.string.fit_right);
        page.line(getString(R.string.fit_question), 14, Color.WHITE, 4);
        page.button(R.string.fit_sealed, () -> recordFit(leftFits, true));
        page.button(R.string.fit_loose, () -> recordFit(leftFits, false));
        page.button(R.string.repeat_check, () -> fit(leftFits));
        page.button(R.string.back_tools, this::menu);
    }

    private void recordFit(Boolean leftFits, boolean fits) {
        if (leftFits == null) {
            fit(fits);
            return;
        }
        startPage(R.string.fit_check);
        page.line(getString(R.string.fit_results, getString(leftFits ? R.string.fit_sealed : R.string.fit_loose),
                getString(fits ? R.string.fit_sealed : R.string.fit_loose)), 15, Color.WHITE, 5);
        page.line(getString(leftFits && fits ? R.string.fit_good : R.string.fit_retry), 14, 0xFFC6D1CC, 4);
        page.button(R.string.repeat_check, () -> fit(null));
        page.button(R.string.back_tools, this::menu);
    }

    private void care() {
        startPage(R.string.care);
        long last = getPreferences(MODE_PRIVATE).getLong(LAST_CARE, 0);
        if (last > 0) {
            String date = DateFormat.getDateFormat(this).format(new Date(last));
            page.line(getString(R.string.last_care, date), 13, 0xFFC6D1CC, 6);
            page.button(R.string.clear_care, () -> new AlertDialog.Builder(this)
                    .setMessage(R.string.clear_care_confirm)
                    .setPositiveButton(R.string.clear_care, (dialog, button) -> {
                        getPreferences(MODE_PRIVATE).edit().remove(LAST_CARE).apply();
                        care();
                    })
                    .setNegativeButton(android.R.string.cancel, null)
                    .show());
        }
        page.button(R.string.sweep, this::sweep);
        CheckBox remove = step(R.string.remove_earbuds);
        CheckBox brush = step(R.string.brush_earbuds);
        CheckBox dry = step(R.string.dry_earbuds);
        Button save = page.button(R.string.finish_care, () -> {
            getPreferences(MODE_PRIVATE).edit().putLong(LAST_CARE, System.currentTimeMillis()).apply();
            startPage(R.string.care_done);
            page.button(R.string.fit_check, () -> fit(null));
            page.button(R.string.back_tools, this::menu);
        });
        save.setEnabled(false);
        for (CheckBox box : new CheckBox[]{remove, brush, dry}) {
            box.setOnCheckedChangeListener((view, checked) ->
                    save.setEnabled(remove.isChecked() && brush.isChecked() && dry.isChecked()));
        }
        page.button(R.string.back_tools, this::menu);
    }

    private void sweep() {
        startPage(R.string.sweep);
        deviceLabel = page.line("", 13, 0xFFC6D1CC, 4);
        page.line(getString(R.string.sweep_hint), 14, Color.WHITE, 6);
        sweepConsent = step(R.string.sweep_consent);
        playButton = page.button(R.string.play, () -> playTone(HeadphoneTone.Mode.SWEEP, this::sweep, this::care));
        sweepConsent.setOnCheckedChangeListener((button, checked) -> playButton.setEnabled(checked && displayedDevice != null));
        refreshDevice();
        page.button(R.string.care, this::care);
    }

    private void playTone(HeadphoneTone.Mode mode, Runnable retry, Runnable done) {
        int title = switch (mode) {
            case LEFT -> R.string.fit_left;
            case RIGHT -> R.string.fit_right;
            case SWEEP -> R.string.sweep;
        };
        startPage(title);
        playing = true;
        page.button(R.string.stop, retry);
        AudioDeviceInfo current = new AudioOutputs(audio).listeningDevice();
        if (displayedDevice == null || current == null || current.getId() != displayedDevice.getId()) {
            refreshDevice();
            return;
        }
        tone.play(current, mode, success -> {
            playing = false;
            if (success) {
                done.run();
                return;
            }
            startPage(R.string.tone_unavailable);
            page.line(getString(R.string.check_connection), 14, Color.WHITE, 6);
            page.button(R.string.repeat_check, retry);
            page.button(R.string.back_tools, this::menu);
        });
    }

    private CheckBox step(int text) {
        CheckBox box = new CheckBox(this);
        box.setText(text);
        box.setTextSize(14);
        page.content.addView(box);
        return box;
    }
}
