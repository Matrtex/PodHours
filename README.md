<div align="center">
  <img src="docs/images/logo-squircle.png" width="108" height="108" alt="PodHours / PodsStats 应用图标">

  <h1>PodHours / PodsStats</h1>
  <h3>戴过多少小时耳机，一眼看清。</h3>
  <p>解析 Apple 健康导出记录与本机耳机数据，呈现聆听趋势、每日习惯、设备参数与安全音量。</p>

  <p>
    <a href="docs/BUILD.md"><img alt="全平台" src="https://img.shields.io/badge/全平台-Apple_·_Android_·_桌面_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours-PodsStats/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours-PodsStats?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours-PodsStats/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours-PodsStats/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
    <a href="LICENSE"><img alt="非商业使用协议 · 禁止商用" src="https://img.shields.io/badge/许可协议-严禁任何形式商用-B45309?style=flat-square"></a>
  </p>

  <p>
    <strong>简体中文</strong> ·
    <a href="docs/readme/README.zh-TW.md">繁體中文</a> ·
    <a href="docs/readme/README.en.md">English</a> ·
    <a href="docs/readme/README.ja.md">日本語</a> ·
    <a href="docs/readme/README.ko.md">한국어</a> ·
    <a href="docs/readme/README.fr.md">Français</a> ·
    <a href="docs/readme/README.de.md">Deutsch</a> ·
    <a href="docs/readme/README.es.md">Español</a> ·
    <a href="docs/readme/README.pt-BR.md">Português (Brasil)</a> ·
    <a href="docs/readme/README.ru.md">Русский</a> ·
    <a href="docs/readme/README.ar.md">العربية</a>
  </p>

  <p>
    <a href="https://podhours.daipai.dev/"><strong>打开网页版</strong></a> ·
    <a href="https://podhours.daipai.dev/downloads"><strong>下载客户端</strong></a> ·
    <a href="#界面预览">界面预览</a> ·
    <a href="#选一个趁手的版本开始">使用与下载</a> ·
    <a href="#本地运行与仓库结构">本地开发</a>
  </p>

  <br>

  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/workbench-hero-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/workbench-hero-light.png"><img src="docs/images/screenshots/web/workbench-hero-light.png" width="90%" alt="PodHours Workbench"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-today-light.png"><img src="docs/images/screenshots/ios/ios-today-light.png" width="23%" alt="PodsStats iPhone Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-stats-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-stats-overview-light.png"><img src="docs/images/screenshots/ios/ios-stats-overview-light.png" width="23%" alt="PodsStats iPhone Reports"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-devices-stage-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-devices-stage-light.png"><img src="docs/images/screenshots/ios/ios-devices-stage-light.png" width="23%" alt="PodsStats iPhone Devices"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-profile-settings-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-profile-settings-light.png"><img src="docs/images/screenshots/ios/ios-profile-settings-light.png" width="23%" alt="PodsStats iPhone Settings"></picture>
  <p><sub>网页版 / 桌面端与原生 iPhone / iPhone Duo / iPad / iPod touch / Apple Watch 实机截图 · 随 GitHub 深浅模式自动切换银白/深空灰 MacBook Pro、iPad 与 iPod touch、冰川蓝/深空灰 iPhone 18 Pro Max 与 iPhone Duo 及原色钛银/深空黑 Apple Watch Ultra 3 · 原始健康数据仅在本机解析</sub></p>
</div>

---

<h2 id="界面预览">导入健康压缩包，全维度看懂每天的聆听习惯</h2>

支持 Apple 健康及华为/鸿蒙、三星、小米、OPPO、vivo、荣耀、Google 等多厂商导出包（ZIP / XML / JSON / CSV），几秒生成总览趋势、24 小时雷达分布、双耳机 PK 对决台，并支持本机 NPU / GPU / CPU 推理及自定义多协议云端 AI 对话分析。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/report-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/report-overview-light.png"><img src="docs/images/screenshots/web/report-overview-light.png" width="48%" alt="Overview & Calendar"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/report-habits-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/report-habits-light.png"><img src="docs/images/screenshots/web/report-habits-light.png" width="48%" alt="24h Radar & Habits"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/report-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/report-compare-light.png"><img src="docs/images/screenshots/web/report-compare-light.png" width="48%" alt="Headphone PK Showdown"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/report-ai-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/report-ai-light.png"><img src="docs/images/screenshots/web/report-ai-light.png" width="48%" alt="Local & Cloud AI Insights"></picture>
  <p><sub>上：总览曲线与热力日历 · 24 小时节律与音量分布 ｜ 下：双耳机对决台 PK · 本机 NPU/GPU/CPU 与多协议云端 AI 对话分析</sub></p>
