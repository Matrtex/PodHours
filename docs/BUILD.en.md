# Build, Check & Release Guide

Language / 语言: [简体中文](BUILD.md) | **English**

This guide is for contributors and builders. Every platform (iOS / watchOS / macOS / visionOS / Android / Wear OS / HarmonyOS NEXT / Windows / Linux / Web) shares a single version number, release pipeline, and device catalog.

---

## 1. Fast Local Static Verification

Before committing code, catalog updates, or version bumps, run the repository check script from the root (requires Python 3.11+ and Node.js):

```bash
python tools/check_repo.py
```

It automatically verifies 5 critical invariants:
1. Cross-platform version consistency across `project.yml` (all Apple targets), `clients/desktop/package.json`, `clients/desktop/package-lock.json`, `clients/android/build.gradle`, and `server/web/index.html`.
2. JavaScript syntax across `server/web/scripts/*.js` and `clients/desktop/main.cjs` via `node --check`.
3. Python syntax for `server/leaderboard.py`.
4. Integrity of all **1,777 devices**, `device-photos.json`, `device-specs.json`, and 53 WebP cutouts in `server/web/device-photos/`.
5. Format validation for `apple/PodsStats/Resources/en.lproj/Localizable.strings`.

When preparing a tagged release, pass the expected version explicitly:

```bash
python tools/check_repo.py --expected-version 3.1.0
```

---

## 2. Building Each Platform Locally

### 1. Apple Platforms (iOS / iPadOS / watchOS / macOS / visionOS)
Requires a Mac with **Xcode 26.3+** and **CMake 3.28+**:

