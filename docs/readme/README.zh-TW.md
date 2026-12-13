<div align="center">
  <img src="../images/logo-squircle.png" width="108" height="108" alt="PodHours / PodsStats 應用程式圖示">

  <h1>PodHours / PodsStats</h1>
  <h3>戴過多少小時耳機，一眼看清。</h3>
  <p>解析 Apple 健康匯出紀錄與本機耳機資料，呈現聆聽趨勢、每日習慣、裝置參數與安全音量。</p>

  <p>
    <a href="../BUILD.md"><img alt="全平台支援" src="https://img.shields.io/badge/全平台-Apple_·_Android_·_桌面_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
    <a href="../../LICENSE"><img alt="非商業使用協議 · 禁止任何商用" src="https://img.shields.io/badge/授權協議-嚴禁任何形式商用-B45309?style=flat-square"></a>
  </p>

  <p>
    <a href="../../README.md">简体中文</a> ·
    <strong>繁體中文</strong> ·
    <a href="README.en.md">English</a> ·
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
    <a href="https://podhours.daipai.dev/"><strong>開啟網頁版</strong></a> ·
    <a href="https://matrtex.github.io/PodHours-PodsStats/"><strong>GitHub Pages</strong></a> ·
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><strong>下載用戶端</strong></a> ·
    <a href="#preview">介面預覽</a> ·
    <a href="#getting-started">使用與下載</a> ·
    <a href="#local-dev">本機開發</a>
  </p>

  <br>

  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/workbench-hero-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/workbench-hero-light.png"><img src="../images/screenshots/web/workbench-hero-light.png" width="90%" alt="PodHours 網頁版與桌面端工作台介面"></picture>
  <p><sub>網頁版與桌面端（Windows / Linux 用戶端介面相同）實機截圖 · 原始健康資料僅於目前裝置本機解析，不上傳伺服器</sub></p>
</div>

---

<h2 id="preview">匯入健康壓縮檔，幾秒看清每天聽了多久</h2>

從 iPhone「健康」App 匯出 `export.zip` 或 `export.xml`，直接拖進視窗就能算出總聆聽時長、日均曲線、聆聽熱力月曆與近期配戴紀錄；手邊沒有健康檔案時，也可一鍵載入 **180 天範例報告**搶先體驗。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-overview-light.png"><img src="../images/screenshots/web/report-overview-light.png" width="48%" alt="PodHours 總覽報告、趨勢曲線與聆聽熱力月曆"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-fun-light.png"><img src="../images/screenshots/web/report-fun-light.png" width="48%" alt="聆聽時光機、12 枚成就勳章與雙耳機對決台"></picture>
  <p><sub>左：總覽指標、波浪趨勢與熱力月曆（極光白主題） · 右：聆聽時光機、成就勳章與雙耳機對比（午夜星海主題）</sub></p>
</div>

## 十三套外觀與分享海報，怎麼順眼怎麼來

內建隨系統切換與 12 套淺色／深色 Apple 液態玻璃主題，搭配可自由開關的雪花飄落、視窗積雪與冰裂紋點綴；你可以把統計匯出成多種比例的聆聽人格海報，或以暱稱自願參與每週、每月、每年的公開排行榜。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/poster-share-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/poster-share-light.png"><img src="../images/screenshots/web/poster-share-light.png" width="48%" alt="PodHours 聆聽人格多比例分享海報彈窗"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/leaderboard-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/leaderboard-light.png"><img src="../images/screenshots/web/leaderboard-light.png" width="48%" alt="PodHours 週月年公開排行榜"></picture>
  <p><sub>左：聆聽人格多比例分享海報（暮色靛藍主題） · 右：週／月／年公開榜單與隱私提示（森苔青主題）</sub></p>
</div>

## 音訊裝置目錄與隨身聽音實驗室