</div>

## 把聆听时长变成生活刻度、全彩勋章与分享海报

将累计分钟数换算成黑胶专辑、跨洋航线与现场音乐会，解锁 24 枚 Apple Watch 质感全彩聆听成就勋章，支持热力日历单日明细下钻、多比例聆听人格分享海报以及自愿公开的周 / 月 / 年时长排行榜。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/report-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/report-fun-light.png"><img src="docs/images/screenshots/web/report-fun-light.png" width="48%" alt="Listening Time Machine & 24 Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/poster-share-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/poster-share-light.png"><img src="docs/images/screenshots/web/poster-share-light.png" width="48%" alt="Shareable Persona Poster"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/leaderboard-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/leaderboard-light.png"><img src="docs/images/screenshots/web/leaderboard-light.png" width="48%" alt="Opt-in Public Leaderboard"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/report-sessions-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/report-sessions-light.png"><img src="docs/images/screenshots/web/report-sessions-light.png" width="48%" alt="Calendar Daily Session Drill-down"></picture>
  <p><sub>上：聆听时光机与 24 枚 Watch 质感成就勋章墙 · 多比例聆听人格分享海报 ｜ 下：周 / 月 / 年公开榜单 · 热力日历单日佩戴下钻</sub></p>
</div>

## 十三套液态玻璃外观，与全球十五大节日自动皮肤

内置随系统切换及 12 套浅/深色 Apple 液态玻璃皮肤、可调节玻璃通透度、默认开启的冬季飘雪/冰裂纹/顶部积雪特效，以及涵盖圣诞夜、农历春节、樱花花见季、万圣夜、国际音乐日等全球 15 大节日二级菜单与按日期自动切换。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/theme-festival-menu-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/theme-festival-menu-light.png"><img src="docs/images/screenshots/web/theme-festival-menu-light.png" width="48%" alt="13 Themes & 15 Global Festivals Menu"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/theme-christmas-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/theme-christmas-light.png"><img src="docs/images/screenshots/web/theme-christmas-light.png" width="48%" alt="Winter Frost / Christmas Eve Tree"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/theme-sakurafest-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/theme-sakurafest-light.png"><img src="docs/images/screenshots/web/theme-sakurafest-light.png" width="48%" alt="Sakura Mist / Sakura Hanami"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/theme-spring-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/theme-spring-light.png"><img src="docs/images/screenshots/web/theme-spring-light.png" width="48%" alt="Mint Ice / Lunar New Year"></picture>
  <p><sub>上：配色搜索与全球 15 大节日二级菜单 · 浅色冬雪 / 深色圣诞夜圣诞树 ｜ 下：浅色樱花雾 / 深色樱花花见季 · 浅色薄荷冰 / 深色农历春节</sub></p>
</div>

## 1,777 款音频设备库、耳机柜、抽签与参数横评

收录 19 类 1,777 款耳机与音频输出设备、53 张透明实物图、110 份官方/综合声学档案；支持「我的耳机柜」归档备注、「🎲 今天戴哪副」场景轮盘抽签，以及最多 3 款旗舰参数并排横评。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/catalog-grid-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/catalog-grid-light.png"><img src="docs/images/screenshots/web/catalog-grid-light.png" width="48%" alt="1,777 Audio Device Directory"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/catalog-detail-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/catalog-detail-light.png"><img src="docs/images/screenshots/web/catalog-detail-light.png" width="48%" alt="Sony WH-1000XM6 Spec & Cabinet"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/catalog-roulette-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/catalog-roulette-light.png"><img src="docs/images/screenshots/web/catalog-roulette-light.png" width="48%" alt="Pick Today's Pair Roulette"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/catalog-compare-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/catalog-compare-light.png"><img src="docs/images/screenshots/web/catalog-compare-light.png" width="48%" alt="3-Model Side-by-Side Spec Compare"></picture>
  <p><sub>上：1,777 款设备目录与筛选 · Sony WH-1000XM6 档案与耳机柜 ｜ 下：「今天戴哪副」轮盘抽签 · 三款旗舰多维参数横评</sub></p>
</div>

## 随身听音实验室，护耳与声学测试一应俱全

