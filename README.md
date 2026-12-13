<div align="center">
  <img src="docs/images/logo-squircle.png" width="108" height="108" alt="PodHours / PodsStats 应用图标">

  <h1>PodHours / PodsStats</h1>
  <h3>戴过多少小时耳机，一眼看清。</h3>
  <p>解析 Apple 健康导出记录与本机耳机数据，呈现聆听趋势、每日习惯、设备参数与安全音量。</p>

  <p>
    <a href="docs/BUILD.md"><img alt="全平台" src="https://img.shields.io/badge/全平台-Apple_·_Android_·_桌面_·_Web-34424F?style=flat-square"></a>
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours?style=flat-square&amp;color=27796C"></a>
    <a href="https://github.com/Matrtex/PodHours/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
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
    <a href="https://matrtex.github.io/PodHours-PodsStats/"><strong>GitHub Pages</strong></a> ·
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><strong>下载客户端</strong></a> ·
    <a href="#界面预览">界面预览</a> ·
    <a href="#选一个趁手的版本开始">使用与下载</a> ·
    <a href="#本地运行与仓库结构">本地开发</a>
  </p>

  <br>

  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/workbench-hero-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/workbench-hero-light.png"><img src="docs/images/screenshots/web/workbench-hero-light.png" width="90%" alt="PodHours 网页端与桌面端工作台界面"></picture>
  <p><sub>网页版与桌面端（Windows / Linux 客户端界面相同）实机截图 · 原始健康数据仅在当前设备解析，不上传服务器</sub></p>
</div>

---

<h2 id="界面预览">导入健康压缩包，几秒看清每天听了多久</h2>

从 iPhone 系统「健康」导出 `export.zip` 或 `export.xml`，拖进窗口就能直接算出总时长、日均曲线、聆听热力日历与近期每次佩戴记录；手边没有健康包，也可以一键加载 **180 天示例报告**直接体验。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/report-overview-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/report-overview-light.png"><img src="docs/images/screenshots/web/report-overview-light.png" width="48%" alt="PodHours 总览报告、趋势曲线与聆听热力日历"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/report-fun-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/report-fun-light.png"><img src="docs/images/screenshots/web/report-fun-light.png" width="48%" alt="聆听时光机、12 枚成就勋章与双耳机对决台"></picture>
  <p><sub>左：总览指标、波浪趋势与热力日历（极光白主题） · 右：聆听时光机、成就勋章与双耳机对比（午夜星海主题）</sub></p>
</div>

## 十三套外观与分享海报，怎么顺眼怎么来

内置随系统切换及 12 套浅色/深色 Apple 液态玻璃主题，搭配可选开启的雪花飘落、窗框积雪与冰裂纹点缀；你可以把统计生成多比例海报保存分享，也可以按昵称参与自愿公开的周、月、年聆听时长榜单。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/poster-share-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/poster-share-light.png"><img src="docs/images/screenshots/web/poster-share-light.png" width="48%" alt="PodHours 聆听人格多比例分享海报弹窗"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/leaderboard-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/leaderboard-light.png"><img src="docs/images/screenshots/web/leaderboard-light.png" width="48%" alt="PodHours 周月年公开排行榜单"></picture>
  <p><sub>左：聆听人格多比例分享海报（暮色靛蓝主题） · 右：周 / 月 / 年公开榜单与隐私提示（森苔青主题）</sub></p>
</div>

## 音频设备库与随身听音实验室

收录 **19 类、1,777 款**有线/无线耳机及各类音频输出设备，其中内置 **53 张**透明背景实物图、**110 款**详尽产品档案与 **39 条**系列参数规格，支持「我的耳机柜」收藏管理；同时在内置工具里准备了 360° 空间声场盲测、高频听觉上限测试、耳塞贴合检测，以及纯浏览器 Web Audio 实时合成的冬日白噪音混音台。

<div align="center">
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/catalog-grid-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/catalog-grid-light.png"><img src="docs/images/screenshots/web/catalog-grid-light.png" width="48%" alt="PodHours 1,777 款音频设备目录与筛选视图"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/catalog-detail-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/catalog-detail-light.png"><img src="docs/images/screenshots/web/catalog-detail-light.png" width="48%" alt="Sony WH-1000XM6 设备详情介绍与声学参数弹窗"></picture>
  <br><br>
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/tools-lab-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/tools-lab-light.png"><img src="docs/images/screenshots/web/tools-lab-light.png" width="48%" alt="Web Audio 专注白噪音与冬日音景混音台"></picture>
  &nbsp;
  <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshots/web/tools-spatial-dark.png"><source media="(prefers-color-scheme: light)" srcset="docs/images/screenshots/web/tools-spatial-light.png"><img src="docs/images/screenshots/web/tools-spatial-light.png" width="48%" alt="360° 空间声场盲测雷达工具"></picture>
  <p><sub>上：音频设备目录筛选（冰川雪青）与型号参数卡片 · 下：专注冬日音景混音台（冰川蓝）与 360° 空间声场盲测（琥珀落日）</sub></p>
