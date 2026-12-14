<div align="center">
  <img src="../images/logo-squircle.png" width="108" height="108" alt="PodHours / PodsStats 應用程式圖示">

  <h1>PodHours / PodsStats</h1>
  <h3>戴過多少小時耳機，一眼看清。</h3>
  <p>解析 Apple 健康匯出紀錄與本機耳機資料，呈現聆聽趨勢、每日習慣、裝置參數與安全音量。</p>

  <p>
    <a href="../BUILD.md"><img alt="全平台支援" src="https://img.shields.io/badge/全平台-Apple_·_Android_·_桌面_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours-PodsStats/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours-PodsStats?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours-PodsStats/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours-PodsStats/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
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
    <a href="https://podhours.daipai.dev/downloads"><strong>下載用戶端</strong></a> ·
    <a href="#preview">介面預覽</a> ·
    <a href="#getting-started">使用與下載</a> ·
    <a href="#local-dev">本機開發</a>
  </p>

  <br>

  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/workbench-hero-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/workbench-hero-light.png"><img src="../images/screenshots/web/workbench-hero-light.png" width="90%" alt="PodHours Workbench"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-today-light.png"><img src="../images/screenshots/ios/ios-today-light.png" width="23%" alt="PodsStats iPhone Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-overview-light.png"><img src="../images/screenshots/ios/ios-stats-overview-light.png" width="23%" alt="PodsStats iPhone Reports"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-devices-stage-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-devices-stage-light.png"><img src="../images/screenshots/ios/ios-devices-stage-light.png" width="23%" alt="PodsStats iPhone Devices"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-profile-settings-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-profile-settings-light.png"><img src="../images/screenshots/ios/ios-profile-settings-light.png" width="23%" alt="PodsStats iPhone Settings"></picture>
  <p><sub>網頁版 / 桌面端與原生 iPhone / iPhone Duo / iPad / iPod touch / Apple Watch 實機截圖 · 隨 GitHub 深淺模式自動切換銀白/深空灰 MacBook Pro、iPad 與 iPod touch、冰川藍/深空灰 iPhone 18 Pro Max 與 iPhone Duo 及原色鈦銀/深空黑 Apple Watch Ultra 3 · 原始健康資料僅於本機解析</sub></p>
</div>

---

<h2 id="preview">匯入健康壓縮檔，全維度看懂每天的聆聽習慣</h2>

支援 Apple 健康與華為/鴻蒙、三星、小米、OPPO、vivo、榮耀、Google 等多廠牌匯出檔（ZIP / XML / JSON / CSV），數秒呈現總覽趨勢、24 小時雷達分佈、雙耳機 PK 對決台，並支援本機 NPU / GPU / CPU 推論與多協定雲端 AI 對話分析。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-overview-light.png"><img src="../images/screenshots/web/report-overview-light.png" width="48%" alt="Overview & Calendar"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-habits-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-habits-light.png"><img src="../images/screenshots/web/report-habits-light.png" width="48%" alt="24h Radar & Habits"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-compare-light.png"><img src="../images/screenshots/web/report-compare-light.png" width="48%" alt="Headphone PK Showdown"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-ai-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-ai-light.png"><img src="../images/screenshots/web/report-ai-light.png" width="48%" alt="Local & Cloud AI Insights"></picture>
  <p><sub>上：總覽曲線與熱力日曆 · 24 小時節律與音量分佈 ｜ 下：雙耳機對決台 PK · 本機 NPU/GPU/CPU 與雲端多協定 AI 分析</sub></p>
</div>

## 把聆聽時長變成生活刻度、全彩勳章與分享海報

將累計分鐘數換算成黑膠專輯、跨洋航線與現場音樂會，解鎖 24 枚 Apple Watch 質感全彩聆聽成就勳章，支援熱力日曆單日明細下鑽、多比例聆聽人格海報與自願公開的週 / 月 / 年排行榜。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-fun-light.png"><img src="../images/screenshots/web/report-fun-light.png" width="48%" alt="Listening Time Machine & 24 Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/poster-share-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/poster-share-light.png"><img src="../images/screenshots/web/poster-share-light.png" width="48%" alt="Shareable Persona Poster"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/leaderboard-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/leaderboard-light.png"><img src="../images/screenshots/web/leaderboard-light.png" width="48%" alt="Opt-in Public Leaderboard"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/report-sessions-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/report-sessions-light.png"><img src="../images/screenshots/web/report-sessions-light.png" width="48%" alt="Calendar Daily Session Drill-down"></picture>
  <p><sub>上：聆聽時光機與 24 枚 Watch 質感勳章牆 · 多比例聆聽人格海報 ｜ 下：週 / 月 / 年公開榜單 · 熱力日曆單日配戴下鑽</sub></p>
