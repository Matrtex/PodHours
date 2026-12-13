# PodHours / PodsStats — GitHub Copilot Repository Instructions

## Project Overview
PodHours / PodsStats is a privacy-first, multi-platform Apple Health headphone listening analytics suite and 1,777-device audio catalog licensed under a strict **Non-Commercial License** (`LICENSE`).
Original contributions and extensions are for personal, academic, and non-commercial use only (**no commercial sales, ads, IAP, paid apps, or commercial SaaS**).

### Repository Architecture
- `server/leaderboard.py` + `server/web/` — Python WSGI server with SQLite leaderboard backend (`leaderboard.sqlite3`), static web workbench, Clean URL routes (`/catalog`, `/tools`, `/leaderboard`, `/report`), content-hashed `/assets/v-<hash>/` delivery, and 15 global festival themes.
- `desktop/` — Electron wrapper for Windows and Linux packaging (`server/web/` is bundled as `extraResources`).
- `Shared/` — Shared SwiftUI views, palettes, glass/snow shaders, festival calendars, headphone directory/specs loader, diagnostics, feedback, and release history across Apple targets.
- `PodsStats/` — iOS & iPadOS app (HealthKit reader, ZIP/XML import, BLE battery monitor, local GGUF inference via `llama.cpp`, Share Posters, App Lock, 33 `.lproj` localizations).
- `PodsStatsPlatform/` — macOS (`arm64` & `x86_64`) and visionOS native apps.
- `PodsStatsWatch/` — watchOS companion app (with offline festival calendar detection).
- `PodsStatsWidgets/` — iOS Home Screen Widgets & Live Activities.
- `android/` — Native Android WebView host (`MainActivity.java`) and Wear OS companion app (`android/wear/`).
- `tools/` — Project generator (`prepare_project.sh`), repository integrity validator (`check_repo.py`), release notes extractor (`extract_release_notes.py`).

## Mandatory Commands & Checks
Always run repository checks after any edit:
```bash
python tools/check_repo.py
```
When targeting a release version check:
```bash
python tools/check_repo.py --expected-version 3.1.0
```
If modifying JavaScript files under `server/web/` or `desktop/main.cjs`, verify syntax with:
```bash
node --check server/web/*.js
```
Never leave temporary `leaderboard.sqlite3` files in the git working tree after local web testing—always point `leaderboard.DATABASE` to a temporary directory.

## Critical Cross-Platform Invariants
1. **Xcode Target Source Membership (`project.yml`)**:
   - `PodsStatsWatch` explicitly excludes `Shared/ThemePalettes.swift` and `Shared/WinterGlassEffects.swift`. Keep Watch holiday helpers self-contained inside `PodsStatsWatch/PodsStatsWatchApp.swift`.
   - `PodsStatsWidgets` only bundles `ListeningSnapshot.swift`, `ListeningWidgetPresentation.swift`, and `ListeningActivityAttributes.swift` from `Shared/`. Never import `WinterGlassEffects` or `ThemePalettes` inside `PodsStatsWidgets/`.
   - Minimum deployment targets are **iOS 16.0**, **watchOS 10.0**, **macOS 14.0**, **visionOS 1.0**. Gate newer Foundation/SwiftUI APIs (e.g., `Calendar.Component.isLeapMonth`) behind `#available(iOS 17, macOS 14, watchOS 10, visionOS 1, *)` with fallbacks, and use explicit `CGFloat.pi` in `pow(sin(...), ...)` expressions so macOS/visionOS compilers never hit `.pi` overload ambiguity.
2. **Privacy & Leaderboard Rules**:
   - Never transmit sample report (`sampleMode: true`) totals to `/api/v2/entry` or `LeaderboardSync`.
   - Raw HealthKit records and ZIP/XML exports must stay strictly local; leaderboard enrollment only uploads user-confirmed nickname and UTC period minutes, and post-enrollment auto-sync must stay opt-in behind an explicit user toggle.
3. **Version Alignment & Localization**:
   - Keep app version synchronized across `project.yml`, `android/build.gradle`, `desktop/package.json`, `desktop/package-lock.json`, `server/web/index.html`, `RELEASE_NOTES.md`, `server/web/changelog.js`, and `Shared/ReleaseHistorySupport.swift`.
   - All new UI copy must be translated across Web's 11 locales (`locale.js`, `locale-fun.js`, `locale-extra.js`) and Apple's 33 `PodsStats/*.lproj/Localizable.strings` files without breaking syntax.
4. **Feedback Template Sync**:
   - In-app (`Shared/FeedbackSupport.swift`) and Web (`server/web/feedback.js`) prefill `.github/ISSUE_TEMPLATE/feedback.yml` query parameters (`template`, `title`, `kind`, `environment`, `feedback`). Keep field `id`s and dropdown option values synchronized.
5. **Non-Commercial Licensing Integrity**:
   - Never add monetization, ads, paywalls, analytics trackers, or commercial licensing text for original code; preserve `Non-Commercial License` notices alongside third-party open-source attributions (`THIRD_PARTY_LICENSES.md`, `server/web/vendor/NOTICE`).
