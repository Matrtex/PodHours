<div align="center">
  <img src="docs/images/podsstats-icon.png" width="80" height="80" alt="PodsStats 应用图标">

  <h1>PodHours / PodsStats</h1>
  <p><strong>查看每天的聆听时长、音量变化和常用耳机。</strong></p>
  <p>健康记录在本机分析。可选择分享报告或使用昵称参与公开榜单。</p>

  <a href="docs/BUILD.md"><img alt="支持 iOS / watchOS / macOS / visionOS / Android / Windows / Linux / Web" src="https://img.shields.io/badge/全平台-Apple_·_Android_·_桌面_·_Web-34424F?style=flat-square"></a>
  <a href="https://github.com/Matrtex/PodHours/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/Matrtex/PodHours?style=flat-square&amp;color=27796C"></a>
  <a href="https://github.com/Matrtex/PodHours/actions/workflows/check.yml"><img alt="Check Status" src="https://img.shields.io/github/actions/workflow/status/Matrtex/PodHours/check.yml?branch=main&amp;style=flat-square&amp;label=Check"></a>
  <a href="LICENSE"><img alt="MIT 许可证" src="https://img.shields.io/badge/MIT-%E5%8E%9F%E5%88%9B%E8%B4%A1%E7%8C%AE-525E6A?style=flat-square"></a>

  <p>
    <a href="https://podhours.daipai.dev/"><strong>打开网页版</strong></a> ·
    <a href="https://github.com/Matrtex/PodHours/releases/latest"><strong>下载客户端</strong></a> ·
    <a href="#怎么开始用">怎么开始用</a> ·
    <a href="#界面长什么样">界面长什么样</a> ·
    <a href="#主要能做什么">主要能做什么</a> ·
    <a href="#本地开发与文档">本地开发与文档</a>
  </p>
</div>

## 界面长什么样

<a href="docs/images/web-desktop.png"><img src="docs/images/web-desktop.png" width="100%" alt="PodHours 网页版桌面界面：Apple 液态玻璃风格与冬日积雪、冰裂纹特效"></a>

<details>
  <summary>点此展开手机浏览器截图</summary>
  <p align="center"><a href="docs/images/web-mobile.png"><img src="docs/images/web-mobile.png" width="360" alt="PodHours 网页版手机界面"></a></p>
</details>