</div>

## 十三套液態玻璃外觀，與全球十五大節日自動皮膚

內建跟隨系統與 12 套淺/深色 Apple 液態玻璃主題、液態玻璃通透度微調、預設開啟的冬季飄雪/結冰/頂部積雪特效，以及涵蓋聖誕夜、農曆春節、櫻花季、萬聖夜、國際音樂日等全球 15 大節日二級選單與依日期自動切換。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-festival-menu-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-festival-menu-light.png"><img src="../images/screenshots/web/theme-festival-menu-light.png" width="48%" alt="13 Themes & 15 Global Festivals Menu"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-christmas-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-christmas-light.png"><img src="../images/screenshots/web/theme-christmas-light.png" width="48%" alt="Winter Frost / Christmas Eve Tree"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-sakurafest-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-sakurafest-light.png"><img src="../images/screenshots/web/theme-sakurafest-light.png" width="48%" alt="Sakura Mist / Sakura Hanami"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/theme-spring-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/theme-spring-light.png"><img src="../images/screenshots/web/theme-spring-light.png" width="48%" alt="Mint Ice / Lunar New Year"></picture>
  <p><sub>上：配色搜尋與全球 15 大節日二級選單 · 淺色冬雪 / 深色聖誕夜聖誕樹 ｜ 下：淺色櫻花霧 / 深色櫻花花見季 · 淺色薄荷冰 / 深色農曆春節</sub></p>
</div>

## 1,777 款音訊裝置庫、耳機櫃、抽籤與參數橫評

收錄 19 類 1,777 款耳機與音訊輸出裝置、53 張透明實物圖與 110 份聲學檔案；支援「我的耳機櫃」歸檔備註、「🎲 今天戴哪副」情境輪盤抽籤，以及最多 3 款旗艦並排參數橫評。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-grid-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-grid-light.png"><img src="../images/screenshots/web/catalog-grid-light.png" width="48%" alt="1,777 Audio Device Directory"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-detail-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-detail-light.png"><img src="../images/screenshots/web/catalog-detail-light.png" width="48%" alt="Sony WH-1000XM6 Spec & Cabinet"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-roulette-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-roulette-light.png"><img src="../images/screenshots/web/catalog-roulette-light.png" width="48%" alt="Pick Today's Pair Roulette"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/catalog-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/catalog-compare-light.png"><img src="../images/screenshots/web/catalog-compare-light.png" width="48%" alt="3-Model Side-by-Side Spec Compare"></picture>
  <p><sub>上：1,777 款裝置目錄與篩選 · Sony WH-1000XM6 檔案與耳機櫃 ｜ 下：「今天戴哪副」輪盤抽籤 · 三款旗艦多維參數橫評</sub></p>
</div>

## 隨身聽音實驗室，護耳與聲學測試一應俱全

純 Web Audio 與原生 AudioEngine 零體積即時合成，提供 5 軌冬日音景混音台、360° 空間聲場盲測雷達、6k–20kHz 高頻聽力極限與聽覺年齡測驗、WHO 每日安全預算與降噪對比/耳塞貼合/除塵護理。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-lab-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-lab-light.png"><img src="../images/screenshots/web/tools-lab-light.png" width="48%" alt="5-Track Winter Soundscape Mixer"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-spatial-light.png"><img src="../images/screenshots/web/tools-spatial-light.png" width="48%" alt="360-Degree Spatial Blind-Test Radar"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-hearing-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-hearing-light.png"><img src="../images/screenshots/web/tools-hearing-light.png" width="48%" alt="High-Frequency Hearing Limit & WHO Budget"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/tools-anc-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/tools-anc-light.png"><img src="../images/screenshots/web/tools-anc-light.png" width="48%" alt="ANC Comparison & Live Audio Output"></picture>
  <p><sub>上：5 軌冬日音景混音台 · 360° 空間聲場盲測雷達 ｜ 下：高頻聽力極限與 WHO 安全預算 · 降噪對比評分與本機音訊輸出</sub></p>
</div>

## 依分頁細粒度應用程式鎖、異形螢幕適配與線上更新中心

