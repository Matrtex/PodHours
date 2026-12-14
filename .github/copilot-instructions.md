# PodHours / PodsStats — GitHub Copilot Repository Instructions

> Full Chinese engineering rules live in `AGENTS.md` and `docs/CONVENTIONS.md`. Always follow both.

## Project Overview
PodHours / PodsStats is a privacy-first, multi-platform headphone listening analytics suite and 1,777-device audio catalog licensed under a strict **Non-Commercial License** (`LICENSE`).
Original contributions and extensions are for personal, academic, and non-commercial use only (**no commercial sales, ads, IAP, paid apps, or commercial SaaS**).

### Repository Architecture (Strictly Categorized)
- `apple/` — Native Apple targets managed by root `project.yml`:
  - `apple/PodsStats/{App,Models,Services,Theme,Views/{Overview,Stats,Devices,Settings},Resources}` — iOS & iPadOS app (never place loose `.swift` files directly under `apple/PodsStats/`).
  - `apple/Shared/{Audio,Catalog,Insights,Security,System}` — Shared SwiftUI views, audio lab, catalog, AI insights, App Lock, and themes across Apple targets (never place loose `.swift` files directly under `apple/Shared/`).
  - `apple/PodsStatsPlatform/`, `apple/PodsStatsWatch/`, `apple/PodsStatsWidgets/`, `apple/Config/`, `apple/OfflineModel/`, `apple/Tests/`.
- `clients/` — Non-Apple clients:
  - `clients/android/` — 100% native Android app (zero WebView), `:shared`, `:lite`, and `:wear` (Wear OS).
  - `clients/desktop/` — Electron wrapper for Windows and Linux (`../../server/web` bundled as `extraResources`).
  - `clients/harmonyos/` — HarmonyOS NEXT ArkTS Stage-model project (`scripts/sync-web-assets.mjs` syncs `server/web`).
  - `clients/web/` — React 19 + Vite source (builds to `server/web/scripts/react-*.js` and prerenders `server/web/index.html`).
- `miniapps/` — Mini-programs & lightweight apps:
  - `miniapps/wechat/` (source of truth), `miniapps/alipay/` & `miniapps/douyin/` (auto-generated via `tools/build_miniapp_targets.py`), `miniapps/quickapp/`, `miniapps/harmonyos-atomic/`.
- `server/` — Python WSGI server (`leaderboard.py`, `releases.py`) and static workbench `server/web/` (only 5 root entry files + `styles/`, `scripts/`, `data/`, `images/`).
- `tools/` & `docs/` — Build, sync, convention gate (`tools/check_repo.py`), and bilingual documentation (`docs/CONVENTIONS.md`, `docs/readme/`).

## Mandatory Commands & Checks
Always run repository checks (including directory, LF, line-limit, and `project.yml` path gates) after any edit:
```bash
python tools/check_repo.py
```
When targeting a release version check:
```bash
python tools/check_repo.py --expected-version 3.3.0
```
Formatting commands (`.editorconfig`, `.prettierrc.json`, `pyproject.toml`):
- Python: `ruff format server tools && ruff check server tools`
- JS/JSX/CJS/MJS/CSS: `npx --yes prettier@3.5.3 --write <files>`
- All source comments must be written in concise Simplified Chinese, with a single-line module summary at the top of each source file. All source files must use LF endings and stay `<= 600` lines.

## Critical Cross-Platform Invariants
1. **Xcode Target Source Membership (`project.yml`)**:
   - `PodsStatsWatch` uses an explicit whitelist of `apple/Shared/` files (excluding `ThemePalettes.swift`, `WinterGlassEffects.swift`, etc.). Keep Watch holiday helpers self-contained inside `apple/PodsStatsWatch/PodsStatsWatchApp.swift`.
   - `PodsStatsWidgets` only bundles `ListeningSnapshot.swift`, `ListeningWidgetPresentation.swift`, and `ListeningActivityAttributes.swift` from `apple/Shared/Insights/`.
   - Minimum deployment targets are **iOS 16.0**, **watchOS 10.0**, **macOS 14.0**, **visionOS 1.0**. Gate newer APIs behind `#available(...)` and disambiguate `CGFloat.pi` inside `Canvas` math.
2. **Privacy & Leaderboard Rules**:
   - Never transmit sample report (`sampleMode: true`) totals to `/api/v2/entry` or `LeaderboardSync`.
   - Raw Health records must stay strictly local; leaderboard enrollment only uploads nickname and UTC period minutes, and auto-sync stays opt-in.
3. **Version Alignment & Localization**:
   - Keep versions synchronized across all 13 manifests checked by `tools/check_repo.py`, plus `RELEASE_NOTES.md`, `server/web/scripts/changelog-data.js`, `server/web/sw.js`, and `apple/Shared/System/BuiltInReleaseCatalog.swift`.
   - Keep UI copy translated across Web's 11 locales (`server/web/scripts/locales/`, `locale-fun.js`) and Apple's 33 `apple/PodsStats/Resources/*.lproj/Localizable.strings` files.
4. **Feedback Template Sync**:
   - In-app (`apple/Shared/System/FeedbackSupport.swift`) and Web (`server/web/scripts/feedback.js`) prefill `.github/ISSUE_TEMPLATE/feedback.yml` parameters (`template`, `title`, `kind`, `environment`, `feedback`).
5. **Non-Commercial Licensing Integrity**:
   - Never add monetization, ads, paywalls, analytics trackers, or commercial licensing text; preserve `LICENSE`, `PRIVACY.md`, `THIRD_PARTY_LICENSES.md`, and `server/web/scripts/vendor/NOTICE`.