```bash
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

- `prepare_project.sh` fetches and checksum-verifies pinned `XcodeGen` and `llama.cpp` sources for optional offline Qwen inference, then generates app icons and `PodsStats.xcodeproj`.
- Whenever you modify targets or versions in [project.yml](../project.yml), re-run `prepare_project.sh`.
- Unsigned CI-style Release build check:

```bash
xcodebuild -project PodsStats.xcodeproj -scheme PodsStats \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath build/DD CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGNING_IDENTITY="" build
```

- Core Swift stats engine unit test check:

```bash
mkdir -p build
swiftc -O PodsStats/Stats.swift Tests/StatsCheck/main.swift -o build/statscheck
./build/statscheck
```

> **Device Signing & App Group Notes**: Official Release `.ipa` artifacts are ad-hoc signed and must be re-signed before installing on a physical device. If debugging from source with your own Apple Developer account, update the signing team and Bundle ID prefix across `PodsStats`, `PodsStatsWidgets`, `PodsStatsWatch`, and `PodsStatsWatchWidgets`, and align `ListeningSnapshot.group` inside [Shared/ListeningSnapshot.swift](../Shared/ListeningSnapshot.swift).

### 2. Desktop (Windows & Linux Electron)
The desktop apps wrap the web workbench in Electron (Node 22 recommended):

```bash
npm --prefix clients/desktop ci
npm --prefix clients/desktop start                # Local dev window
npm --prefix clients/desktop run package:win      # Build Windows Installer + Portable EXE
npm --prefix clients/desktop run package:linux    # Build Linux AppImage
```

Outputs are written to `clients/desktop/dist/`.

### 3. Android & Wear OS
Requires JDK 17, Android SDK 36, and Gradle 8.13. **Windows note**: Keep the repository in an ASCII-only directory path (e.g., `D:\workspace\podhours-local`) to prevent Android Gradle plugin path errors.

```bash
cd clients/android
# Build debug APKs
gradle :assembleDebug :lite:assembleDebug :wear:assembleDebug
# Build release Android App Bundles (.aab) for Google Play / store distribution
gradle :bundleRelease :lite:bundleRelease :wear:bundleRelease
```

Debug APKs are created in `clients/android/build/outputs/apk/debug/` (100% native Java View / RecyclerView / Canvas, zero WebView, syncing only catalog data & 53 WebP photos), `clients/android/lite/build/outputs/apk/debug/` (zero-WebView native `:lite` edition with R8 & resource shrinking), and `clients/android/wear/build/outputs/apk/debug/`; matching `.aab` bundles are produced under `build/outputs/bundle/<variant>/` (and automatically built, `jarsigner`-verified, and attached during GitHub Releases). To enable phone-to-watch sync, APKs and AABs are signed with the exact same certificate (CI uses secrets `PODHOURS_ANDROID_KEYSTORE_BASE64` and `PODHOURS_ANDROID_KEYSTORE_PASSWORD`). On Android 14+, the full app natively integrates `HealthConnectManager` for read-only steps/sleep/heart-rate summaries alongside local persisted headphone tracking.

### 4. HarmonyOS NEXT (Full App & Atomic Service)
Requires **DevEco Studio 5.0+** (HarmonyOS SDK API 12+) and Node.js:

```bash
node clients/harmonyos/scripts/sync-web-assets.mjs
```

After syncing the offline workbench assets into `rawfile/web/`, open [clients/harmonyos/](../clients/harmonyos/) in DevEco Studio to build the full `.hap`, or open [miniapps/harmonyos-atomic/](../miniapps/harmonyos-atomic/) (`bundleType: "atomicService"`) to build the install-free Atomic Service with 2×2 / 2×4 desktop service cards. See [clients/harmonyos/README.md](../clients/harmonyos/README.md) for Health Service Kit AGC setup notes.

### 5. React 19 Frontend, Mini Programs (WeChat / Alipay / Douyin), Quick App & Web PWA
The web UI is authored with React 19 + Vite (JSX) under [clients/web/](../clients/web/) while keeping all 13 original stylesheets intact:

```bash
npm --prefix clients/web ci
npm --prefix clients/web run dev     # Local HMR dev server (proxies /api & /assets to 127.0.0.1:8765)
npm --prefix clients/web run build   # Build & prerender into server/web/ for Web, Electron, Android & HarmonyOS
```

All lightweight clients sync the 1,777-device catalog and sample generator from `server/web/`:

```bash
python tools/sync_light_clients.py       # Sync shared catalog & sample data
python tools/build_miniapp_targets.py    # Generate miniapp/alipay/ & miniapp/douyin/ from miniprogram/
```

- **WeChat Mini Program**: Open [miniprogram/](../miniprogram/) in WeChat DevTools (main package ~53 KB; catalog isolated in `subpkg/catalog`).
- **Alipay & Douyin Mini Programs**: Open [miniapp/alipay/](../miniapp/alipay/) and [miniapp/douyin/](../miniapp/douyin/) in their respective DevTools.
- **Android Quick App**: Run `npm install && npm run build` inside [quickapp/](../quickapp/) to produce an RPK package for Huawei / Xiaomi / OPPO / vivo / Honor Quick App engines.
- **Web PWA**: Both `server/leaderboard.py` and `tools/build_pages.py` ship `manifest.webmanifest` and offline `sw.js` for one-tap Add to Home Screen / standalone install.

---

## 3. Extending the Audio Device Catalog

All clients consume the exact same shared files:
- Master model list: [server/web/headphone-models.txt](../server/web/headphone-models.txt) (19 categories, 1,777 audio models)
- Alias dictionary: [server/web/headphone-aliases.txt](../server/web/headphone-aliases.txt)
- Photo manifest: [server/web/device-photos.json](../server/web/device-photos.json) (148 model photo mappings) & transparent 512×512 WebP assets in [server/web/device-photos/](../server/web/device-photos/) (53 cutouts)
- Bundled acoustic specs: [server/web/device-specs.json](../server/web/device-specs.json) (110 curated full specs, 39 brand-series prefix rules, and 45 brand-form fallback assets)

Always run `python tools/check_repo.py` after catalog or artwork changes.

---

## 4. GitHub Actions Workflows & Release Process

Workflows are split by path and trigger to minimize CI usage on routine edits:

| Workflow | Trigger | Purpose |
| --- | --- | --- |
| [.github/workflows/check.yml](../.github/workflows/check.yml) | Push / PR to `main` | Runs `check_repo.py`, then executes lint/build checks only for modules touched by the diff (`apple`, `android`, `desktop`). |
| [.github/workflows/release.yml](../.github/workflows/release.yml) | Tag `v*.*.*` or manual dispatch | Verifies repo version sync, extracts changelog via `RELEASE_NOTES.md`, builds all 8 client installers in parallel, generates `SHA256SUMS.txt`, and creates the GitHub Release. |
| [.github/workflows/cleanup-artifacts.yml](../.github/workflows/cleanup-artifacts.yml) | Weekly Sunday cron or manual | Prunes stale Actions artifacts & caches older than retention settings (supports dry-run). |
| [.github/workflows/codeql.yml](../.github/workflows/codeql.yml) | Scheduled / manual | CodeQL security scanning for Actions, Python, and Swift. |
| [.github/workflows/copilot-setup-steps.yml](../.github/workflows/copilot-setup-steps.yml) | Copilot agent / manual | Pre-configures Python 3.11 + Node 22 + dependencies for GitHub Copilot coding agent sessions. |

### Cutting a Release in 3 Steps
1. Bump versions and build numbers consistently across all targets:
   - [project.yml](../project.yml) (6 version & build keys)
   - [desktop/package.json](../desktop/package.json) (`version`)
   - [desktop/package-lock.json](../desktop/package-lock.json) (top-level and root package `version`)
   - [server/web/index.html](../server/web/index.html) (`footer-version`)
   - [android/build.gradle](../android/build.gradle) (`podHoursVersionName` & `podHoursVersionCode`)
   - [harmonyos/AppScope/app.json5](../harmonyos/AppScope/app.json5) & [harmonyos/entry/oh-package.json5](../harmonyos/entry/oh-package.json5) (`versionName`, `versionCode` & `version`)
   - [RELEASE_NOTES.md](../RELEASE_NOTES.md) (top section headed `## PodsStats X.Y.Z`)
2. Validate locally:
   ```bash
   python tools/check_repo.py --expected-version X.Y.Z
   ```
3. Commit and push `main`, verify CI `Check` passes, then push the tag:
   ```bash
   git commit -m "chore: prepare release X.Y.Z"
   git push origin main
   git tag vX.Y.Z
   git push origin vX.Y.Z
   ```
   GitHub Releases will publish all 8 platform packages plus `SHA256SUMS.txt`:
   - `PodHours-<ver>-ios-arm64-adhoc.ipa`
   - `PodHours-<ver>-macos-arm64-installer.dmg` / `PodHours-<ver>-macos-x86_64-installer.dmg`
   - `PodHours-<ver>-android-universal-release.apk` / `PodHours-<ver>-wearos-universal-release.apk`
   - `PodHours-<ver>-windows-x86_64-installer.exe` / `PodHours-<ver>-windows-x86_64-portable.exe`
   - `PodHours-<ver>-linux-x86_64-portable.AppImage`
   - `SHA256SUMS.txt`

See [Deployment Guide](DEPLOYMENT.en.md) for self-hosting the Web workbench and leaderboard server.