應用程式鎖可依分頁自由勾選保護範圍；異形螢幕適配支援自動避讓、像素級滑桿微調與安全框預覽；全端支援直連 GitHub 探測自動下載更新與回退 Release、依主版本篩選更新日誌與脫敏環境 GitHub 意見回饋。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-applock-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-applock-light.png"><img src="../images/screenshots/web/feature-applock-light.png" width="48%" alt="Per-Tab App Lock Scope"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-display-insets-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-display-insets-light.png"><img src="../images/screenshots/web/feature-display-insets-light.png" width="48%" alt="Liquid Glass Translucency & Display Safe Area"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-changelog-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-changelog-light.png"><img src="../images/screenshots/web/feature-changelog-light.png" width="48%" alt="Online Changelog & Direct Update Check"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/web/feature-feedback-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/web/feature-feedback-light.png"><img src="../images/screenshots/web/feature-feedback-light.png" width="48%" alt="Sanitized GitHub Issue Feedback"></picture>
  <p><sub>上：依 5 個分頁勾選保護的應用程式鎖 · 通透度調節與異形螢幕安全框預覽 ｜ 下：線上更新日誌與直連自動更新 · 脫敏環境 GitHub 意見回饋</sub></p>
</div>

## iPhone 原生用戶端（PodsStats · iOS 26 液態玻璃）

原生 SwiftUI 用戶端完整同步全部 10 大趣味玩法、多協定雲端 AI 端點與直連檢查更新：涵蓋 LED 點陣時鐘、全球節日主題、星塵粒子舞台、聆聽時光機、24 枚 Watch 質感勳章、雙耳機 PK、年度報告、1,777 裝置庫、今天戴哪副、聽音實驗室 4 大件與 120 Hz ProMotion 最佳化。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-settings-cloudai-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-settings-cloudai-light.png"><img src="../images/screenshots/ios/ios-settings-cloudai-light.png" width="23%" alt="PodsStats Multi-Protocol Cloud AI"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-fun-light.png"><img src="../images/screenshots/ios/ios-stats-fun-light.png" width="23%" alt="PodsStats Listening Time Machine"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ios/ios-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ios/ios-stats-badges-light.png"><img src="../images/screenshots/ios/ios-stats-badges-light.png" width="23%" alt="PodsStats 24 Achievement Badges"></picture>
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
  <p><sub>上：多協定雲端 AI · 聆聽時光機 · 24 枚成就勳章 · 雙耳機 PK ｜ 中：年度報告 · 1,777 裝置目錄 · 今天戴哪副 · 線上更新日誌 ｜ 下：冬日音景混音 · 360° 空間聲場 · 高頻聽力極限 · WHO 安全預算</sub></p>
</div>

## iPhone Duo 闊摺疊螢幕適配（2026 展開態橫向雙欄）

針對 2026 款 iPhone Duo 7.8 吋闊摺疊展開內螢幕深入適配，原生橫向側邊欄與寬幅資料卡片、24 枚全彩成就勳章牆同螢幕呈現，兼顧摺疊攜帶性與大螢幕瀏覽效率。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/duo/duo-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/duo/duo-today-light.png"><img src="../images/screenshots/duo/duo-today-light.png" width="48%" alt="PodsStats iPhone Duo Unfolded Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/duo/duo-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/duo/duo-stats-badges-light.png"><img src="../images/screenshots/duo/duo-stats-badges-light.png" width="48%" alt="PodsStats iPhone Duo 24 Achievement Badges"></picture>
  <p><sub>左：iPhone Duo 闊摺疊橫向雙欄概覽 ｜ 右：全彩成就勳章牆（淺色冰川藍 / 深色深空灰鈦金屬中框）</sub></p>
</div>

## iPad 原生用戶端（iPad Pro 13-inch · 大螢幕多欄適配）

