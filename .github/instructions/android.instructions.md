---
applyTo: "android/**"
---

# Android & Wear OS Coding Rules

- **Target SDKs**: `android/` uses `compileSdk 36`, `minSdk 23` (phone) and `minSdk 28` (Wear OS `android/wear/`), Java 17. Avoid Java syntax or APIs beyond Java 17 / declared SDK baselines.
- **32-bit Color Constants**: Never store `0xFF......` ARGB hex colors inside `float[]`/`float[][]` arrays (24-bit mantissa precision corrupts color ints); keep colors in dedicated `int[]`/`int` fields.
- **Android / WebView Bridge**: `MainActivity.java` mirrors live theme metadata from Web `PodHoursAppearance.postMessage`. Use table-driven palette mappings (`FestivalChrome`) for all 15 festival slugs across dialogs and system chrome.
- **Wear OS**: `WatchHolidayHelper.java` provides offline Gregorian, `android.icu.util.ChineseCalendar`, and `android.icu.util.IslamicCalendar` detection plus custom vector ornaments. Keep XML strings synchronized between `values/` (English) and `values-zh-rCN/` (Simplified Chinese) in both phone and wear resources.
- **Accessibility**: Preserve `48dp` minimum touch target heights and Android accessibility headings (`setAccessibilityHeading(true)` on API 28+).
