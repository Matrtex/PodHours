# 构建、检查与发版说明

语言 / Language: **简体中文** | [English](BUILD.en.md)

这份文档面向开发者和想自己编译打包的人。仓库使用统一的版本检查和全端发版流水线，所有平台（iOS / watchOS / macOS / visionOS / Android / Wear OS / HarmonyOS NEXT / Windows / Linux / Web）共用同一套版本号与设备目录。

---

## 一、本地快速检查

修改任何代码、资源或版本号前，在仓库根目录跑一次仓库自带的静态检验脚本即可（需要 Python 3.11+ 和 Node.js）：

```bash
python tools/check_repo.py
```

它会自动帮你把关 5 件事：
1. 检查 `project.yml`（全部 Apple 目标）、`clients/desktop/package.json`、`clients/desktop/package-lock.json`、`clients/android/build.gradle` 和网页页脚的版本号。
2. 用 `node --check` 扫描 `server/web/scripts/*.js` 与 `clients/desktop/main.cjs` 有没有语法错误；
3. 检查 `server/leaderboard.py` Python 语法；
4. 核对 1,777 款设备清单、`device-photos.json`、`device-specs.json` 与实拍文件有没有缺失或命名不合法；
5. 检查 iOS `.lproj/Localizable.strings` 文件格式。

发布新版本时，可带上期望版本号：

```bash
python tools/check_repo.py --expected-version 3.1.0
```

---

## 二、各端怎么自己编？

### 1. Apple 全端（iPhone / iPad / Watch / Mac / Vision Pro）
需要一台安装 **Xcode 26.3+**（含 iOS / watchOS / macOS / visionOS SDK）以及 **CMake 3.28+** 的 Mac：

```bash
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

- 脚本会自动拉取并校验锁定版本的 XcodeGen 与离线 `Qwen` 所需的 `llama.cpp` 源码，然后生成完整图标与 `PodsStats.xcodeproj` 工程。
- 如果改了目标配置或版本号，修改 [project.yml](../project.yml) 后重新跑一遍 `prepare_project.sh` 就行。
- 只想无签名跑一次编译排查（跟 CI 一致）：

```bash
xcodebuild -project PodsStats.xcodeproj -scheme PodsStats \
  -configuration Release -destination 'generic/platform=iOS' \
  -derivedDataPath build/DD CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGNING_IDENTITY="" build
