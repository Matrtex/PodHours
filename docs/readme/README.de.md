<div align="center">
  <img src="../images/logo-squircle.png" width="108" height="108" alt="PodHours / PodsStats App-Symbol">

  <h1>PodHours / PodsStats</h1>
  <h3>Jede Stunde mit Kopfhörern, klar auf einen Blick.</h3>
  <p>Analysiere Apple-Health-Exporte und lokale Audiodaten für Hörtrends, Tagesgewohnheiten, Gerätespezifikationen und sichere Lautstärkewerte.</p>

  <p>
    <a href="../BUILD.en.md"><img alt="Alle Plattformen" src="https://img.shields.io/badge/Plattformen-Apple_·_Android_·_Desktop_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
    <a href="../../LICENSE"><img alt="Nicht-kommerzielle Lizenz" src="https://img.shields.io/badge/Lizenz-Keine_kommerzielle_Nutzung-B45309?style=flat-square"></a>
  </p>

  <p>
    <a href="../../README.md">简体中文</a> ·
    <a href="README.zh-TW.md">繁體中文</a> ·
    <a href="README.en.md">English</a> ·
    <a href="README.ja.md">日本語</a> ·
    <a href="README.ko.md">한국어</a> ·
    <a href="README.fr.md">Français</a> ·
    <strong>Deutsch</strong> ·
    <a href="README.es.md">Español</a> ·
    <a href="README.pt-BR.md">Português (Brasil)</a> ·
    <a href="README.ru.md">Русский</a> ·
    <a href="README.ar.md">العربية</a>
  </p>

  <p>
    <a href="https://podhours.daipai.dev/"><strong>Web-App öffnen</strong></a> ·
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><strong>Downloads</strong></a> ·
    <a href="#preview">Vorschau</a> ·
    <a href="#getting-started">Erste Schritte</a> ·
    <a href="#local-dev">Lokale Entwicklung</a>
  </p>

  <br>

  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/workbench-hero-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/workbench-hero-light.png"><img src="../images/screenshots/web/workbench-hero-light.png" width="90%" alt="PodHours Workbench"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-today-light.png"><img src="../images/screenshots/ios/ios-today-light.png" width="23%" alt="PodsStats iPhone Today"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-overview-light.png"><img src="../images/screenshots/ios/ios-stats-overview-light.png" width="23%" alt="PodsStats iPhone Reports"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-devices-stage-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-devices-stage-light.png"><img src="../images/screenshots/ios/ios-devices-stage-light.png" width="23%" alt="PodsStats iPhone Devices"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-profile-settings-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-profile-settings-light.png"><img src="../images/screenshots/ios/ios-profile-settings-light.png" width="23%" alt="PodsStats iPhone Settings"></picture>
  <p><sub>Echte Web-/Desktop- & native iPhone-Screenshots (iOS 26 Liquid Glass) · Automatischer Hell/Dunkel-Wechsel (MacBook Pro Silber/Space Grau & iPhone 18 Pro Max Gletscherblau/Space Grau) · 100 % lokal</sub></p>
</div>

---

<h2 id="preview">Gesundheitsdaten importieren, jede Hörgewohnheit sofort verstehen</h2>

Unterstützt Apple Health sowie Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor & Google (ZIP/XML/JSON/CSV) mit Trendwellen, 24-Stunden-Radar, Kopfhörer-PK-Duell und lokaler NPU/GPU/CPU-KI-Auswertung ohne Cloud-Upload.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-overview-light.png"><img src="../images/screenshots/web/report-overview-light.png" width="48%" alt="Overview & Calendar"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-habits-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-habits-light.png"><img src="../images/screenshots/web/report-habits-light.png" width="48%" alt="24h Radar & Habits"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-compare-light.png"><img src="../images/screenshots/web/report-compare-light.png" width="48%" alt="Headphone PK Showdown"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-ai-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-ai-light.png"><img src="../images/screenshots/web/report-ai-light.png" width="48%" alt="Local On-Device AI Insights"></picture>
  <p><sub>Oben: Übersicht & Heatmap-Kalender · 24h-Radar & Lautstärke | Unten: Kopfhörer-PK-Duell · Lokale NPU/GPU/CPU-KI-Analyse</sub></p>
</div>

## Hörstunden als Lebensmaßstab, 12 Abzeichen & Share-Poster

