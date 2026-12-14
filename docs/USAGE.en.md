# PodHours / PodsStats Usage Guide

Language / 语言: [简体中文](USAGE.md) | **English**

Starting from **3.1.0** (built on the 3.0.0 architecture), iPhone and iPad organize everything under **Overview, Stats, Devices, and Profile**, adding a global 15-holiday theme system with auto-switching by date, rebuilt Christmas Eve trees & lights, LED dot-matrix clock, 24-hour polar listening radar, Minimal Effects Battery Mode, runtime diagnostics log center, and full accessibility support. Web, Windows, Linux, and Android open to the **Workbench**, where you can test the built-in **Sample Report** without uploading any file; once health data is imported, the first navigation tab switches to **Report**.

---

## 1. Importing Listening Data

### On iPhone (Easiest)
1. Install and launch the iOS **PodsStats** app, and allow **Headphone Audio Levels** read access when Health prompts you.
2. Pull down to refresh on **Overview** or **Stats** — recent records load automatically within seconds without exporting files.
3. If a huge multi-year history makes initial loading slow, open **Profile → Data Source → Health Read Range** and set it to **Last 7 Days** or **Last 30 Days**.

### Using an Apple Health Export File
In the iPhone **Health** app, tap your profile avatar → **Export All Health Data**, then save `export.zip` (or the extracted `export.xml`) to Files or transfer it to your target device.

- **Web, Windows, Linux, Android**: Select the file on the main Workbench card (or drag and drop on desktop). The report highlights duration, trends, calendar breakdown, and recent sessions. Click **Change File** to return to the Workbench, or use the top banner to jump back to your loaded report. Web refreshes clear in-memory health data for privacy.
- **iPhone, iPad**: Go to **Profile → Data Source → Import Health ZIP or XML**. When an export backup is loaded, you can switch between live HealthKit and the imported archive.
- **Mac, Vision Pro**: Use the toolbar **Import** button (`⌘O` on Mac); Vision Pro can also read Apple Health directly.
- **Wear OS**: Import on the paired Android phone, select your date and headphone filter, and tap **Sync to Watch** on the report view (shown whenever filtered records exist).

### Android, HarmonyOS NEXT & Multi-Vendor Health Data
The Workbench now includes a unified local multi-vendor parser supporting ZIP, XML, JSON, and CSV archives with zero server uploads:
- **Apple Health**: Full native headphone audio exposure (`export.zip` / `export.xml`).
- **Huawei Health & HarmonyOS NEXT**: Parses Huawei privacy export ZIP/JSON archives. The native HarmonyOS NEXT app additionally tracks connected headphones & volume-estimated listening sessions locally via `@kit.AudioKit` and reads 30-day steps/heart-rate summaries via `@kit.HealthServiceKit`.
- **Samsung Health**: Supports Samsung’s dual-header `com.samsung.health.*` CSV/ZIP exports plus Android Health Connect summaries.
- **Xiaomi Mi Fitness / Zepp, OPPO OHealth, vivo Health, Honor Health & Google Takeout**: Parses OEM privacy archives (ZIP / CSV / JSON) as well as portable `PodHours-Local-Sessions.json` files.
- **Honest Platform Note**: Neither Android Health Connect nor HarmonyOS Health Service Kit currently exposes a third-party headphone decibel exposure data type. If an OEM archive only contains steps/sleep/heart rate without headphone audio rows, PodHours clearly reports the recognized summary and lets you build full local reports using on-device headphone tracking in the Android or HarmonyOS app.

Quick ranges such as **Last 7 Days** align to the active data source: live HealthKit anchors to *today*, while imported archives anchor to the export date (Web also includes valid entries dated after export).

---

## 2. Where Everything Lives

### 1. Themes, Languages & Winter / Holiday Effects
- **Web / Desktop / Android**:
  - Click the **palette icon** in the top bar to search and choose a theme (e.g., search `"Glacier"` for Glacier Blue). Below the swatches, toggle **Auto-switch by Holiday Date**, open the collapsible **Holiday Themes** submenu (15 global holidays), or toggle **Snowfall**, **Frost Edges**, **Top Snow Caps**, and **Minimal Battery Mode (Stop Effects)** individually or all at once.
  - Click the **globe icon** to switch across **11 Web languages** with built-in search.
