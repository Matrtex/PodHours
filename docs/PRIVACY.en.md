# PodHours / PodsStats Privacy Policy

> Last updated: December 2026 · Applies to: iOS, iPadOS, macOS, visionOS, watchOS, Android, Android Lite, Wear OS, HarmonyOS NEXT, Windows, Linux, Web / PWA, WeChat / Alipay / Douyin Mini Programs, Quick App, and HarmonyOS Atomic Service.

PodHours / PodsStats is built on **Local-First Processing, User Ownership, and Minimal Optional Networking**. This policy transparently documents how data, local storage, on-device AI, optional network requests, and system permissions work across every platform.

---

## 1. Core Commitment: Raw Health Data Never Leaves Your Device

- **100% Local Parsing**: Whether reading directly from Apple HealthKit, Android Health Connect, HarmonyOS HealthServiceKit, local headphone playback tracking, or importing health archives (ZIP / XML / JSON / CSV) from Apple, Huawei, Samsung, Xiaomi, OPPO, vivo, Honor, or Google, **all raw health exports and individual listening sessions are parsed strictly on your device and never uploaded to any server**.
- **No Accounts, No Ads, No Trackers**: PodHours requires no account or login, integrates no third-party analytics or ad SDKs (no Google Analytics, Plausible, etc.), and uses zero cross-site tracking cookies.
- **100% On-Device AI**: Local AI insights (Apple Foundation Models / `llama.cpp`, WebGPU / WebNN / CPU, Windows NPU / Foundry Local / Ollama, and mobile on-device engines) run solely on your hardware and never send your health data to external cloud LLM APIs.

---

## 2. Optional Network Requests (Opt-In or User-Initiated Only)

Outside the four optional features below, all core statistics, device catalogs, and listening lab tools work completely offline:

| Feature | When Triggered | Data Transmitted | User Control |
| --- | --- | --- | --- |
| **Public Listening Leaderboard** | Only when you explicitly join or view the leaderboard | Your chosen nickname, an anonymous local token, and aggregated UTC week/month/year minutes (**no** headphone names, volume details, or raw files) | Completely opt-in; auto-sync can be toggled off and you can leave to delete your server entry at any time |
| **Online Changelog & Update Check** | When manually clicking "Check for Updates / Changelog" or with "Auto-check updates on launch" enabled | Read-only `GET` request to PodHours API / GitHub Releases API to fetch public release metadata (**no** device identifiers or health data attached) | Auto-check on launch can be disabled in Settings on every platform |
| **GitHub Issue Feedback** | Only when you actively choose "Open GitHub Issue" | Pre-fills your written summary plus sanitized runtime info (app version, OS, language/viewport) for your review before manual submission on GitHub | Strictly user-initiated |
| **iCloud Settings Backup (Apple Only)** | Only when you opt in on Apple platforms | App preferences (theme, daily goal, device aliases) stored in your personal Apple iCloud container | Can be disabled at any time in Settings |

---

## 3. Platform Permission Boundaries

- **HealthKit / Health Connect / HealthServiceKit**: Requested as **read-only** strictly for headphone audio exposure and optional correlated summaries (steps, sleep, workouts, heart rate). We never write or alter your system health store.
- **Bluetooth / Audio Output Detection**: Used only while in the foreground on device/tool views to detect connected headphones or read standard GATT battery level (`0x180F`); never used for background location tracking.
- **Biometrics & App Lock**: Face ID / Touch ID / Android BiometricPrompt and salted 4-digit PIN hashes stay strictly in your device's local Keychain / private storage.
- **Motion & Photos (On Demand)**: Used only for optional winter tilt effects, head-motion tests, saving share posters, or importing custom local device photos.
- **File Picker**: Reads only the specific export or local model file you explicitly select or drop into the app.

---

## 4. Your Data Rights & Controls

- **Delete Anytime**: Clear imported data inside the Web workbench (or clear site storage), or clear/uninstall the native app to wipe all local data immediately.
- **Leave Leaderboard**: Opting out removes your published ranking record from the leaderboard server immediately.
- **Open-Source Transparency**: All client and server code is publicly inspectable.

---

## 5. Non-Medical Disclaimer & Contact

- **Not Medical Advice**: Audio exposure stats, WHO safety budgets, high-frequency hearing tests, 360° spatial tests, and health correlation summaries are provided solely for personal awareness and ear-care reference, and **do not constitute medical diagnosis or clinical advice**.
- **Contact**: For privacy questions or security reports, please open an issue at [GitHub Issues](https://github.com/Matrtex/PodHours/issues) or refer to [SECURITY.md](../SECURITY.md).