```

- 编译检查自带的统计引擎核心单元测试：

```bash
mkdir -p build
swiftc -O PodsStats/Stats.swift Tests/StatsCheck/main.swift -o build/statscheck
./build/statscheck
```

> **关于真机安装和重签**：Releases 里放出的 `.ipa` 默认采用 ad-hoc 签名，装到自己 iPhone 上之前需要先重签。如果你要直接改源码用自己的开发者账号真机调试，记得在 Xcode 里把 `PodsStats`、`PodsStatsWidgets`、`PodsStatsWatch`、`PodsStatsWatchWidgets` 四个目标换成自己的开发团队、改掉 Bundle ID 前缀，并保持同一个 App Group（同步更新 [Shared/ListeningSnapshot.swift](../Shared/ListeningSnapshot.swift) 里的 `ListeningSnapshot.group`）。

### 2. Windows 与 Linux 桌面端
桌面端是包了网页工作台的 Electron 壳，在根目录装好依赖（Node 22）即可跑或打包：

```bash
npm --prefix clients/desktop ci
npm --prefix clients/desktop start          # 本地调试运行
npm --prefix clients/desktop run package:win    # 打 Windows 安装版 + 便携版 EXE
npm --prefix clients/desktop run package:linux  # 打 Linux AppImage
```

打包产物全在 `clients/desktop/dist/` 下。

### 3. Android 手机与 Wear OS 手表
需要 JDK 17、Android SDK 36 和 Gradle 8.13。**注意：在 Windows 下构建 Android，整个仓库必须放在纯英文路径里（比如 `D:\workspace\podhours-local`），不然 Android Gradle 插件会报错拒绝构建。**

```bash
cd clients/android
# 生成调试 APK
gradle :assembleDebug :lite:assembleDebug :wear:assembleDebug
# 生成 Android App Bundle (.aab，用于 Google Play / 应用商店分发)
gradle :bundleRelease :lite:bundleRelease :wear:bundleRelease
```

调试 APK 会生成在 `clients/android/build/outputs/apk/debug/`（100% 纯原生 Java View / RecyclerView / Canvas，零 WebView，仅同步 1,777 款设备目录文本与 53 张透明图）、`clients/android/lite/build/outputs/apk/debug/`（零 WebView 纯原生极简轻应用，零三方重依赖、启用 R8 与资源缩减）和 `clients/android/wear/build/outputs/apk/debug/`；对应的 `.aab` 产物位于各模块 `build/outputs/bundle/<variant>/`（GitHub Actions 正式发布默认同时产出并签名校验 `.apk` 与 `.aab`）。要同步传摘要给手表时，手机和手表端必须由同一套签名证书签署（正式发版在 GitHub Secret 里用 `PODHOURS_ANDROID_KEYSTORE_BASE64` 与 `PODHOURS_ANDROID_KEYSTORE_PASSWORD`）。Android 14+ 设备会自动启用系统内置 `HealthConnectManager` 只读步数、睡眠与静息心率摘要，并结合 `PlaybackMeter` 持久化保存本机耳机佩戴记录。

### 4. HarmonyOS NEXT（鸿蒙原生 App 与元服务）
需要 **DevEco Studio 5.0+**（HarmonyOS SDK API 12+）与 Node.js：

```bash
node clients/harmonyos/scripts/sync-web-assets.mjs
```

执行完静态资源同步后，用 DevEco Studio 打开 [clients/harmonyos/](../clients/harmonyos/) 目录配置签名即可编译完整 `.hap`；若需构建免安装原子化轻服务与 2×2 / 2×4 桌面万能卡片，请直接用 DevEco Studio 打开 [miniapps/harmonyos-atomic/](../miniapps/harmonyos-atomic/)（`bundleType: "atomicService"`）。详细权限与 AGC `Health Service Kit` 签名说明见 [clients/harmonyos/README.md](../clients/harmonyos/README.md)。

### 5. React 19 前端、小程序（微信 / 支付宝 / 抖音）、快应用与 Web PWA 轻应用
网页端界面源码位于 [clients/web/](../clients/web/)（React 19 + Vite JSX 组件树，保留原有 13 份 CSS 零样式改动），开发与构建命令：

```bash
npm --prefix clients/web ci
npm --prefix clients/web run dev     # 本地热更新开发（代理 /api 与 /assets 到 127.0.0.1:8765）
npm --prefix clients/web run build   # 构建并预渲染到 server/web/，供 Web / Electron / Android / 鸿蒙复用
```

所有轻量客户端均通过脚本从 `server/web/` 单一数据源同步 1,777 款设备目录与示例生成器：

```bash
python tools/sync_light_clients.py       # 同步共享设备目录与示例数据
python tools/build_miniapp_targets.py    # 由 miniprogram/ 生成 miniapp/alipay/ 与 miniapp/douyin/
```

- **微信小程序**：用微信开发者工具导入 [miniprogram/](../miniprogram/)（主包仅 ~53 KB，设备目录位于独立分包 `subpkg/catalog`）。
- **支付宝 / 抖音小程序**：分别用支付宝小程序开发者工具打开 [miniapp/alipay/](../miniapp/alipay/)、用抖音开发者工具打开 [miniapp/douyin/](../miniapp/douyin/)。
- **安卓快应用（Quick App）**：在 [quickapp/](../quickapp/) 目录执行 `npm install && npm run build` 生成 `.rpk` 安装包（覆盖华为 / 小米 / OPPO / vivo / 荣耀快应用引擎）。
- **Web PWA 轻应用**：独立服务端（`server/leaderboard.py`）与 GitHub Pages 构建脚本（`tools/build_pages.py`）均内置 `manifest.webmanifest` 与离线 `sw.js`，浏览器打开站点即可一键添加到桌面或主屏幕。

---

## 三、设备目录和照片扩展

网页端和所有客户端共用同一份设备库清单：
- 型号主表：[server/web/headphone-models.txt](../server/web/headphone-models.txt)（覆盖 19 个分类、1,777 款音频设备）
- 别名字典：[server/web/headphone-aliases.txt](../server/web/headphone-aliases.txt)
- 照片索引：[server/web/device-photos.json](../server/web/device-photos.json)（148 组精准型号照片关联）与透明实物图目录 [server/web/device-photos/](../server/web/device-photos/)（53 张 512×512 透明 WebP 产品图）
- 随包分发的设备参数：[server/web/device-specs.json](../server/web/device-specs.json)（收录 110 款精选官方详尽描述及声学参数、39 组品牌系列前缀规格与 45 组品牌分类兜底图）

加新设备或图之后，一定跑一遍 `python tools/check_repo.py` 确认格式、文件命名和 URL 全部合法。

---

## 四、GitHub Actions 自动化与发版流程

为了节省 CI 额度、避免日常小修改触发全套耗时打包，仓库工作流已经拆得非常清晰：

| 工作流文件 | 什么时候触发 | 具体干什么 |
| --- | --- | --- |
| [.github/workflows/check.yml](../.github/workflows/check.yml) | 每次推 `main` 或提 PR | **轻量路径检查**：跑 `check_repo.py`，然后只针对改动到的平台（Apple / Android / Desktop）跑纯语法和无打包编译检查。 |
| [.github/workflows/release.yml](../.github/workflows/release.yml) | **推送 `v*.*.*` 标签**，或手动触发填入版本号 | **一键全端正式发版**：校验全仓版本一致并从 `RELEASE_NOTES.md` 提取更新日志 → 并行调用子工作流编译打包全 8 份平台安装产物 → 生成 `SHA256SUMS.txt` 并创建 GitHub Release。 |
| [.github/workflows/cleanup-artifacts.yml](../.github/workflows/cleanup-artifacts.yml) | 每周日定时自动跑，也可手动演练 | 清理过期的 Artifacts 构建产物和缓存，默认每类至少保留最近 2 份、超过 7 天的自动清掉，避免仓库存储爆满。 |
| [.github/workflows/codeql.yml](../.github/workflows/codeql.yml) | 定期 / 触发安全扫描 | 分别对 Actions、Python、Swift 代码做 CodeQL 安全分析。 |
| [.github/workflows/copilot-setup-steps.yml](../.github/workflows/copilot-setup-steps.yml) | Copilot 会话 / 手动触发 | 预配置 Python 3.11、Node 22 与桌面端依赖，加速 GitHub Copilot 编程代理初始化。 |

### 发一版正式版的操作步骤（3 步搞定）
1. 统一各端版本号，递增 Apple 构建号和 Android 版本码。
   - [project.yml](../project.yml)（6 处版本及 Build 号）
   - [desktop/package.json](../desktop/package.json)（`version` 字段）
   - [desktop/package-lock.json](../desktop/package-lock.json)（文件顶层与根包的 `version`）
   - [网页页脚](../server/web/index.html)（`footer-version`）
   - [android/build.gradle](../android/build.gradle)（`podHoursVersionName` 与 `podHoursVersionCode`）
   - [harmonyos/AppScope/app.json5](../harmonyos/AppScope/app.json5) 与 [harmonyos/entry/oh-package.json5](../harmonyos/entry/oh-package.json5)（`versionName`、`versionCode` 与 `version`）
   - [RELEASE_NOTES.md](../RELEASE_NOTES.md)（最顶部按 `## PodsStats X.Y.Z` 格式写好本版更新日志）