Rechne Hörzeit in Vinyl-Alben, Langstreckenflüge und Konzerte um, schalte 12 farbige Abzeichen frei, prüfe Einzeltage im Kalender, exportiere Persona-Poster und tritt freiwilligen Bestenlisten bei.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-fun-light.png"><img src="../images/screenshots/web/report-fun-light.png" width="48%" alt="Listening Time Machine & 12 Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/poster-share-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/poster-share-light.png"><img src="../images/screenshots/web/poster-share-light.png" width="48%" alt="Shareable Persona Poster"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/leaderboard-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/leaderboard-light.png"><img src="../images/screenshots/web/leaderboard-light.png" width="48%" alt="Opt-in Public Leaderboard"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-sessions-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-sessions-light.png"><img src="../images/screenshots/web/report-sessions-light.png" width="48%" alt="Calendar Daily Session Drill-down"></picture>
  <p><sub>Oben: Zeitmaschine & 12 Abzeichen · Persona-Poster | Unten: Öffentliche Bestenliste · Tagesdetails im Kalender</sub></p>
</div>

## Dreizehn Liquid-Glass-Themes & 15 globale Feiertags-Skins

13 helle/dunkle Liquid-Glass-Themes, einklappbare Wintereffekte (Schnee, Eis, Schneekappen) und 15 internationale Feiertage (Weihnachten, Frühlingsfest, Sakura, Halloween…) mit automatischem Datumswechsel.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-festival-menu-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-festival-menu-light.png"><img src="../images/screenshots/web/theme-festival-menu-light.png" width="48%" alt="13 Themes & 15 Global Festivals Menu"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-christmas-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-christmas-light.png"><img src="../images/screenshots/web/theme-christmas-light.png" width="48%" alt="Winter Frost / Christmas Eve Tree"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-sakurafest-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-sakurafest-light.png"><img src="../images/screenshots/web/theme-sakurafest-light.png" width="48%" alt="Sakura Mist / Sakura Hanami"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-spring-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-spring-light.png"><img src="../images/screenshots/web/theme-spring-light.png" width="48%" alt="Mint Ice / Lunar New Year"></picture>
  <p><sub>Oben: Theme-Suche & 15 Feiertage · Winterschnee / Weihnachtsbaum | Unten: Sakura-Nebel / Hanami · Minzeis / Frühlingsfest</sub></p>
</div>

## 1.777 Audiogeräte, Kopfhörerschrank, Roulette & Datenvergleich

1.777 Modelle in 19 Kategorien mit 53 freigestellten Produktbildern und 110 Datenblättern, persönlicher Sammlung, Szenario-Roulette „Welches Paar heute?“ und 3-fach-Spezifikationsvergleich.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-grid-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-grid-light.png"><img src="../images/screenshots/web/catalog-grid-light.png" width="48%" alt="1,777 Audio Device Directory"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-detail-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-detail-light.png"><img src="../images/screenshots/web/catalog-detail-light.png" width="48%" alt="Sony WH-1000XM6 Spec & Cabinet"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-roulette-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-roulette-light.png"><img src="../images/screenshots/web/catalog-roulette-light.png" width="48%" alt="Pick Today's Pair Roulette"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-compare-light.png"><img src="../images/screenshots/web/catalog-compare-light.png" width="48%" alt="3-Model Side-by-Side Spec Compare"></picture>
  <p><sub>Oben: 1.777-Geräte-Katalog · Sony WH-1000XM6 Details & Schrank | Unten: Tages-Roulette · 3-Modelle-Vergleich</sub></p>
</div>

## Integriertes Hörlabor für Akustiktests & WHO-Gehörschutz

Echtzeitsynthese ohne Audio-Ballast: 5-Spur-Winter-Soundscape-Mixer, 360°-Raumklang-Radar, 6k–20kHz-Hochfrequenz-Höralterstest, WHO-Tagesbudget-Rechner sowie ANC-, Sitz- und Pflegetools.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-lab-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-lab-light.png"><img src="../images/screenshots/web/tools-lab-light.png" width="48%" alt="5-Track Winter Soundscape Mixer"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-spatial-light.png"><img src="../images/screenshots/web/tools-spatial-light.png" width="48%" alt="360-Degree Spatial Blind-Test Radar"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-hearing-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-hearing-light.png"><img src="../images/screenshots/web/tools-hearing-light.png" width="48%" alt="High-Frequency Hearing Limit & WHO Budget"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-anc-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-anc-light.png"><img src="../images/screenshots/web/tools-anc-light.png" width="48%" alt="ANC Comparison & Live Audio Output"></picture>
  <p><sub>Oben: 5-Spur-Wintermixer · 360°-Raumklang-Radar | Unten: Hochfrequenztest & WHO-Budget · ANC-Bewertung & Audioausgabe</sub></p>
</div>

## Tab-genaue App-Sperre, Notch-/Rundungs-Anpassung & Update-Center