纯 Web Audio 与原生 AudioEngine 零体积实时数学合成，提供 5 轨冬日音景混音台、360° 空间声场盲测雷达、6k–20kHz 高频听力极限与听觉年龄测验、WHO 每日安全预算计算器以及降噪对比/耳塞贴合/除尘护理。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/tools-lab-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/tools-lab-light.png"><img src="docs/images/screenshots/web/tools-lab-light.png" width="48%" alt="5-Track Winter Soundscape Mixer"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/tools-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/tools-spatial-light.png"><img src="docs/images/screenshots/web/tools-spatial-light.png" width="48%" alt="360-Degree Spatial Blind-Test Radar"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/tools-hearing-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/tools-hearing-light.png"><img src="docs/images/screenshots/web/tools-hearing-light.png" width="48%" alt="High-Frequency Hearing Limit & WHO Budget"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/tools-anc-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/tools-anc-light.png"><img src="docs/images/screenshots/web/tools-anc-light.png" width="48%" alt="ANC Comparison & Live Audio Output"></picture>
  <p><sub>上：5 轨冬日音景混音台 · 360° 空间声场盲测雷达 ｜ 下：高频听力极限与 WHO 安全预算 · 降噪对比评分与本机音频输出</sub></p>
</div>

## 按标签页细粒度应用锁、异形屏适配与在线更新中心

隐私与细节同样到位：应用锁支持按标签页自由勾选保护范围；异形屏适配兼顾自动避让与像素级滑块微调及安全框预览；全端支持直连 GitHub 探测自动下载更新（不可达自动回退 Release 页）、按主版本号筛选更新日志与脱敏 GitHub 意见反馈。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/feature-applock-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/feature-applock-light.png"><img src="docs/images/screenshots/web/feature-applock-light.png" width="48%" alt="Per-Tab App Lock Scope"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/feature-display-insets-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/feature-display-insets-light.png"><img src="docs/images/screenshots/web/feature-display-insets-light.png" width="48%" alt="Liquid Glass Translucency & Display Safe Area"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/feature-changelog-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/feature-changelog-light.png"><img src="docs/images/screenshots/web/feature-changelog-light.png" width="48%" alt="Online Changelog & Direct Update Check"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/feature-feedback-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/feature-feedback-light.png"><img src="docs/images/screenshots/web/feature-feedback-light.png" width="48%" alt="Sanitized GitHub Issue Feedback"></picture>
  <p><sub>上：按 5 个标签页勾选保护的应用锁 · 液态玻璃通透度调节与异形屏安全框预览 ｜ 下：在线更新日志与直连自动检查更新 · 脱敏环境 GitHub 意见反馈</sub></p>
</div>

## iPhone 原生客户端（PodsStats · iOS 26 液态玻璃）

原生 SwiftUI 客户端完整同步全部 10 大趣味玩法、多协议云端 AI 终结点与直连检查更新能力：覆盖 LED 点阵时钟、全球节日主题、星尘粒子设备舞台、聆听时光机、24 枚 Apple Watch 质感全彩勋章、双耳机 PK、年度报告、1,777 设备库、今天戴哪副抽签、听音实验室 4 大件、液态玻璃通透度调节与 120 Hz ProMotion 帧率优化。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-settings-cloudai-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-settings-cloudai-light.png"><img src="docs/images/screenshots/ios/ios-settings-cloudai-light.png" width="23%" alt="PodsStats Multi-Protocol Cloud AI"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-stats-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-stats-fun-light.png"><img src="docs/images/screenshots/ios/ios-stats-fun-light.png" width="23%" alt="PodsStats Listening Time Machine"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-stats-badges-light.png"><img src="docs/images/screenshots/ios/ios-stats-badges-light.png" width="23%" alt="PodsStats 24 Achievement Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-stats-pk-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-stats-pk-light.png"><img src="docs/images/screenshots/ios/ios-stats-pk-light.png" width="23%" alt="PodsStats Headphone Battle PK"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-stats-annual-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-stats-annual-light.png"><img src="docs/images/screenshots/ios/ios-stats-annual-light.png" width="23%" alt="PodsStats Annual Report"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-catalog-directory-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-catalog-directory-light.png"><img src="docs/images/screenshots/ios/ios-catalog-directory-light.png" width="23%" alt="PodsStats 1,777 Device Directory"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-catalog-roulette-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-catalog-roulette-light.png"><img src="docs/images/screenshots/ios/ios-catalog-roulette-light.png" width="23%" alt="PodsStats Daily Roulette"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-settings-changelog-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-settings-changelog-light.png"><img src="docs/images/screenshots/ios/ios-settings-changelog-light.png" width="23%" alt="PodsStats Live Changelog"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-lab-soundscape-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-lab-soundscape-light.png"><img src="docs/images/screenshots/ios/ios-lab-soundscape-light.png" width="23%" alt="PodsStats 5-Track Winter Soundscape"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-lab-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-lab-spatial-light.png"><img src="docs/images/screenshots/ios/ios-lab-spatial-light.png" width="23%" alt="PodsStats 360 Spatial Radar"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-lab-hearing-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-lab-hearing-light.png"><img src="docs/images/screenshots/ios/ios-lab-hearing-light.png" width="23%" alt="PodsStats Hearing Limit Test"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ios/ios-lab-who-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ios/ios-lab-who-light.png"><img src="docs/images/screenshots/ios/ios-lab-who-light.png" width="23%" alt="PodsStats WHO Safety Budget"></picture>
  <p><sub>上：多协议云端 AI · 聆听时光机 · 24 枚 Watch 质感勋章 · 双耳机 PK ｜ 中：年度报告 · 1,777 设备目录 · 今天戴哪副 · 在线更新日志 ｜ 下：冬日音景混音 · 360° 空间声场 · 高频听力极限 · WHO 安全预算</sub></p>
