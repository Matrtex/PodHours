<div align="center">
  <img src="docs/images/podsstats-icon.png" width="80" height="80" alt="PodsStats 应用图标">

  <h1>PodsStats</h1>
  <p><strong>用 Apple 健康记录回看你的耳机聆听习惯</strong></p>
  <p>通过 HealthKit 读取耳机音频记录，在 Apple Watch 上查看摘要，也可用浏览器在本机分析导出文件。</p>

  <a href="docs/BUILD.md"><img alt="iOS 16+ · watchOS 10+" src="https://img.shields.io/badge/iOS_16%2B-watchOS_10%2B-34424F?style=flat-square"></a>
  <a href="https://github.com/Matrtex/PodHours/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours?style=flat-square&amp;color=27796C"></a>
  <a href="https://github.com/Matrtex/PodHours/actions/workflows/build-ipa.yml"><img alt="Build IPA" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours/build-ipa.yml?branch=main&amp;style=flat-square&amp;label=Build%20IPA"></a>
  <a href="LICENSE"><img alt="MIT，仅适用于有权授权的原创贡献" src="https://img.shields.io/badge/MIT-%E5%8E%9F%E5%88%9B%E8%B4%A1%E7%8C%AE-525E6A?style=flat-square"></a>

  <p><a href="https://github.com/Matrtex/PodHours/releases/latest"><strong>下载应用</strong></a> · <a href="https://podhours.daipai.dev/"><strong>打开网页版</strong></a> · <a href="#快速开始">快速开始</a> · <a href="#界面预览">界面预览</a> · <a href="#开发与部署">开发与部署</a> · <a href="#文档索引">文档索引</a></p>
</div>

## 界面预览

<a href="docs/images/web-desktop.png"><img src="docs/images/web-desktop.png" width="100%" alt="PodHours 网页版桌面首页。顶部可切换工作台与排行榜，下方可导入 Apple 健康文件。"></a>

<details>
  <summary>查看手机浏览器界面</summary>
  <p align="center"><a href="docs/images/web-mobile.png"><img src="docs/images/web-mobile.png" width="360" alt="PodHours 网页版手机首页。导入文件和导出说明都可在单列布局中查看。"></a></p>
</details>

