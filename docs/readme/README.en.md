<div align="center">
  <img src="../images/logo-squircle.png" width="108" height="108" alt="PodHours / PodsStats app icon">

  <h1>PodHours / PodsStats</h1>
  <h3>Every hour in your headphones, clearly mapped out.</h3>
  <p>Parse Apple Health exports and on-device audio records into listening trends, daily habits, gear specs, and safe exposure insights.</p>

  <p>
    <a href="../BUILD.en.md"><img alt="All Platforms" src="https://img.shields.io/badge/Platforms-Apple_·_Android_·_Desktop_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
    <a href="../../LICENSE"><img alt="Non-Commercial License" src="https://img.shields.io/badge/License-Non--Commercial_Only-B45309?style=flat-square"></a>
  </p>

  <p>
    <a href="../../README.md">简体中文</a> ·
    <a href="README.zh-TW.md">繁體中文</a> ·
    <strong>English</strong> ·
    <a href="README.ja.md">日本語</a> ·
    <a href="README.ko.md">한국어</a> ·
    <a href="README.fr.md">Français</a> ·
    <a href="README.de.md">Deutsch</a> ·
    <a href="README.es.md">Español</a> ·
    <a href="README.pt-BR.md">Português (Brasil)</a> ·
    <a href="README.ru.md">Русский</a> ·
    <a href="README.ar.md">العربية</a>
  </p>

  <p>
    <a href="https://podhours.daipai.dev/"><strong>Open Web App</strong></a> ·
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><strong>Downloads</strong></a> ·
    <a href="#preview">Screenshots</a> ·
    <a href="#getting-started">Get Started</a> ·
    <a href="#local-dev">Local Setup</a>
  </p>

  <br>

  <a href="../images/screenshots/web/workbench-hero.png">
    <img src="../images/screenshots/web/workbench-hero.png" width="90%" alt="PodHours web and desktop workspace screenshot">
  </a>
  <p><sub>Actual Web & Desktop (Windows / Linux) interface · Raw Apple Health files are parsed 100% locally in your browser or device</sub></p>
</div>

---

<h2 id="preview">Drop in your Health export, read your listening story in seconds</h2>

Export `export.zip` or `export.xml` from Apple Health on your iPhone and drop it into the window to break down total hours, daily trends, a heatmap calendar, and recent sessions. No export on hand? Launch the **180-day sample report** in one click.

<div align="center">
  <a href="../images/screenshots/web/report-overview.png"><img src="../images/screenshots/web/report-overview.png" width="48%" alt="PodHours summary report, trend curves, and heatmap calendar"></a>
  &nbsp;
  <a href="../images/screenshots/web/report-fun.png"><img src="../images/screenshots/web/report-fun.png" width="48%" alt="Listening Time Machine, 12 achievement badges, and head-to-head comparison"></a>
  <p><sub>Left: Overview metrics, wave trends & calendar heatmap (Polar White) · Right: Listening Time Machine, badges & headphone vs. showdown (Midnight Sea)</sub></p>
</div>

## Thirteen liquid-glass themes, shareable posters & opt-in leaderboards

Switch across system-synced and 12 curated light/dark Apple Liquid Glass themes with optional snowfall, snowcaps, and frosted crack accents. Export multi-aspect-ratio listening persona posters or opt in with a nickname to join weekly, monthly, and yearly leaderboards.

<div align="center">
  <a href="../images/screenshots/web/poster-share.png"><img src="../images/screenshots/web/poster-share.png" width="48%" alt="PodHours multi-ratio listening persona share poster modal"></a>
  &nbsp;
  <a href="../images/screenshots/web/leaderboard.png"><img src="../images/screenshots/web/leaderboard.png" width="48%" alt="PodHours weekly, monthly, and yearly public leaderboard"></a>
  <p><sub>Left: Shareable listening persona poster (Dusk Indigo) · Right: Opt-in weekly / monthly / yearly leaderboard (Forest Moss)</sub></p>
</div>

## 1,777-device audio directory & built-in listening lab

Browse **1,777 wired, wireless, and audio output models across 19 categories**, complete with **53 cutout product renders**, **110 curated spec profiles**, **39 series datasheets**, and a personal gear rack. Built-in lab tools cover a 360° spatial soundstage blind test, high-frequency limit sweep, ear-tip seal check, and a real-time Web Audio winter soundscape mixer.

<div align="center">
  <a href="../images/screenshots/web/catalog-grid.png"><img src="../images/screenshots/web/catalog-grid.png" width="48%" alt="PodHours 1,777 audio device catalog and filters"></a>
  &nbsp;
  <a href="../images/screenshots/web/catalog-detail.png"><img src="../images/screenshots/web/catalog-detail.png" width="48%" alt="Sony WH-1000XM6 detail sheet and acoustic specifications"></a>
  <br><br>
  <a href="../images/screenshots/web/tools-lab.png"><img src="../images/screenshots/web/tools-lab.png" width="48%" alt="Web Audio focus white noise and winter soundscape mixer"></a>
  &nbsp;
  <a href="../images/screenshots/web/tools-spatial.png"><img src="../images/screenshots/web/tools-spatial.png" width="48%" alt="360-degree spatial soundstage blind test radar"></a>
  <p><sub>Top: 1,777-model directory (Glacier Ice) & model spec card · Bottom: Winter soundscape mixer (Glacier Blue) & 360° spatial radar (Amber Sunset)</sub></p>