Sperre gezielt einzelne Tabs, justiere Notch-, Punch-Hole- und Eckradien mit Live-Sicherheitsrahmen, nutze Online-Changelogs mit automatischer Update-Prüfung und anonymisiertes GitHub-Feedback.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-applock-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-applock-light.png"><img src="../images/screenshots/web/feature-applock-light.png" width="48%" alt="Per-Tab App Lock Scope"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-display-insets-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-display-insets-light.png"><img src="../images/screenshots/web/feature-display-insets-light.png" width="48%" alt="Display Notch & Corner Safe Area Preview"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-changelog-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-changelog-light.png"><img src="../images/screenshots/web/feature-changelog-light.png" width="48%" alt="Online Changelog & Auto Update Check"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-feedback-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-feedback-light.png"><img src="../images/screenshots/web/feature-feedback-light.png" width="48%" alt="Sanitized GitHub Issue Feedback"></picture>
  <p><sub>Oben: Tab-basierte App-Sperre · Notch-/Ecken-Slider & Rahmenvorschau | Unten: Online-Changelog & Update-Check · GitHub-Feedback</sub></p>
</div>

## Native iPhone-App (PodsStats · iOS 26 Liquid Glass)

Die native SwiftUI-App bietet alle 10 interaktiven Funktionen und Update-Prüfungen: LED-Matrix-Uhr, Feiertags-Themes, Partikel-Bühne, Zeitmaschine, 12 Abzeichen, Kopfhörer-PK, Jahresrückblick, Katalog, Roulette, 4 Hörlabor-Tools und 120-Hz-ProMotion.

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-today-festival-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-today-festival-light.png"><img src="../images/screenshots/ios/ios-today-festival-light.png" width="23%" alt="PodsStats Festival Theme"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-fun-light.png"><img src="../images/screenshots/ios/ios-stats-fun-light.png" width="23%" alt="PodsStats Listening Time Machine"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-badges-light.png"><img src="../images/screenshots/ios/ios-stats-badges-light.png" width="23%" alt="PodsStats 12 Achievement Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-pk-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-pk-light.png"><img src="../images/screenshots/ios/ios-stats-pk-light.png" width="23%" alt="PodsStats Headphone Battle PK"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-annual-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-annual-light.png"><img src="../images/screenshots/ios/ios-stats-annual-light.png" width="23%" alt="PodsStats Annual Report"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-catalog-directory-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-catalog-directory-light.png"><img src="../images/screenshots/ios/ios-catalog-directory-light.png" width="23%" alt="PodsStats 1,777 Device Directory"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-catalog-roulette-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-catalog-roulette-light.png"><img src="../images/screenshots/ios/ios-catalog-roulette-light.png" width="23%" alt="PodsStats Daily Roulette"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-settings-changelog-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-settings-changelog-light.png"><img src="../images/screenshots/ios/ios-settings-changelog-light.png" width="23%" alt="PodsStats Live Changelog"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-lab-soundscape-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-lab-soundscape-light.png"><img src="../images/screenshots/ios/ios-lab-soundscape-light.png" width="23%" alt="PodsStats 5-Track Winter Soundscape"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-lab-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-lab-spatial-light.png"><img src="../images/screenshots/ios/ios-lab-spatial-light.png" width="23%" alt="PodsStats 360 Spatial Radar"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-lab-hearing-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-lab-hearing-light.png"><img src="../images/screenshots/ios/ios-lab-hearing-light.png" width="23%" alt="PodsStats Hearing Limit Test"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-lab-who-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-lab-who-light.png"><img src="../images/screenshots/ios/ios-lab-who-light.png" width="23%" alt="PodsStats WHO Safety Budget"></picture>
  <p><sub>Oben: Feiertag · Zeitmaschine · 12 Abzeichen · PK-Duell | Mitte: Jahresrückblick · Katalog · Roulette · Changelog | Unten: Wintermixer · 360°-Radar · Hörgrenze · WHO-Budget</sub></p>
</div>

---

<h2 id="getting-started">Passende Variante auswählen</h2>