</div>

## iPhone 原生客户端（PodsStats · iOS 26 液态玻璃）

原生 SwiftUI 客户端按「今天、统计、设备、个人」四个标签组织体验：内置 **LED 点阵时钟**、圣诞夜树与全端节日主题、**iOS 26 液态玻璃**浮动底栏、平滑渐变趋势波浪、**星尘粒子设备舞台**、120 Hz 高刷新率开关与系统诊断日志中心。

<div align="center">
  <a href="docs/images/screenshots/ios/ios-today-christmas.png"><img src="docs/images/screenshots/ios/ios-today-christmas.png" width="23%" alt="PodsStats iPhone 今天页面与圣诞夜主题"></a>
  &nbsp;
  <a href="docs/images/screenshots/ios/ios-stats-christmas.png"><img src="docs/images/screenshots/ios/ios-stats-christmas.png" width="23%" alt="PodsStats iPhone 统计报表与趋势曲线"></a>
  &nbsp;
  <a href="docs/images/screenshots/ios/ios-devices-aurora.png"><img src="docs/images/screenshots/ios/ios-devices-aurora.png" width="23%" alt="PodsStats iPhone 设备舞台与极光墨主题"></a>
  &nbsp;
  <a href="docs/images/screenshots/ios/ios-profile-frost.png"><img src="docs/images/screenshots/ios/ios-profile-frost.png" width="23%" alt="PodsStats iPhone 个人设置与冰川蓝浅色主题"></a>
  <p><sub>从左至右：今天概览（圣诞夜 · 圣诞树与 LED 时钟） · 统计趋势（圣诞夜） · 设备舞台（极光墨 · 星尘粒子环） · 个人设置（冰川蓝浅色液态玻璃）</sub></p>
</div>

> **关于端侧截图说明**：本页网页端与桌面端截图均截取自实际运行的 Chrome / Electron 工作台，并配以 **2026 款 OLED MacBook Pro（浅色模式银白 / 深色模式深空灰 · 药丸灵动岛）** 硬件外框；iPhone 原生端截图均来自 Xcode iOS 26 模拟器运行原生 `PodsStats` SwiftUI 应用的真实抓取，并配以 **iPhone 18 Pro Max（浅色模式冰川蓝 / 深色模式深空灰）** 硬件外框。尚未补充真机录屏的 Wear OS / Apple Watch / HarmonyOS 独立界面严格遵循「对应端只展示对应端」原则，绝不跨端替代。

---

## 选一个趁手的版本开始