- **iPhone / iPad**: Go to **Profile → Appearance & Language** to search themes, pick UI languages, switch Classic/Aurora card styles, customize Home Screen widget styles and battery orientation, or customize 133 app icons & holiday effects under **Profile → Background & Icons** (plus toggle Minimal Effects Battery Mode). Rearrange or hide summary cards in **Profile → Customize Overview**, and inspect live thermal/memory metrics or export `.log` files in **Profile → Diagnostics & Debug Logs** (also available from the Web footer).
- **Mac / Vision Pro**: Open toolbar **Settings** for themes, language, and App Lock; use the **Devices** menu for live audio output, tools, device catalog, and model matching.

### 2. Audio Device Catalog (1,777 Models) & Model Matching
Works completely offline with zero health data required:
- Open the **Catalog** tab on Web/Desktop/Android or **Devices → Audio Device Catalog** on iPhone to search by brand, model name, category, or catalog ID.
- Inspect brand aliases, official product descriptions, and 6 structured acoustic spec groups (Drivers, ANC & Mic, Connectivity & Codecs, Battery, Protection & Build, Weight & Dimensions). The catalog includes **53 transparent 512×512 product cutouts**, **110 curated full specs**, and **39 brand-series fallback rules** (models without dedicated artwork show matching brand/form-factor imagery). On Web, bookmark favorites, tag items in **My Gear Locker**, write private listening notes, compare devices side by side, or roll a random pick. On iOS, tap **Edit Device Photo** on a detail sheet to isolate foreground subjects on-device with **Apple Vision**.
- **Rename "Unknown Bluetooth"**: Use **Fix Headphone Name** beside filters (Web) or **Remap Model** in device details (Apple) to bind raw Bluetooth names to clean catalog entries without altering total listening hours.

### 3. Audio Tools (ANC, Seal Fit & Cleaning)
Open **Tools** from the top bar or **Devices** tab:
- **ANC Check**: Rate ambient noise from 0 to 10 with ANC off vs. on to gauge isolation without ever accessing your microphone.
- **Ear-Tip Seal**: Play separate left/right bass test tones to spot leaks or muffled sides.
- **Cleaning & Care**: Log cleaning dates and play a low-volume sweep (with earbuds removed) to spot driver rattle.
- **1-Minute Quiet Rest, Safety Budget & Listening Lab**: Start a 1-minute quiet timer, estimate daily WHO safe sound exposure budgets, and experiment with **High-Frequency Hearing Sweep**, **360° Spatial Soundstage Blind Test**, and a browser-synthesized **Focus White Noise & Winter Soundscape Mixer** on Web/Desktop/Android.
- **Sample Report & Fun Widgets**: Click **Try Sample Report** on the Workbench to load 180 days of mock listening history featuring glowing trend waves, 24h radar clock, **Listening Time Machine**, **12 Achievement Badges**, **Head-to-Head VS Arena**, and **7 Share Poster Themes**.
- **Cross-Platform On-Device AI Insights (NPU / GPU / CPU Auto-Fallback)**: On the Overview tab of any report, open **On-Device AI Listening Insights** to compute Hearing Health, Rhythm Stability, and Immersion scores plus personalized feedback strictly on-device. The engine prioritizes `NPU → GPU → CPU`: browsers leverage **WebNN (NPU/GPU/CPU)**, **WebGPU Compute Shaders**, **Chrome/Edge Built-in AI**, and vectorized CPU fallback; Desktop adds **Windows NPU detection (Intel AI Boost / AMD Ryzen AI / Qualcomm Hexagon)**, **Microsoft Foundry Local**, **Ollama**, **LM Studio**, and local `.gguf`/`.onnx` model import; Android and HarmonyOS NEXT report SoC NPU/NNAPI/Kirin NPU capabilities. Raw health records never leave your device.

