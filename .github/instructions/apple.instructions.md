---
applyTo: "PodsStats/**,PodsStatsPlatform/**,PodsStatsWatch/**,PodsStatsWidgets/**,Shared/**,project.yml"
---

# Apple Platforms Coding Rules (iOS, iPadOS, macOS, visionOS, watchOS, Widgets)

- **Target Isolation**: Check `project.yml` before calling types declared in `Shared/` across targets. Specifically, `PodsStatsWatch` and `PodsStatsWidgets` cannot reference `ThemePalettes.swift` or `WinterGlassEffects.swift`.
- **Platform Guards**:
  - Wrap `UIImpactFeedbackGenerator`, `.navigationBarTitleDisplayMode(...)`, `UIDevice`, and UIKit-only imports inside `#if os(iOS)` or `#if canImport(UIKit)`.
  - Maintain compatibility down to iOS 16.0 (`project.yml`): guard iOS 17+ APIs such as `.isLeapMonth` with `if #available(iOS 17, macOS 14, watchOS 10, visionOS 1, *)`.
  - Disambiguate `CGFloat.pi` inside `Canvas` math calls (`pow`, `sin`, `cos`) so macOS and visionOS builds pass `swift-frontend`.
- **Performance & Thermals**: Avoid heavy real-time `.ultraThinMaterial` overlays inside long scrolling `LazyVStack`/`List` items; respect `minimalEffects`, `accessibilityReduceTransparency`, `accessibilityReduceMotion`, and `ThemeChoice.current.resolvedEffective.isWintry`.
- **Localization**: Wrap user-facing strings in `L10n.text("...")` / `L10n.format("...")` and register keys across all 33 `PodsStats/*.lproj/Localizable.strings` bundles.
- **Accessibility**: Every interactive ornament or icon-only control must carry clear VoiceOver labels/hints, and decorative artwork must use `.accessibilityHidden(true)`.