</div>

> **Screenshot honesty note**: Every screenshot on this page is captured directly from the live Web / Desktop UI and framed inside a Space Black MacBook Pro hardware shell to match the desktop experience. Native Apple and Wear OS builds adhere strictly to one-platform-per-capture — we never substitute web screenshots for unrecorded native apps.

---

<h2 id="getting-started">Choose the way you want to run it</h2>

- **Use directly in the browser**: Open [https://podhours.daipai.dev/](https://podhours.daipai.dev/). In Apple Health on iPhone, tap your profile avatar → **Export All Health Data**, then drop `export.zip` or `export.xml` onto the page.
- **Download native or desktop builds**: Grab packages from [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) (see [Build & Release](../BUILD.en.md) for signing details):

| Platform | Package / Entry | Data Source & Highlights |
| --- | --- | --- |
| **iPhone / iPad** | Release `.ipa` or source build | Reads HealthKit Headphone Audio Levels directly; home screen widgets; Release `.ipa` uses ad-hoc signing and must be re-signed for HealthKit access |
| **Apple Watch** | Bundled with iOS build | Automatically syncs Today & 7-day summaries plus watch face complications |
| **Mac** | `macos-arm64` / `macos-x86_64` `.dmg` | Native SwiftUI window (ad-hoc signed); analyzes Health exports and supports local LLM insights |
| **visionOS** | Build from source | Native spatial SwiftUI window experience |
| **Windows** | `-installer.exe` / `-portable.exe` | Electron desktop app with local export parsing, OS audio output detection & full listening lab |
| **Linux** | `-linux-x86_64-portable.AppImage` | Portable Electron AppImage ready to launch |
| **Android / Wear OS** | `android` / `wearos` `-universal-release.apk` | Phone app parses Health exports & rough playback timer; watch receives synced report summaries |

<details>
  <summary>Native Apple client (PodsStats) highlights & cross-platform guide</summary>

- **Native Apple experience**: Four SwiftUI tabs (*Today*, *Stats*, *Devices*, *Profile*) featuring an LED dot-matrix clock, 24-hour radar, particle gear stage, HealthKit cross-analysis (steps, sleep, workouts, heart rate), personal records, annual recap, and an on-device **Apple Vision cutout & crop studio**.
- **Low-power & diagnostics**: Includes an aggressive Minimal Effects Battery Mode, built-in diagnostic log center, iCloud Drive settings backup, and scoped app lock.
- **Full guide**: See [USAGE.en.md](../USAGE.en.md) for button locations, calculation rules, and troubleshooting.

</details>

<h2 id="local-dev">Local Development & Structure</h2>

| Path | Responsibility |
| --- | --- |
| `PodsStats/`, `PodsStatsWidgets/`, `PodsStatsWatch/` | iPhone / iPad app, home screen widgets, and Apple Watch companion (SwiftUI) |
| `PodsStatsPlatform/` | macOS & visionOS native window targets |
| `Shared/` | Shared Apple Liquid Glass UI, winter effects, device catalog, app lock, and stats engine |
| `server/web/` | Web workbench, audio catalog assets & lab tools (all Health parsing runs in a Web Worker) |
| `server/leaderboard.py` | Lightweight Python WSGI static server + SQLite opt-in leaderboard |
| `desktop/`, `android/` | Electron desktop wrappers (Windows / Linux) & native Android / Wear OS projects |
| `tools/`, `.github/workflows/` | Xcode project generation, cross-platform version checks, CI release & cleanup workflows |

```bash
# 1. Start the local Web preview at http://127.0.0.1:8765
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"

# 2. Verify cross-platform versions, JS/Python syntax & device catalog assets
python tools/check_repo.py

# 3. Generate and open the Xcode project on macOS
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

More docs: [Usage Guide](../USAGE.en.md) · [Build & Signing](../BUILD.en.md) · [Server Deployment](../DEPLOYMENT.en.md) · [Release Notes](../../RELEASE_NOTES.md) · [Contributing](../../CONTRIBUTING.md) · [Code of Conduct](../../CODE_OF_CONDUCT.md) · [Roadmap](../../TODO.md) · [Security](../../SECURITY.md)

## Credits & License

| Project / Library | Role | Details |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | Upstream origin | Rebuilt and expanded across all platforms in this repository |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | In-browser ZIP & streaming XML parser | See [NOTICE](../../server/web/vendor/NOTICE) |
| `ZIPFoundation` / `llama.cpp` | Apple ZIP extraction & local model inference | See [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | Cross-platform shell & UI icons | See [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) |

Original work and modifications in this repository are released under the [Non-Commercial License](../../LICENSE) (**strictly no commercial use of any kind**; personal, academic, and non-commercial use only). Brand trademarks and product reference imagery remain property of their respective owners. Metrics are informational only and do not constitute medical advice.

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date" alt="Matrtex/PodHours Star History">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours" alt="PodHours Contributors">
  </a>
</p>