- **打开网页直接用**：访问 [https://podhours.daipai.dev/](https://podhours.daipai.dev/)，在 iPhone「健康」App 右上角点个人头像 →「导出所有健康数据」，将得到的 `export.zip` 或 `export.xml` 拖入页面即可。
- **安装对应客户端**：前往 [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) 按系统选择安装包（全部构建规则与自签说明见 [构建与发版](docs/BUILD.md)）：

| 设备平台 | 安装包 / 入口 | 数据来源与平台特点 |
| --- | --- | --- |
| **iPhone / iPad** | Release `.ipa` 或源码编译 | 直读 Apple 健康「耳机音频暴露」、桌面小组件；Release 默认 ad-hoc 签名，需自签保留 HealthKit 权限 |
| **Apple Watch** | 随 iOS 包附带 | 自动同步 iPhone 今日与近 7 天摘要，支持表盘复杂功能 |
| **Mac** | `macos-arm64` / `macos-x86_64` `.dmg` | 原生 SwiftUI 窗口（ad-hoc 签名）；拖入 Apple 健康导出包生成报告，支持导入本地模型解读 |
| **visionOS** | 源码编译 | 原生空间窗口体验 |
| **Windows** | `-installer.exe` / `-portable.exe` | Electron 桌面端，支持导出包解析、系统公开音频检测及浏览器实验室全功能 |
| **Linux** | `-linux-x86_64-portable.AppImage` | Electron 免安装便携镜像，即点即用 |
| **Android / Wear OS** | `android` / `wearos` `-universal-release.apk` | 支持全厂商健康导出包（ZIP/XML/JSON/CSV）、本机耳机聆听持久化记录与 Android 14+ Health Connect 摘要；手表由配对手机推送报告摘要 |
| **HarmonyOS NEXT（鸿蒙）** | [harmonyos/](harmonyos/README.md) 源码构建 `.hap` | 原生 Stage 模型 ArkTS 工程，基于 `@kit.ArkWeb`、`@kit.AudioKit` 本机耳机记录与 `@kit.HealthServiceKit` 健康服务桥接 |

<details>
  <summary>查看 Apple 原生端（PodsStats）独有能力与各端功能对照</summary>

- **原生长时体验**：iPhone / iPad / Mac 原生 SwiftUI 客户端提供「今天」「统计」「设备」「个人」四个标签页，内置 LED 点阵时钟、24 小时点阵雷达、星尘粒子设备舞台、步数/睡眠/运动/心率交叉分析、个人纪录、年度报告，以及基于 Apple Vision 的**本机智能设备抠图编辑器**。
- **极简模式、隐私备份与跨端反馈日志**：提供大幅降能耗的「极简省电模式」、内置诊断日志中心、全端离线可读的「更新日志」、GitHub Issue 一键环境回传「意见反馈」、iCloud 云盘设置自动备份，以及支持独立锁定的应用锁保护。
- **各端按钮对应**：不确定某个按钮在哪里，或想弄清某一项指标如何计算，可直接翻看通俗版 [使用指南](docs/USAGE.md)。

</details>

## 本地运行与仓库结构

| 目录 / 文件 | 负责内容 |
| --- | --- |
| `PodsStats/`、`PodsStatsWidgets/`、`PodsStatsWatch/` | iPhone / iPad 主程序、桌面小组件与 Apple Watch 伴侣（SwiftUI） |
| `PodsStatsPlatform/` | macOS 与 visionOS 原生窗口适配 |
| `Shared/` | 全 Apple 端共用的液态玻璃样式、冬季特效、设备目录、应用锁与统计引擎 |
| `server/web/` | 网页工作台、设备目录资源与听音实验室（健康文件解析全程在 Web Worker 内运行） |
| `server/leaderboard.py` | 轻量 Python WSGI 服务，托管网页静态资源与 SQLite 公开排行榜 |
| `desktop/`、`android/`、`harmonyos/` | Windows / Linux Electron 封装、Android / Wear OS 原生工程及 HarmonyOS NEXT（ArkTS Stage 模型）原生工程 |
| `tools/`、`.github/workflows/` | 项目生成、版本号同步检查与自动化发版/清理工作流 |

```bash
# 1. 本地快速预览网页端（打开 http://127.0.0.1:8765）
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"

# 2. 检查全端版本号、JS/Python 语法与设备资源库
python tools/check_repo.py

# 3. 在 macOS 上生成 Xcode 工程并打开
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

更多说明：[使用指南](docs/USAGE.md) · [构建与发版](docs/BUILD.md) · [服务器部署说明](docs/DEPLOYMENT.md) · [更新日志](RELEASE_NOTES.md) · [贡献指南](CONTRIBUTING.md) · [行为准则](CODE_OF_CONDUCT.md) · [后续规划](TODO.md) · [安全说明](SECURITY.md)

## 致谢与许可

| 项目 / 组件 | 作用 | 说明与协议 |
| --- | --- | --- |
| [erdong97/podhours-local](https://github.com/erdong97/podhours-local) | 原始基础项目 | 本仓库在此基础上持续重构与全端扩展 |
| [@zip.js/zip.js](https://github.com/gildas-lormeau/zip.js) / [saxes](https://github.com/lddubeau/saxes) / `xmlchars` | 浏览器端 ZIP 与 XML 流式解析 | 详见 [NOTICE](server/web/vendor/NOTICE) |
| `ZIPFoundation` / `llama.cpp` | Apple 端压缩包解压与本地模型推理 | 详见 [第三方许可与免责声明](THIRD_PARTY_LICENSES.md) |
| `Electron` / `AndroidX` / [Lucide](https://lucide.dev/) | 跨平台封装与界面图标 | 详见 [第三方许可与免责声明](THIRD_PARTY_LICENSES.md) |

本项目原创与修改部分遵循 [非商业使用协议](LICENSE) 发布（**严禁任何形式的商用**，仅限个人学习、研究与非营利自用）；各品牌商标与公开产品图归原厂商所有，统计数据仅供参考且不构成医疗建议。

---

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date" alt="Matrtex/PodHours Star 趋势">
    </picture>
  </a>
</p>

<p align="center">
  <a href="https://github.com/Matrtex/PodHours/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours" alt="PodHours 贡献者">
  </a>
</p>