</div>

## iPhone Duo 阔折叠屏适配（2026 展开态横屏双栏）

针对 2026 款 iPhone Duo 7.8 英寸阔折叠展开内屏深度适配，原生横屏侧边栏与阔幅数据卡片、24 枚全彩成就勋章墙同屏展开，兼顾折叠便携与掌上大屏效率。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/duo/duo-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/duo/duo-today-light.png"><img src="docs/images/screenshots/duo/duo-today-light.png" width="48%" alt="PodsStats iPhone Duo Unfolded Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/duo/duo-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/duo/duo-stats-badges-light.png"><img src="docs/images/screenshots/duo/duo-stats-badges-light.png" width="48%" alt="PodsStats iPhone Duo 24 Achievement Badges"></picture>
  <p><sub>左：iPhone Duo 阔折叠横屏双栏概览 ｜ 右：8 列全彩成就勋章墙（浅色冰川蓝 / 深色深空灰钛金属中框）</sub></p>
</div>

## iPad 原生客户端（iPad Pro 13-inch · 大屏多栏适配）

针对 iPadOS 宽屏与分屏多任务深度适配，宽幅网格清晰呈现今日概览、趋势图表、24 枚全彩成就勋章墙与 1,777 款设备目录，与 iPhone 共享 iCloud 设置备份与全套听音实验室能力。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ipad/ipad-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ipad/ipad-today-light.png"><img src="docs/images/screenshots/ipad/ipad-today-light.png" width="48%" alt="PodsStats iPad Overview"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ipad/ipad-stats-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ipad/ipad-stats-overview-light.png"><img src="docs/images/screenshots/ipad/ipad-stats-overview-light.png" width="48%" alt="PodsStats iPad Stats Overview"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ipad/ipad-stats-badges-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ipad/ipad-stats-badges-light.png"><img src="docs/images/screenshots/ipad/ipad-stats-badges-light.png" width="48%" alt="PodsStats iPad 24 Achievement Badges"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/ipad/ipad-catalog-directory-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/ipad/ipad-catalog-directory-light.png"><img src="docs/images/screenshots/ipad/ipad-catalog-directory-light.png" width="48%" alt="PodsStats iPad 1,777 Device Directory"></picture>
  <p><sub>上：iPad 概览大屏 · 统计趋势总览 ｜ 下：24 枚 Apple Watch 质感勋章墙 · 1,777 款音频设备目录（浅色银白 / 深色深空灰机身）</sub></p>
</div>

## Apple Watch 独立腕表端（watchOS 26 · 抬腕即看）

原生 watchOS 伴侣与独立健康读取双引擎，抬腕即可浏览今日佩戴总时长、24 小时分布、近 7 天四视图趋势、主力耳机占比及节日主题表盘风格，并配套多款表盘复杂功能。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/watch/watch-home-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/watch/watch-home-light.png"><img src="docs/images/screenshots/watch/watch-home-light.png" width="23%" alt="PodsStats Apple Watch Home"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/watch/watch-today-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/watch/watch-today-light.png"><img src="docs/images/screenshots/watch/watch-today-light.png" width="23%" alt="PodsStats Apple Watch Today"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/watch/watch-week-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/watch/watch-week-light.png"><img src="docs/images/screenshots/watch/watch-week-light.png" width="23%" alt="PodsStats Apple Watch 7-Day Trends"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/watch/watch-devices-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/watch/watch-devices-light.png"><img src="docs/images/screenshots/watch/watch-devices-light.png" width="23%" alt="PodsStats Apple Watch Headphone Breakdown"></picture>
  <p><sub>左起：手表主页与节日主题 · 今日详情与时段 · 近 7 天趋势 · 耳机排行与分布（浅色原色钛银 / 深色深空黑表壳）</sub></p>