> 在线网页版：[https://podhours.daipai.dev/](https://podhours.daipai.dev/)（打开即用，拖入健康导出包就能出报告）

## 怎么开始用

### 1. 不想装 App：直接用网页版
打开 [PodHours 网页版](https://podhours.daipai.dev/)：
1. 在 iPhone 上打开系统「健康」App → 右上角头像 →「导出所有健康数据」，把得到的 `export.zip`（或解压出来的 `export.xml`）传到电脑或留在手机「文件」里。
2. 直接把文件拖进网页，几秒钟就能算出你的聆听时长、每日趋势、时段习惯、音量分布，还能生成分享海报或导出 CSV 表格。
3. 文件全程只在当前浏览器本地解析，不经过服务器。

### 2. iPhone、iPad 与 Apple Watch
- 在 iPhone 上用时，安装后允许读取 Apple 健康的「耳机音频暴露」，不用导包就能直接在「今天」和「统计」里看全部记录。
- 如果从 [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) 直接下载 `.ipa`：由于包体默认采用 ad-hoc 签名，安装前需要用你自己的 Apple Developer 证书/签名工具重签；直读 HealthKit 和桌面小组件需要保留对应的签名能力，详细操作见 [构建与签名](docs/BUILD.md)。
- Apple Watch 伴侣随主包一起提供，iPhone 刷新后表上和表盘组件会自动同步今日与近 7 天摘要。

### 3. Mac、Windows、Linux 与 Android
去 [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) 选自己系统的包就行：

| 你的设备 | 该下哪个文件 | 数据怎么进来 |
| --- | --- | --- |
| **Mac (Apple 芯片)** | `PodHours-<版本>-macos-arm64-installer.dmg` | 导入 Apple 健康 ZIP/XML（打开苹果菜单 →「关于本机」确认芯片） |
| **Mac (Intel 芯片)** | `PodHours-<版本>-macos-x86_64-installer.dmg` | 导入 Apple 健康 ZIP/XML |
| **Windows 电脑** | `-installer.exe`（安装版）或 `-portable.exe`（绿色版） | 导入 Apple 健康 ZIP/XML，可检测系统公开的音频输出 |
| **Linux 桌面** | `PodHours-<版本>-linux-x86_64-portable.AppImage` | 导入 Apple 健康 ZIP/XML |
| **Android 手机** | `PodHours-<版本>-android-universal-release.apk` | 导入 Apple 健康 ZIP/XML，还可在工作台粗算当前播放计时 |
| **Wear OS 手表** | `PodHours-<版本>-wearos-universal-release.apk` | 装在手表上后，由配对 Android 手机把报告摘要发过去看 |

## 主要能做什么

| 想做什么 | iPhone / iPad 入口 | 网页、Windows、Linux 和 Android 入口 |
| --- | --- | --- |
| 查看某一天 | **今天** → 前后切换日期、选日历或回到当天 | 工作台导入文件 → 报告 → 聆听日历 |
| 比较长短期趋势 | **统计** → 选择耳机、周期或自定义日期 | 报告 → 日期快捷选择、耳机筛选与趋势 |
| 分享与导出 | **统计** → 当前摘要旁的分享按钮 | 报告 → 分享聆听人格或导出 CSV |
| 查找设备与做听感自评 | **设备** → 音频设备目录、耳机工具、当前音频输出 | 顶栏的设备目录和耳机工具，可直接打开 |
| 保护隐私 | **个人** → 权限管理、应用锁、设置备份 | 顶栏锁图标，可选保护范围与解锁期限 |

- **报告与健康关联**。在 iPhone 或 iPad 的「今天」「统计」「设备」提供 LED 点阵时钟、24 小时点阵雷达、外发光趋势曲线、星尘粒子设备舞台与多风格海报导出；支持年度报告、个人纪录与健康关联（对照步数、睡眠、运动和心率），还可通过本地系统智能或导入 Qwen 权重生成本机解读，并集成「极简省电模式」与运行时诊断日志中心。
- **网页工作台与互动实验室**。网页端免导入即可体验 180 天「示例报告」，提供聆听时光机、12 枚成就勋章、双耳机 PK 对决台、WHO 声暴露预算，以及听音实验室（高频极限扫频、360° 空间声场盲测与 Web Audio 冬日音景混音台）。
- **设备目录与本机智能抠图**。覆盖 19 类、1,777 款音频设备，内置 53 张高清透明实物图、110 款精选官方详尽描述与声学参数（含 39 条品牌系列规格），支持浏览器「我的耳机柜」与 iOS 端基于 Vision 的本机智能抠图裁剪编辑器。
- **提醒与备份**。在「个人」设定每日总结时间，或选取 iCloud 云盘文件夹，自动备份外观、目标和设备整理设置。
- **公开榜单**。网页、Windows、Linux 和 iPhone / iPad 可查看周榜、月榜和年榜。参榜需单独确认，仅公开昵称和各期实测分钟数。
- **Mac 与 Vision Pro**。从工具栏进入设备、设置与导入。visionOS 由源码构建，Release 提供两种架构的 Mac 安装包。

更多功能按钮在哪、统计口径怎么算，可以翻看通俗版 [使用指南](docs/USAGE.md)。

## 本地开发与文档

### 目录结构

| 目录 / 文件 | 负责什么 |
| --- | --- |
| `PodsStats/`、`PodsStatsWidgets/`、`PodsStatsWatch/` | iPhone / iPad 主程序、桌面小组件与 Apple Watch 伴侣（SwiftUI） |
| `PodsStatsPlatform/` | macOS 与 visionOS 原生客户端窗口 |
| `Shared/` | 全 Apple 端共用的液态玻璃、冬季特效、设备目录、应用锁与统计工具 |
| `server/web/` | 网页工作台、互动实验室、诊断中心与设备库资源（所有健康文件解析都在浏览器 Web Worker 里跑） |
| `server/leaderboard.py` | 极简 Python WSGI 服务，托管网页静态文件与 SQLite 公开排行榜 |
| `desktop/`、`android/` | Windows 和 Linux 使用 Electron，Android 手机用 WebView 与原生桥接，Wear OS 提供独立的原生伴侣界面 |
| `tools/`、`.github/workflows/` | 项目生成、全端版本号统一检查、自动编译打包与清理脚本 |

### 常用命令

```bash
# 1. 本地 10 秒跑起网页版 preview（http://127.0.0.1:8765）
python -c "from pathlib import Path; from tempfile import TemporaryDirectory; from wsgiref.simple_server import make_server; from server import leaderboard; tmp = TemporaryDirectory(prefix='podhours-'); leaderboard.DATABASE = Path(tmp.name) / 'leaderboard.sqlite3'; leaderboard.initialize(); make_server('127.0.0.1', 8765, leaderboard.application).serve_forever()"

# 2. 检查全端版本号、JS/Python 语法与设备目录图库
python tools/check_repo.py

# 3. 在 macOS 上生成 Xcode 工程并打开
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

### 相关文档

- [使用指南](docs/USAGE.md) — 怎么导数据、各个功能在哪点、时长怎么算、常见报错怎么救
- [构建与发版](docs/BUILD.md) — 本地怎么编译全端包、怎么用版本号 Tag 自动触发 GitHub Release
- [部署说明](docs/DEPLOYMENT.md) — 怎么把网页和排行榜放到自己的 Linux 服务器上
- [更新日志](RELEASE_NOTES.md) · [后续规划](TODO.md) · [安全说明](SECURITY.md)

## 致谢与协议

本项目基于 [erdong97/podhours-local](https://github.com/erdong97/podhours-local) 持续重构扩展。项目内原创修改部分按 [MIT 许可证](LICENSE) 开源；全端第三方开源组件协议（含 `ZIPFoundation`、`llama.cpp`、`@zip.js/zip.js`、`saxes`、`xmlchars`、`Lucide icons`、`Electron`、`AndroidX`）、设备商标与参考图归属及非医疗免责声明见 [第三方许可与免责声明](THIRD_PARTY_LICENSES.md) 与 [NOTICE](server/web/vendor/NOTICE)。

## Star 趋势

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date" alt="Matrtex/PodHours Star 趋势">
    </picture>
  </a>
</p>

## 贡献者

<p align="center">
  <a href="https://github.com/Matrtex/PodHours/graphs/contributors">
    <img src="https://contrib.rocks/image?repo=Matrtex/PodHours" alt="PodHours 贡献者，点击查看贡献统计">
  </a>
</p>