- **Direkt im Browser nutzen**: [https://podhours.daipai.dev/](https://podhours.daipai.dev/) öffnen. Auf dem iPhone in Apple Health oben rechts auf das Profilbild → **Alle Gesundheitsdaten exportieren** tippen und `export.zip` oder `export.xml` ablegen.
- **Native Clients herunterladen**: Alle Pakete unter [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) (Signierungshinweise in [BUILD.md](../BUILD.en.md)):

| Plattform | Paket / Zugang | Datenquelle & Besonderheiten |
| --- | --- | --- |
| **iPhone / iPad** | Release-`.ipa` oder Quellcode-Build | Direkter HealthKit-Zugriff auf Kopfhörer-Audiopegel & Widgets (Release-`.ipa` ist ad-hoc signiert und muss neu signiert werden) |
| **Apple Watch** | Im iOS-Build enthalten | Automatischer Abgleich von Tages- & 7-Tage-Übersichten plus Zifferblatt-Komplikationen |
| **Mac** | `macos-arm64` / `macos-x86_64` `.dmg` | Natives SwiftUI-Fenster (ad-hoc signiert), Export-Analyse & lokale LLM-Zusammenfassungen |
| **visionOS** | Aus Quellcode bauen | Native räumliche Fensteransicht |
| **Windows** | `-installer.exe` / `-portable.exe` | Electron-App mit lokaler Datei-Analyse, Systemaudio-Erkennung & komplettem Labor |
| **Linux** | `-linux-x86_64-portable.AppImage` | Portables Electron AppImage ohne Installation |
| **Android / Wear OS** | `-universal-release.apk` (`android` / `wearos`) | Smartphone analysiert Exporte & schätzt Wiedergabezeit; Uhr empfängt gekoppelte Berichte |

<details>
  <summary>Exklusive Funktionen der nativen Apple-App (PodsStats) & Handbuch</summary>

- **Natives Apple-Erlebnis**: Vier SwiftUI-Tabs (*Übersicht*, *Statistik*, *Geräte*, *Profil*) mit LED-Punktmatrix-Uhr, 24h-Radar, Partikel-Bühne, Verknüpfung mit Schritten, Schlaf, Trainings und Herzfrequenz, Jahresrückblick sowie **lokalem Apple-Vision-Freistellungsstudio**.
- **Energiesparmodus & Diagnose**: Aggressiver *Minimal-Effects*-Batteriesparmodus, Diagnoseprotokoll-Center, iCloud-Drive-Einstellungsbackup und App-Sperre.
- **Ausführliche Anleitung**: Siehe [USAGE.md](../USAGE.en.md) für Tastenbelegungen, Rechenregeln und Fehlerbehebung.

</details>

<h2 id="local-dev">Lokaler Start & Projektstruktur</h2>

| Pfad | Aufgabe |
| --- | --- |
| `apple/PodsStats/`, `apple/PodsStatsWidgets/`, `apple/PodsStatsWatch/` | iPhone-/iPad-App, Homescreen-Widgets und Apple-Watch-Begleiter (SwiftUI) |
| `apple/PodsStatsPlatform/` | Native macOS- & visionOS-Fenster |
| `apple/Shared/` | Gemeinsame Liquid-Glass-Oberfläche, Wintereffekte, Katalog, App-Sperre & Statistik-Engine |
| `server/web/` | Web-Oberfläche, Geräteressourcen & Hörlabor (Parsing läuft komplett im Web Worker) |
| `server/leaderboard.py` | Schlanker Python-WSGI-Server für statische Dateien und das SQLite-Ranking |
| `clients/desktop/`, `clients/android/` | Electron-Wrapper (Windows / Linux) & native Android-/Wear-OS-Projekte |
| `tools/`, `.github/workflows/` | Xcode-Projektgenerierung, Versionsabgleich, Release- und Cleanup-Workflows |

```bash
# 1. Lokale Web-Vorschau starten (http://127.0.0.1:8765)
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"

# 2. Versionen über alle Plattformen, JS/Python-Syntax & Gerätedaten prüfen
python tools/check_repo.py

# 3. Xcode-Projekt unter macOS erzeugen und öffnen
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

Weitere Dokumente: [Benutzerhandbuch](../USAGE.en.md) · [Build & Signierung](../BUILD.en.md) · [Server-Deployment](../DEPLOYMENT.en.md) · [Versionshinweise](../../RELEASE_NOTES.md) · [Roadmap](../../TODO.md) · [Sicherheit](../../SECURITY.md) · [Datenschutz](../PRIVACY.en.md)

## Danksagungen & Lizenz

| Projekt / Bibliothek | Rolle | Details & Lizenz |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | Ursprungsprojekt | Grundlage für diesen plattformübergreifenden Neuaufbau |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | Browser-ZIP-Entpacker & Streaming-XML-Parser | Siehe [NOTICE](../../server/web/scripts/vendor/NOTICE) |
| `ZIPFoundation` / `llama.cpp` | ZIP-Entpackung & lokale Modell-Inferenz unter Apple | Siehe [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | Plattform-Shells & UI-Symbole | Siehe [THIRD_PARTY_LICENSES.md](../../THIRD_PARTY_LICENSES.md) |

Eigener Code und Anpassungen dieses Repositorys unterliegen der [Nicht-kommerziellen Lizenz](../../LICENSE) (**jegliche kommerzielle Nutzung ist streng untersagt**; nur für persönliche, akademische und nicht-kommerzielle Zwecke). Markenrechte und Produktabbildungen verbleiben bei den jeweiligen Herstellern; Auswertungen dienen nur zur Orientierung und ersetzen keine medizinische Beratung.

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date" alt="Matrtex/PodHours Star-Verlauf">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours" alt="PodHours Mitwirkende">
  </a>
</p>