收錄 **19 類、1,777 款**有線／無線耳機及各類音訊輸出裝置，內建 **53 張**透明背景實物圖、**110 款**精選產品規格與 **39 筆**系列參數檔案，並支援「我的耳機櫃」收藏整理；工具區同時提供 360° 空間聲場盲測、高頻聽覺極限掃頻、耳塞密合測試與瀏覽器 Web Audio 即時合成的冬日白噪音混音台。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-grid-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-grid-light.png"><img src="../images/screenshots/web/catalog-grid-light.png" width="48%" alt="PodHours 1,777 款音訊裝置目錄與篩選檢視"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-detail-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-detail-light.png"><img src="../images/screenshots/web/catalog-detail-light.png" width="48%" alt="Sony WH-1000XM6 裝置詳情與聲學參數彈窗"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-lab-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-lab-light.png"><img src="../images/screenshots/web/tools-lab-light.png" width="48%" alt="Web Audio 專注白噪音與冬日音景混音台"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-spatial-light.png"><img src="../images/screenshots/web/tools-spatial-light.png" width="48%" alt="360° 空間聲場盲測雷達工具"></picture>
  <p><sub>上：音訊裝置目錄篩選（冰川雪青）與型號參數卡片 · 下：專注冬日音景混音台（冰川藍）與 360° 空間聲場盲測（琥珀落日）</sub></p>
</div>

## iPhone 原生用戶端（PodsStats · iOS 26 液態玻璃）

原生 SwiftUI 用戶端依「今天、統計、裝置、個人」四個分頁組織體驗，內建 **LED 點陣時鐘**、聖誕樹與多節日主題、**iOS 26 液態玻璃**浮動底欄、發光平滑波浪趨勢圖、**星塵粒子裝置舞台**、120 Hz 高刷新率開關與診斷日誌中心。

<div align="center">
  <a href="../images/screenshots/ios/ios-today-christmas.png"><img src="../images/screenshots/ios/ios-today-christmas.png" width="23%" alt="PodsStats iPhone 今天頁面與聖誕夜主題"></a>
  &nbsp;
  <a href="../images/screenshots/ios/ios-stats-christmas.png"><img src="../images/screenshots/ios/ios-stats-christmas.png" width="23%" alt="PodsStats iPhone 統計報表與趨勢曲線"></a>
  &nbsp;
  <a href="../images/screenshots/ios/ios-devices-aurora.png"><img src="../images/screenshots/ios/ios-devices-aurora.png" width="23%" alt="PodsStats iPhone 裝置舞台與極光墨主題"></a>
  &nbsp;
  <a href="../images/screenshots/ios/ios-profile-frost.png"><img src="../images/screenshots/ios/ios-profile-frost.png" width="23%" alt="PodsStats iPhone 個人設定與冰川藍淺色主題"></a>
  <p><sub>由左至右：今天概覽（聖誕夜 · 聖誕樹與 LED 時鐘） · 統計趨勢（聖誕夜） · 裝置舞台（極光墨 · 星塵粒子環） · 個人設定（冰川藍淺色液態玻璃）</sub></p>
</div>

> **截圖來源說明**：本頁網頁版與桌面端截圖皆直接擷取自實際執行的瀏覽器／Electron 工作台，並配上 **2026 款 OLED MacBook Pro（淺色模式銀白 / 深色模式太空灰 · 藥丸動態島）** 硬體外框；iPhone 原生端截圖來自 Xcode iOS 26 模擬器執行原生 `PodsStats` SwiftUI App 的真實擷取，並配上 **iPhone 18 Pro Max（淺色模式冰川藍 / 深色模式太空灰）** 硬體外框。尚未補齊實機畫面之 Wear OS／HarmonyOS 等獨立裝置皆不跨端借圖替代。

---

<h2 id="getting-started">挑一個順手的版本開始</h2>