### 4. App Lock
- Open via the **lock icon** in the Web/Desktop/Android top bar or **Profile → App Lock** on iPhone (disabled by default).
- Set a **4-digit PIN** and optionally enable Face ID / Touch ID / Optic ID / WebAuthn Passkeys.
- Lock **either the entire app or only the Listening Workbench** (leaving Catalog, Tools, and public Leaderboard accessible), with configurable unlock expiry and background auto-relock timers.

### 5. Apple Native Highlights
- **Lock Screen & Widgets**: Start Live Activities from **Overview** for Dynamic Island progress; add Daily, Weekly, Cumulative, or Time-of-Day Home Screen widgets.
- **Listening Map & Weather**: Search cities in **Overview → Listening Map** to attach ambient temperature, air quality, and sunrise/sunset context with Apple Maps deep links.
- **On-Device AI Insights**: Use Apple Intelligence when supported, or import an official quantized `Qwen2.5-0.5B-Instruct` Q4_0 GGUF model locally inside **Stats** (can be deleted anytime).
- **Health Correlations**: Optionally grant read permission in **Stats → Health Correlations** to view daily listening hours alongside steps, sleep, exercise minutes, resting heart rate, and HRV.
- **Daily Summaries & Settings Backup**: Schedule local summary notifications and auto-back up non-health settings (language, theme, holiday effects, goals, Overview layout, aliases) to a chosen folder or iCloud Drive.

---

## 3. Privacy & Leaderboard Data Boundaries

| Data Type | Storage Location | Sent to Server? |
| --- | --- | --- |
| Raw Apple Health ZIP / XML / HealthKit records | On-device / in-browser memory only | **Never uploaded** |
| App preferences, aliases, locker tags & favorites | Local storage (plus user-selected backup folder on iOS) | Synced only via your own chosen cloud drive if backup enabled |
| **Public Leaderboard** (Weekly / Monthly / Yearly) | Server SQLite database | Only nickname & floored minutes when you explicitly opt in (optional iOS auto-update after Health refresh) |

> Recovery keys are kept locally in iOS Keychain or browser `localStorage`. Before wiping browser storage or switching devices, click **Leave & Delete Record** on the leaderboard if you wish to remove your entry. All hearing budget and test lab tools are informational only and are not medical advice. Full license terms and trademark notices appear in [THIRD_PARTY_LICENSES.md](../THIRD_PARTY_LICENSES.md).

---

## 4. How Duration, Volume & Sessions Are Calculated

- **Total Listening Time**: Overlapping playback timelines across multiple headphones are merged so simultaneous playback is **never double-counted**. Short pauses up to 60 seconds on the same device are bridged by default (configurable in iOS settings).
- **Energy-Weighted Volume & 80 dB+ Share**: Sound levels are averaged using energy weighting over playback duration rather than an arithmetic mean, calculated solely over intervals carrying measured dB values.
- **Session Count**: Gaps longer than 3 minutes start a new session. Very brief fragments (< 1 minute) are omitted unless the selected range contains only short clips.
- **Leaderboard Totals**: Computed strictly over UTC calendar weeks, months, and years using measured intervals floored to integer minutes (estimated pause bridges excluded).

---

## 5. Quick Troubleshooting

| Symptom | Fix |
| --- | --- |
| **iPhone shows empty stats after install** | Check **Settings → Privacy & Security → Health → PodsStats** and verify **Headphone Audio Levels** is enabled; if sideloading `.ipa`, ensure your re-signing profile keeps the HealthKit entitlement. |
| **ZIP import says `export.xml` not found** | Re-export from Apple Health and provide the full `export.zip` or extracted `export.xml` rather than a nested subfolder. |
| **Apple Watch or Widgets look stale** | Ensure the Watch companion app is installed, open PodsStats on iPhone to complete a refresh, and set read range to at least **Last 7 Days** for weekly widgets. |
| **Web loses loaded report after refresh** | Intentional privacy protection: raw health data stays in volatile browser RAM. Export daily CSV summaries or posters before closing if you want a local copy. |
| **macOS / Windows Gatekeeper or SmartScreen warning** | Verify downloads against `SHA256SUMS.txt` on the Releases page. On macOS, control-click → Open or allow via **Privacy & Security** for ad-hoc signed `.dmg` builds. |

Back to [English README](readme/README.en.md) · [中文首页](../README.md)