</div>

## iPod touch 经典专版（PodsStats Touch · iOS 15.0+）

专为 iPod touch（第 7 代 · iOS 15.8）4 英寸 320pt 紧凑屏幕、3.5mm 有线/蓝牙音频路由与轻量内存环境独立构建，完整提供今日趋势、1,777 款设备目录搜索与 9:16 社交海报直分享。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/touch/touch-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/touch/touch-overview-light.png"><img src="docs/images/screenshots/touch/touch-overview-light.png" width="28%" alt="PodsStats iPod touch Overview"></picture>
  &nbsp;&nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/touch/touch-stats-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/touch/touch-stats-light.png"><img src="docs/images/screenshots/touch/touch-stats-light.png" width="28%" alt="PodsStats iPod touch Stats & Directory"></picture>
  <p><sub>左：iPod touch 今日概览与 3.5mm / 蓝牙输出探测 ｜ 右：累计统计与 1,777 款设备搜索（浅色经典银白 / 深色深空灰机身）</sub></p>
</div>

---

## 选一个趁手的版本开始

- **打开网页直接用**：访问 [https://podhours.daipai.dev/](https://podhours.daipai.dev/)，在 iPhone「健康」App 右上角点个人头像 →「导出所有健康数据」，将得到的 `export.zip` 或 `export.xml` 拖入页面即可。
- **安装对应客户端**：前往 [GitHub Releases](https://github.com/Matrtex/PodHours-PodsStats/releases/latest) 按系统选择安装包（全部构建规则与自签说明见 [构建与发版](docs/BUILD.md)）：

| 设备平台 | 安装包 / 入口 | 数据来源与平台特点 |
| --- | --- | --- |
| **iPhone / iPad** | Release `.ipa` 或源码编译 | 直读 Apple 健康「耳机音频暴露」、桌面小组件；Release 默认 ad-hoc 签名，需自签保留 HealthKit 权限 |
| **iPod touch (iOS 15+)** | `-ipod-touch-ios15-arm64-adhoc.ipa` 或源码编译 | 专为第 7 代 iPod touch 4 英寸小屏与 3.5mm 有线/蓝牙路由打造的原生轻量客户端（`PodsStatsTouch`），支持 HealthKit、导入包与多平台海报直分享 |
| **Apple Watch** | 随 iOS 包附带 | 自动同步 iPhone 今日与近 7 天摘要，支持表盘复杂功能 |
| **Mac** | `macos-arm64` / `macos-x86_64` `.dmg` | 原生 SwiftUI 窗口（ad-hoc 签名）；拖入 Apple 健康导出包生成报告，支持导入本地模型解读 |
| **visionOS** | 源码编译 | 原生空间窗口体验 |
| **Windows** | `x86_64` (64-bit) & `x86` (32-bit) `-installer.exe` / `-portable.exe` | Electron 桌面端，支持导出包解析、系统公开音频检测及浏览器实验室全功能 |
| **Linux** | `-linux-x86_64-portable.AppImage` | Electron 免安装便携镜像，即点即用 |
| **Android / Wear OS** | `arm64-v8a` (64-bit) / `armeabi-v7a` (32-bit) / `universal` APK & `.aab` (`android`, `android-lite`, `wearos`) | 支持全厂商健康导出包（ZIP/XML/JSON/CSV）、本机耳机聆听持久化记录与 Android 14+ Health Connect 摘要；手表由配对手机推送报告摘要；同步提供 Google Play `.aab` |
| **HarmonyOS NEXT（鸿蒙）** | [clients/harmonyos/](clients/harmonyos/README.md) 源码构建 `.hap` | 原生 Stage 模型 ArkTS 工程，基于 `@kit.ArkWeb`、`@kit.AudioKit` 本机耳机记录与 `@kit.HealthServiceKit` 健康服务桥接 |

<details>
  <summary>查看 Apple 原生端（PodsStats）独有能力与各端功能对照</summary>

- **原生长时体验**：iPhone / iPad / Mac 原生 SwiftUI 客户端提供「概览」「统计」「设备」「个人」四个标签页，内置 LED 点阵时钟、24 小时点阵雷达、星尘粒子设备舞台、步数/睡眠/运动/心率交叉分析、个人纪录、年度报告，以及基于 Apple Vision 的**本机智能设备抠图编辑器**。
- **极简模式、隐私备份与跨端反馈日志**：提供大幅降能耗的「极简省电模式」、内置诊断日志中心、全端离线可读的「更新日志」、GitHub Issue 一键环境回传「意见反馈」、iCloud 云盘设置自动备份，以及支持独立锁定的应用锁保护。
- **各端按钮对应**：不确定某个按钮在哪里，或想弄清某一项指标如何计算，可直接翻看通俗版 [使用指南](docs/USAGE.md)。

</details>

## 本地运行与仓库结构

| 目录 / 文件 | 负责内容 |
| --- | --- |
| `apple/PodsStats/`、`apple/PodsStatsTouch/`、`apple/PodsStatsWidgets/`、`apple/PodsStatsWatch/` | iPhone / iPhone Duo / iPad 主程序、iPod touch (iOS 15+) 专版、桌面小组件与 Apple Watch 伴侣（SwiftUI） |
| `apple/PodsStatsPlatform/` | macOS 与 visionOS 原生窗口适配 |
| `apple/Shared/` | 全 Apple 端共用的液态玻璃样式、冬季特效、设备目录、应用锁与统计引擎 |
| `clients/web/`、`server/web/` | React 19 + Vite 前端组件源码，以及同步产出的静态工作台、PWA 轻应用、13 份样式与设备目录（健康文件解析全程在 Web Worker 内运行） |
| `server/leaderboard.py` | 轻量 Python WSGI 服务，托管网页静态资源与 SQLite 公开排行榜 |
| `clients/desktop/`、`clients/android/`、`clients/harmonyos/` | Windows / Linux Electron 封装、Android（零 WebView 纯原生主端 + `:lite` 轻应用 + Wear OS）及 HarmonyOS NEXT（ArkTS Stage 模型）原生工程 |
| `miniapps/wechat/`、`miniapps/{alipay,douyin}/`、`miniapps/quickapp/`、`miniapps/harmonyos-atomic/` | 微信小程序主工程与自动生成的支付宝/抖音小程序、安卓快应用联盟（Quick App）及鸿蒙元服务（含桌面万能卡片） |
| `tools/`、`.github/workflows/` | 项目生成、共享数据同步、跨端小程序转换、版本号检查与自动化发版/清理工作流 |

```bash
# 1. 本地快速预览网页端（打开 http://127.0.0.1:8765）
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"

# 2. 检查全端版本号、JS/Python 语法与设备资源库
python tools/check_repo.py

# 3. 在 macOS 上生成 Xcode 工程并打开
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

更多说明：[使用指南](docs/USAGE.md) · [构建与发版](docs/BUILD.md) · [服务器部署说明](docs/DEPLOYMENT.md) · [更新日志](RELEASE_NOTES.md) · [工程与代码规范](docs/CONVENTIONS.md) · [贡献指南](CONTRIBUTING.md) · [行为准则](CODE_OF_CONDUCT.md) · [后续规划](TODO.md) · [隐私声明](PRIVACY.md) · [安全说明](SECURITY.md)

## 致谢与许可

| 项目 / 组件 | 作用 | 说明与协议 |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | 原始基础项目 | 本仓库在此基础上持续重构与全端扩展 |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | 浏览器端 ZIP 与 XML 流式解析 | 详见 [NOTICE](server/web/scripts/vendor/NOTICE) |
| `ZIPFoundation` / `llama.cpp` | Apple 端压缩包解压与本地模型推理 | 详见 [第三方许可与免责声明](THIRD_PARTY_LICENSES.md) |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | 跨平台封装与界面图标 | 详见 [第三方许可与免责声明](THIRD_PARTY_LICENSES.md) |

本项目原创与修改部分遵循 [非商业使用协议](LICENSE) 发布（**严禁任何形式的商用**，仅限个人学习、研究与非营利自用）；各品牌商标与公开产品图归原厂商所有，统计数据仅供参考且不构成医疗建议。

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours-PodsStats&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours-PodsStats&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours-PodsStats&amp;type=Date" alt="Matrtex/PodHours-PodsStats Star 趋势">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours-PodsStats/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours-PodsStats" alt="PodHours 贡献者">
  </a>
</p>