- **打開網頁直接用**：前往 [https://podhours.daipai.dev/](https://podhours.daipai.dev/)，在 iPhone「健康」App 右上角點選個人頭像 →「輸出所有健康資料」，將得到的 `export.zip` 或 `export.xml` 拖入頁面即可分析。
- **安裝對應裝置版本**：至 [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) 挑選安裝包（完整建置方式與簽章說明見 [建置與發版文件](../BUILD.md)）：

| 裝置平台 | 安裝包／入口 | 資料來源與平台特色 |
| --- | --- | --- |
| **iPhone / iPad** | Release `.ipa` 或原始碼編譯 | 直讀 Apple 健康「耳機音量」、支援桌面小工具；Release 預設為 ad-hoc 簽章，需自行重簽以保留 HealthKit 權限 |
| **Apple Watch** | 隨 iOS 安裝包提供 | 自動同步 iPhone 今日與近 7 天摘要，支援錶面複雜功能 |
| **Mac** | `macos-arm64` / `macos-x86_64` `.dmg` | 原生 SwiftUI 視窗（ad-hoc 簽章）；拖入健康匯出檔生成報告，並支援匯入本機模型解讀 |
| **visionOS** | 原始碼編譯 | 原生空間計算視窗體驗 |
| **Windows** | `-installer.exe` / `-portable.exe` | Electron 桌面版，完整提供匯出檔解析、系統音訊偵測與實驗室工具 |
| **Linux** | `-linux-x86_64-portable.AppImage` | Electron 免安裝可攜映像檔，開啟即用 |
| **Android / Wear OS** | `android` / `wearos` `-universal-release.apk` | 手機支援健康匯出檔解析與播放計時估算；手錶接收配對手機傳送的報告摘要 |

<details>
  <summary>展開查看 Apple 原生端（PodsStats）專屬功能與使用手冊</summary>

- **原生長駐體驗**：iPhone / iPad / Mac 原生 SwiftUI 用戶端提供「今天」「統計」「裝置」「個人」四個分頁，內建 LED 點陣時鐘、24 小時點陣雷達、星塵粒子裝置舞台、步數／睡眠／體能訓練／心率交叉分析、個人紀錄、年度報告，以及基於 Apple Vision 的**本機智慧去背裁切編輯器**。
- **極簡省電與雲端備份**：支援大幅降低耗電發熱的「極簡省電模式」、內建診斷日誌中心、iCloud 雲碟自動備份外觀與整理偏好，以及支援獨立防護範圍的應用程式鎖。
- **各端操作對照**：想了解各平台按鈕位置、計算口徑或疑難排解，請參閱通俗版 [使用指南](../USAGE.md)。

</details>

<h2 id="local-dev">本機執行與專案結構</h2>

| 目錄／檔案 | 負責內容 |
| --- | --- |
| `PodsStats/`、`PodsStatsWidgets/`、`PodsStatsWatch/` | iPhone / iPad 主程式、桌面小工具與 Apple Watch 伴侶（SwiftUI） |
| `PodsStatsPlatform/` | macOS 與 visionOS 原生視窗適配 |
| `Shared/` | 全 Apple 端共用的液態玻璃介面、冬季特效、裝置目錄、應用程式鎖與統計模組 |
| `server/web/` | 網頁工作台、裝置資料庫與聽音實驗室（所有健康檔案於瀏覽器 Web Worker 本機解析） |
| `server/leaderboard.py` | 輕量 Python WSGI 服務，提供網頁靜態檔案與 SQLite 公開排行榜 |
| `desktop/`、`android/` | Windows / Linux 採 Electron 封裝，Android / Wear OS 為原生工程 |
| `tools/`、`.github/workflows/` | 專案產生工具、全端版本號一致檢查與自動化發版／清理流程 |

```bash
# 1. 本機快速啟動網頁版預覽（瀏覽 http://127.0.0.1:8765）
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"

# 2. 檢查全端版本號、JS/Python 語法與裝置資源庫
python tools/check_repo.py

# 3. 於 macOS 產生 Xcode 專案並開啟
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

更多文件：[使用指南](../USAGE.md) · [建置與發版](../BUILD.md) · [伺服器部署說明](../DEPLOYMENT.md) · [更新日誌](../../RELEASE_NOTES.md) · [後續規劃](../../TODO.md) · [安全性說明](../../SECURITY.md)

## 致謝與授權

| 專案／元件 | 用途 | 說明與授權 |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | 原始基礎專案 | 本倉庫於此基礎上持續重構與全平台擴展 |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | 瀏覽器端 ZIP 與 XML 串流解析 | 詳見 [NOTICE](../../server/web/vendor/NOTICE) |
| `ZIPFoundation` / `llama.cpp` | Apple 端壓縮包解壓與本機模型推論 | 詳見 [第三方授權與免責聲明](../../THIRD_PARTY_LICENSES.md) |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | 跨平台封裝與介面圖示 | 詳見 [第三方授權與免責聲明](../../THIRD_PARTY_LICENSES.md) |

本專案原創與修改部分依 [非商業使用協議](../../LICENSE) 發布（**嚴禁任何形式的商用**，僅供個人學習、研究與非營利自用）；各品牌商標及公開產品外觀參考圖歸原廠商所有，統計結果僅供參考且不構成醫療建議。

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date" alt="Matrtex/PodHours Star 趨勢">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours" alt="PodHours 貢獻者">
  </a>
</p>