針對 iPadOS 寬螢幕與多工畫面深入適配，寬幅格線呈現今日概覽、統計趨勢、24 枚全彩成就勳章牆與 1,777 款裝置目錄，與 iPhone 共享 iCloud 偏好備份。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-today-light.png"><img src="../images/screenshots/ipad/ipad-today-light.png" width="48%" alt="PodsStats iPad Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-stats-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-stats-overview-light.png"><img src="../images/screenshots/ipad/ipad-stats-overview-light.png" width="48%" alt="PodsStats iPad Stats Overview"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-stats-badges-light.png"><img src="../images/screenshots/ipad/ipad-stats-badges-light.png" width="48%" alt="PodsStats iPad 24 Achievement Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/ipad/ipad-catalog-directory-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/ipad/ipad-catalog-directory-light.png"><img src="../images/screenshots/ipad/ipad-catalog-directory-light.png" width="48%" alt="PodsStats iPad 1,777 Device Directory"></picture>
  <p><sub>上：iPad 概覽大螢幕 · 統計趨勢總覽 ｜ 下：24 枚 Apple Watch 質感勳章牆 · 1,777 款音訊裝置目錄（淺色銀白 / 深色深空灰機身）</sub></p>
</div>

## Apple Watch 獨立腕錶端（watchOS 26 · 抬腕即看）

原生 watchOS 伴侶與獨立健康讀取雙引擎，抬腕即可查看今日配戴總時長、24 小時分佈、近 7 天趨勢、主力耳機占比與節日主題，並支援多款錶面複雜功能。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-home-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-home-light.png"><img src="../images/screenshots/watch/watch-home-light.png" width="23%" alt="PodsStats Apple Watch Home"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-today-light.png"><img src="../images/screenshots/watch/watch-today-light.png" width="23%" alt="PodsStats Apple Watch Today"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-week-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-week-light.png"><img src="../images/screenshots/watch/watch-week-light.png" width="23%" alt="PodsStats Apple Watch 7-Day Trends"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/watch/watch-devices-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/watch/watch-devices-light.png"><img src="../images/screenshots/watch/watch-devices-light.png" width="23%" alt="PodsStats Apple Watch Headphone Breakdown"></picture>
  <p><sub>左起：手錶主頁與節日主題 · 今日詳情與時段 · 近 7 天趨勢 · 耳機排行與分佈（淺色原色鈦銀 / 深色深空黑錶殼）</sub></p>
</div>

## iPod touch 經典專版（PodsStats Touch · iOS 15.0+）

專為 iPod touch（第 7 代 · iOS 15.8）4 吋緊湊螢幕、3.5mm 有線/藍牙音訊路由與輕量記憶體獨立建置，提供今日趨勢、1,777 款裝置目錄搜尋與多平台海報直分享。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/touch/touch-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/touch/touch-overview-light.png"><img src="../images/screenshots/touch/touch-overview-light.png" width="28%" alt="PodsStats iPod touch Overview"></picture>
  &nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="../images/screenshots/touch/touch-stats-dark.png"><source media="(prefers-color-scheme: light)" srcset="../images/screenshots/touch/touch-stats-light.png"><img src="../images/screenshots/touch/touch-stats-light.png" width="28%" alt="PodsStats iPod touch Stats & Directory"></picture>
  <p><sub>左：iPod touch 今日概覽與 3.5mm / 藍牙偵測 ｜ 右：累計統計與 1,777 款裝置搜尋（淺色銀白 / 深色深空灰機身）</sub></p>
</div>

---

<h2 id="getting-started">挑一個順手的版本開始</h2>