截图展示 [PodHours 网页版](https://podhours.daipai.dev/)的工作台。

## 快速开始

### 在 iPhone 或 iPad 上使用

1. 从 [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) 下载 iOS `.ipa`。发布包采用 ad-hoc 签名，需使用自己的签名配置重签。HealthKit、桌面小组件和 Watch 对签名能力的要求见[构建与签名](docs/BUILD.md)。
2. 在 iPhone 上打开 App，允许读取「耳机音频暴露」。进入「今天」查看当天聆听时长，点页首日期或两侧箭头切换日期。进入「统计」可筛选耳机和日期范围。
3. 也可在 iPhone 的「健康 → 个人头像 → 导出所有健康数据」取得 `export.zip`，再到 PodsStats「个人」导入 ZIP 或 XML。已有的导出文件也可在 iPad 上导入。

### 在 Mac 或 Apple Vision Pro 上使用

Mac 需要 macOS 14 或更高版本。打开苹果菜单 →「关于本机」，按芯片或处理器名称在 [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) 中选择安装包。

| 「关于本机」所示硬件 | DMG 架构 |
| --- | --- |
| Apple M 系列芯片 | `arm64` |
| Intel 处理器 | `x86_64` |

打开 DMG，将 PodsStats 拖到「应用程序」。Mac 和 Vision Pro 都可在工具栏导入 Apple 健康 ZIP 或 XML，然后从侧栏选择耳机、切换统计周期或导出 CSV。Vision Pro 支持 visionOS 1 及以上，还可在授权后读取当前设备能访问的 HealthKit 耳机音频暴露记录。[构建与签名](docs/BUILD.md#构建-macos-和-visionos)

### 在浏览器里使用

打开 [PodHours 网页版](https://podhours.daipai.dev/)并拖入 Apple 健康的 ZIP 或 XML 文件。导入完成后可查看趋势、时段、日历和设备分布。留存报告时可以导出每日 CSV，或把聆听人格海报保存为 PNG。开发时也可以[在本地运行](docs/DEPLOYMENT.md#本地预览)。

只想看榜单时，可直接进入「排行榜」。参榜时由你确认公开的昵称和各周期汇总分钟数。原始健康文件始终由浏览器本地处理。

### 在 Windows、Linux 和 Android 上使用

当前源码包含 Windows、Linux 和 Android 应用。桌面端与 Android 将报告工作台打包到本机，可打开 Apple 健康 ZIP 或 XML。Android 还能查看系统公开的音频输出，在 Surface Duo 和兼容折叠设备的双屏窗口中避开铰链。各平台的数据能力和构建命令见[平台与分发](docs/BUILD.md#平台与分发)。

Windows 同时提供 x64 安装版和便携版。安装版 `-installer.exe` 可选安装位置，并可通过系统设置卸载，旧版的安装包使用 `-setup.exe`。便携版可直接运行。各平台的文件名约定见 [构建与签名](docs/BUILD.md#github-actions-与发行)。

Apple Watch 伴侣随 IPA 提供。Wear OS 手表使用独立 APK，配对 Android 手机并导入报告后即可按需发送摘要。安装和同步步骤见[使用指南](docs/USAGE.md#wear-os-手表)。

## 主要功能

| 场景 | 可用操作 |
| --- | --- |
| 看今天和过往 | 今天概览、日历会话、聆听时段、日均、音量和来源设备统计，支持按日期及耳机筛选。 |
| 整理耳机 | iOS 支持校正型号、分组、合并与撤销、隐藏后恢复，也可以用相同日期范围对比两副耳机。 |
| 查阅音频设备 | 无需导入健康数据即可按品牌、别名、型号编号和类型查目录。网页和 App 共用已收录的型号实拍，原生端可查看系统当前的音频输出。 |
| 检测与查找 | iPhone 和 iPad 显示本机与当前输出，可记住蓝牙设备并复检。支持的 AirPods 可检查空间音频和头部动作，定位与响铃由 Apple「查找」处理。Android 手机可打开蓝牙设置和 Google 查找。 |
| [耳机工具](docs/USAGE.md#耳机工具) | 手机、平板、电脑、网页、Vision Pro 和两种手表均可对比降噪前后听感、逐耳检查贴合、记录清洁护理。可在取下耳机后用短扫频检查杂音。 |
| 回顾和分享 | 查看年度报告与个人纪录。网页海报提供三种配色、两种比例和中英文选项，也可下载 CSV。 |
| 探索聆听习惯 | 查看聆听里程碑和每周节奏热图，或在 iPhone、iPad 的「今天」随机回顾一个有记录的日期。 |
| 聆听分析 | 在本机查看统计摘要。可用 Apple Intelligence 或导入官方 Qwen 权重离线生成解读，Qwen 入口适用于国行设备。 |
| 健康关联 | 可选读取步数、运动、睡眠、静息心率和心率变异性，与聆听时长按天对齐分析。HealthKit 已同步的 Apple Watch 数据会和 iPhone 数据合并，原始健康数据不上传。 |
| 设置聆听计划 | 自定每日目标和提醒时间。用 Siri 或快捷指令查询今日、近七天、累计时长、佩戴次数、目标进度、常用耳机和数据更新时间。 |
| 随时看今日进度 | 支持的 iPhone 提供锁屏实时活动和灵动岛。每日定时总结可显示统计，或用 Apple Intelligence、已导入的 Qwen 权重在本机生成简短摘要。 |
| 记录聆听地点 | 在「今天」添加城市手记，查看天气、空气质量或历史日出日落，从手记打开 Apple 地图。 |
| 快速查设备与休息 | 浏览器可按设备能力读取音频输出或蓝牙电量。Android 可在工作台估算当前媒体播放时长。网页与桌面工作台提供一分钟静音倒计时。 |
| 随手查看 | 支持 iPhone 主屏幕和锁屏小组件、Apple Watch 伴侣及表盘组件、Wear OS 聆听摘要。 |
| 自定义外观 | iPhone 和 iPad 可以预览并切换 133 款主屏幕图标。 |
| [应用锁](docs/USAGE.md#应用锁) | 可用四位数字 PIN 或设备支持的系统验证保护应用，独立设置保护范围、单次解锁时间和后台重新锁定时间。 |
| 换机和参榜 | 个人设置可手动导出，也可选择 iCloud 云盘或本机文件夹自动备份。公开榜单提供周、月、年榜。 |

功能表涵盖当前源码。最新正式包具备的功能以 [Release 发布记录](https://github.com/Matrtex/PodHours/releases/latest)为准。操作位置、统计口径和隐私说明见[使用指南](docs/USAGE.md)。

## 开发与部署

| 位置 | 职责 |
| --- | --- |
| `PodsStats/` | SwiftUI 主 App、HealthKit、导入及统计、报告、设置。 |
| `PodsStatsPlatform/` | Mac 与 Vision Pro 的原生报告窗口。 |
| `PodsStatsWatch/`、`PodsStatsWidgets/`、`Shared/` | Watch 伴侣、桌面及表盘组件、共享快照。 |
| `server/web/` | 静态网页工作台，在 Web Worker 内解析健康文件和计算报告。 |
| `desktop/` · `android/` | 离线打包报告工作台的 Windows、Linux 和 Android 应用。 |
| `server/leaderboard.py` | 提供网页与排行榜 API，使用 SQLite 保存公开榜单。 |
| `project.yml`、`tools/`、`.github/workflows/` | 生成 Xcode 工程、构建 IPA 和运行 CI。 |

耳机工具可独立运行，入口与播放生命周期由各平台界面管理。Apple 共用 `Shared/AudioOutputReader.swift`、`HeadphoneChecksView.swift` 和 `HeadphoneSamplePlayer.swift`，iOS 专属的动作检测在 `AppleHeadphoneTools.swift`。网页、桌面和 Android 手机复用 `server/web/` 下的 `audio-devices.js`、`headphone-tools.js` 和 `headphone-player.js`。Android 手机与 Wear OS 共用 `AudioOutputs.java`，手机通过同源消息通道提供设备快照，手表用 `HeadphoneTone.java` 直接播放。

在支持的 macOS 和 Xcode 环境生成工程，然后打开 `PodsStats.xcodeproj`。

```bash
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

网页服务可独立运行。包括本地预览、Gunicorn、反向代理和 SQLite 备份在内的操作见[网页与排行榜部署](docs/DEPLOYMENT.md)。

## 文档索引

| 文档 | 适用场景 |
| --- | --- |
| [使用指南](docs/USAGE.md) | 健康数据导入、报告、Watch、备份、隐私和常见问题。 |
| [构建与签名](docs/BUILD.md) | 本地构建、Entitlements、安装与 GitHub Actions。 |
| [网页与排行榜部署](docs/DEPLOYMENT.md) | 本地运行、线上路由、数据备份和故障排查。 |
| [发布说明](RELEASE_NOTES.md) · [待办](TODO.md) | 已发布的改动和仍待处理的事项。 |
| [安全政策](SECURITY.md) · [提交使用反馈](https://github.com/Matrtex/PodHours/issues/new?template=feedback.yml) | 分别报告安全问题和普通使用问题。 |

## 许可证与致谢

本项目源自 [erdong97/podhours-local](https://github.com/erdong97/podhours-local)。[MIT 许可证](LICENSE)适用于 Matrtex 有权授权的原创贡献。上游仓库尚未刊载许可证，上游代码的授权由其权利人决定。

网页随附依赖的许可证见 [第三方声明](server/web/vendor/NOTICE)。构建和服务端依赖保留各自的许可证。

## Star 趋势

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date" alt="Matrtex/PodHours 的 GitHub Star 数量随时间的变化">
    </picture>
  </a>
</p>

## 贡献者

<p align="center">
  <a href="https://github.com/Matrtex/PodHours/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours" alt="Matrtex/PodHours 贡献者头像，点击查看贡献统计">
  </a>
</p>
