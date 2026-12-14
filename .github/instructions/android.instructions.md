---
applyTo: "clients/android/**"
---

# Android, Lite & Wear OS Coding Rules

- **Pure Native Zero-WebView**: All modules under `clients/android/` (phone `:app`, `:shared`, `:lite`, `:wear`) must remain 100% pure native Java with zero `android.webkit` / `androidx.webkit` dependencies (enforced by `tools/check_repo.py`).
- **Target SDKs & Style**: `clients/android/` uses `compileSdk 36`, `minSdk 23` (phone/lite) and `minSdk 28` (Wear OS `clients/android/wear/`), Java 17, 4-space indentation, LF line endings, `<= 600` lines per file, clear non-cryptic names (e.g. `IntCallback`, not `IntCb`), and Simplified Chinese Javadoc/comments.
- **32-bit Color Constants**: Never store `0xFF......` ARGB hex colors inside `float[]`/`float[][]` arrays (24-bit mantissa precision corrupts color ints); keep colors in dedicated `int[]`/`int` fields.
- **Wear OS**: `WatchHolidayHelper.java` provides offline Gregorian, `android.icu.util.ChineseCalendar`, and `android.icu.util.IslamicCalendar` detection plus custom vector ornaments. Keep XML strings synchronized between `values/` (English) and `values-zh-rCN/` (Simplified Chinese) across modules.
- **Accessibility**: Preserve `48dp` minimum touch target heights and Android accessibility headings (`setAccessibilityHeading(true)` on API 28+).