2. 本地跑一次确认没漏：
   ```bash
   python tools/check_repo.py --expected-version X.Y.Z
   ```
3. 核对本次暂存的文件，推送 `main` 并确认各端检查通过，再给通过验证的提交打标签。
   ```bash
   git diff --cached --check
   git commit -m "chore: 准备发版 X.Y.Z"
   git push origin main
   # 确认 GitHub Actions 对应提交检查通过
   git tag vX.Y.Z
   git push origin vX.Y.Z
   ```
   推送标签后 `Release` 工作流会自动启动，全部编完后就能直接在 GitHub Releases 页面看到全部安装文件：
   - `PodHours-<版本>-ios-arm64-adhoc.ipa`
   - `PodHours-<版本>-macos-arm64-installer.dmg` / `PodHours-<版本>-macos-x86_64-installer.dmg`
   - `PodHours-<版本>-android-universal-release.apk` / `PodHours-<版本>-wearos-universal-release.apk`
   - `PodHours-<版本>-windows-x86_64-installer.exe` / `PodHours-<版本>-windows-x86_64-portable.exe`
   - `PodHours-<版本>-linux-x86_64-portable.AppImage`
   - `SHA256SUMS.txt`

网页端与后端上线步骤见 [部署说明](DEPLOYMENT.md) · [English Build Guide](BUILD.en.md)。
