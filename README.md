<div align="center">
  <img src="docs/images/podsstats-icon.png" width="80" height="80" alt="PodsStats 应用图标">

  <h1>PodHours / PodsStats</h1>
  <p><strong>算清你每天戴耳机听歌多久、音量有多大、最常用哪副耳机。</strong></p>
  <p>所有健康记录只留在你自己的手机或浏览器里计算，不用上传原始数据。</p>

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

### 3. Mac、Vision Pro、Windows、Linux 与 Android
去 [GitHub Releases](https://github.com/Matrtex/PodHours/releases/latest) 选自己系统的包就行：

| 你的设备 | 该下哪个文件 | 数据怎么进来 |
| --- | --- | --- |
| **Mac (M1/M2/M3/M4)** | `PodHours-<版本>-macos-arm64-installer.dmg` | 导入 Apple 健康 ZIP/XML（打开苹果菜单 →「关于本机」确认芯片） |
| **Mac (Intel 芯片)** | `PodHours-<版本>-macos-x86_64-installer.dmg` | 导入 Apple 健康 ZIP/XML |
| **Windows 电脑** | `-installer.exe`（安装版）或 `-portable.exe`（绿色版） | 导入 Apple 健康 ZIP/XML，内置一键检测本机音频输出与蓝牙电量 |
| **Linux 桌面** | `PodHours-<版本>-linux-x86_64-portable.AppImage` | 导入 Apple 健康 ZIP/XML |
| **Android 手机** | `PodHours-<版本>-android-universal-release.apk` | 导入 Apple 健康 ZIP/XML，还可在工作台粗算当前播放计时 |
| **Wear OS 手表** | `PodHours-<版本>-wearos-universal-release.apk` | 装在手表上后，由配对 Android 手机把报告摘要发过去看 |

## 主要能做什么

- **看清聆听习惯**：按日历、星期、小时热图、耳机型号拆分聆听时长与分贝音量（包括 ≥80 dB 偏大音量占比），自动跳过不超过 60 秒的切歌小空档。
- **1,776 款音频设备图库**：不用导数据就能直接逛设备目录。覆盖真无线、头戴、入耳、助听器、桌面音箱甚至车载原厂音响；收了 50 张透明背景实物图，点开任意型号就能看联网整理的官方参数和简介，还能把历史记录里的“未知设备”手工校正成真实型号。
- **Apple 液态玻璃外观 + 冬日氛围**：全端自带 14 套可搜索配色（极光白、冰川蓝、石墨黑、深海蓝等），语言菜单改为纯粹的地球图标入口并支持搜索。内置**雪花飘落**、**边缘冰裂纹**与**顶部积雪**三项冬日特效，既能默认渲染冬日质感，也能随时单独或一键关掉。
- **实用耳机小工具**：不用连任何报告就能随时做**降噪前后对比打分**、**左右耳低音贴合自评**、**清洁护理打卡**，或者摘下耳机放一段轻柔短扫频听听有没有破音杂音。iPhone 端还能记住蓝牙耳机，一键跳转 Apple「查找」。
- **本机 AI 摘要与健康关联**（iPhone / iPad）：可选关联步数、睡眠、静息心率和 HRV 一起对照，或者用系统 Apple Intelligence / 自行导入的离线 Qwen 模型生成总结，内容同样只留在手机本机。
- **应用锁、iCloud 备份与公开榜单**：支持 4 位 PIN 和 Face ID / 通行密钥保护页面；设置可自动备份到 iCloud 云盘；想和大家比比时长时，再单独确认加入周/月/年榜，随时可以删掉退出。

更多功能按钮在哪、统计口径怎么算，可以翻看通俗版 [使用指南](docs/USAGE.md)。

## 本地开发与文档

### 目录结构

| 目录 / 文件 | 负责什么 |
| --- | --- |
| `PodsStats/`、`PodsStatsWidgets/`、`PodsStatsWatch/` | iPhone / iPad 主程序、桌面小组件与 Apple Watch 伴侣（SwiftUI） |
| `PodsStatsPlatform/` | macOS 与 visionOS 原生客户端窗口 |
| `Shared/` | 全 Apple 端共用的液态玻璃、冬季特效、设备目录、应用锁与统计工具 |
| `server/web/` | 网页工作台与设备库资源（所有健康文件解析都在浏览器 Web Worker 里跑） |
| `server/leaderboard.py` | 极简 Python WSGI 服务，托管网页静态文件与 SQLite 公开排行榜 |
| `desktop/`、`android/` | 把网页工作台包进 Electron（Win/Linux）与 Android / Wear OS 壳内 |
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

本项目基于 [erdong97/podhours-local](https://github.com/erdong97/podhours-local) 持续重构扩展。项目内原创修改部分按 [MIT 许可证](LICENSE) 开源；网页第三方依赖声明见 [NOTICE](server/web/vendor/NOTICE)。

<p align="center">
  <a href="https://www.star-history.com/#Matrtex/PodHours&amp;Date">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date&amp;theme=dark">
      <img src="https://api.star-history.com/svg?repos=Matrtex/PodHours&amp;type=Date" alt="Matrtex/PodHours Star 趋势">
    </picture>
  </a>
</p>