- **打開網頁直接用**：前往 [https://podhours.daipai.dev/](https://podhours.daipai.dev/)，在 iPhone「健康」App 右上角點選個人頭像 →「輸出所有健康資料」，將得到的 `export.zip` 或 `export.xml` 拖入頁面即可分析。
- **安裝對應裝置版本**：至 [GitHub Releases](https://github.com/Matrtex/PodHours-PodsStats/releases/latest) 挑選安裝包（完整建置方式與簽章說明見 [建置與發版文件](../BUILD.md)）：

| 裝置平台 | 安裝包／入口 | 資料來源與平台特色 |
| --- | --- | --- |
| **iPhone / iPad** | Release `.ipa` 或原始碼編譯 | 直讀 Apple 健康「耳機音量」、支援桌面小工具；Release 預設為 ad-hoc 簽章，需自行重簽以保留 HealthKit 權限 |
| **iPod touch (iOS 15+)** | `-ipod-touch-ios15-arm64-adhoc.ipa` 或原始碼編譯 | 專為第 7 代 iPod touch 4 吋小螢幕與 3.5mm 有線/藍牙路由打造的原生輕量用戶端（`PodsStatsTouch`） |
| **Apple Watch** | 隨 iOS 安裝包提供 | 自動同步 iPhone 今日與近 7 天摘要，支援錶面複雜功能 |
| **Mac** | `macos-arm64` / `macos-x86_64` `.dmg` | 原生 SwiftUI 視窗（ad-hoc 簽章）；拖入健康匯出檔生成報告，並支援匯入本機模型解讀 |
| **visionOS** | 原始碼編譯 | 原生空間計算視窗體驗 |
| **Windows** | `x86_64` (64-bit) & `x86` (32-bit) `-installer.exe` / `-portable.exe` | Electron 桌面版，完整提供匯出檔解析、系統音訊偵測與實驗室工具 |
| **Linux** | `-linux-x86_64-portable.AppImage` | Electron 免安裝可攜映像檔，開啟即用 |
| **Android / Wear OS** | `arm64-v8a` (64-bit) / `armeabi-v7a` (32-bit) / `universal` APK & `.aab` (`android`, `android-lite`, `wearos`) | 手機支援健康匯出檔解析與播放計時估算；手錶接收配對手機傳送的報告摘要 |

<details>
  <summary>展開查看 Apple 原生端（PodsStats）專屬功能與使用手冊</summary>

- **原生長駐體驗**：iPhone / iPad / Mac 原生 SwiftUI 用戶端提供「概覽」「統計」「裝置」「個人」四個分頁，內建 LED 點陣時鐘、24 小時點陣雷達、星塵粒子裝置舞台、步數／睡眠／體能訓練／心率交叉分析、個人紀錄、年度報告，以及基於 Apple Vision 的**本機智慧去背裁切編輯器**。
- **極簡省電與雲端備份**：支援大幅降低耗電發熱的「極簡省電模式」、內建診斷日誌中心、iCloud 雲碟自動備份外觀與整理偏好，以及支援獨立防護範圍的應用程式鎖。
- **各端操作對照**：想了解各平台按鈕位置、計算口徑或疑難排解，請參閱通俗版 [使用指南](../USAGE.md)。

</details>

<h2 id="local-dev">本機執行與專案結構</h2>

| 目錄／檔案 | 負責內容 |
| --- | --- |
| `apple/PodsStats/`、`apple/PodsStatsWidgets/`、`apple/PodsStatsWatch/` | iPhone / iPad 主程式、桌面小工具與 Apple Watch 伴侶（SwiftUI） |
| `apple/PodsStatsPlatform/` | macOS 與 visionOS 原生視窗適配 |
| `apple/Shared/` | 全 Apple 端共用的液態玻璃介面、冬季特效、裝置目錄、應用程式鎖與統計模組 |
| `server/web/` | 網頁工作台、裝置資料庫與聽音實驗室（所有健康檔案於瀏覽器 Web Worker 本機解析） |
| `server/leaderboard.py` | 輕量 Python WSGI 服務，提供網頁靜態檔案與 SQLite 公開排行榜 |
| `clients/desktop/`、`clients/android/` | Windows / Linux 採 Electron 封裝，Android / Wear OS 為原生工程 |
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

更多文件：[使用指南](../USAGE.md) · [建置與發版](../BUILD.md) · [伺服器部署說明](../DEPLOYMENT.md) · [更新日誌](../../RELEASE_NOTES.md) · [後續規劃](../../TODO.md) · [安全性說明](../../SECURITY.md) · [隱私聲明](../../PRIVACY.md)

## 致謝與授權

| 專案／元件 | 用途 | 說明與授權 |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | 原始基礎專案 | 本倉庫於此基礎上持續重構與全平台擴展 |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | 瀏覽器端 ZIP 與 XML 串流解析 | 詳見 [NOTICE](../../server/web/scripts/vendor/NOTICE) |
| `ZIPFoundation` / `llama.cpp` | Apple 端壓縮包解壓與本機模型推論 | 詳見 [第三方授權與免責聲明](../../THIRD_PARTY_LICENSES.md) |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | 跨平台封裝與介面圖示 | 詳見 [第三方授權與免責聲明](../../THIRD_PARTY_LICENSES.md) |

本專案原創與修改部分依 [非商業使用協議](../../LICENSE) 發布（**嚴禁任何形式的商用**，僅供個人學習、研究與非營利自用）；各品牌商標及公開產品外觀參考圖歸原廠商所有，統計結果僅供參考且不構成醫療建議。

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours-PodsStats&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours-PodsStats&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours-PodsStats&amp;type=Date" alt="Matrtex/PodHours-PodsStats Star 趨勢">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours-PodsStats/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours-PodsStats" alt="PodHours 貢獻者">
  </a>
</p>
