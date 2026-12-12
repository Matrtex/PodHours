# 构建与发布

PodsStats 使用 SwiftUI 和 XcodeGen。iPhone 与 iPad 支持 iOS／iPadOS 16 及以上，Watch 伴侣支持 watchOS 10 及以上。当前源码还包含 macOS 14 和 visionOS 1 起的原生目标。使用 Xcode 26.3 或更新版本构建，设备安装所需的签名和配置文件由自己的 Apple Developer 团队提供。

## 环境与工程生成

在 macOS 上安装 Xcode 及其命令行工具，并准备 Python 3.9 和 CMake 3.28 或更新版本。首次构建需要联网下载 XcodeGen、ZIPFoundation 与本地 Qwen 使用的 llama.cpp 源码。仓库中的 [project.yml](../project.yml) 是目标、版本号、Bundle ID 和签名能力的配置来源。

在仓库根目录运行：

```bash
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-version
python3 --version
cmake --version
bash tools/prepare_project.sh
open PodsStats.xcodeproj
```

`tools/prepare_project.sh` 下载锁定版本的 XcodeGen 和 llama.cpp 并校验 SHA-256，随后生成图标和 `PodsStats.xcodeproj`。Xcode 为当前 SDK 编译 CPU 推理静态库，模型权重由用户在 App 内导入。修改目标配置时编辑 `project.yml` 并重新生成工程。Xcode 通过 Swift Package Manager 解析项目锁定的 ZIPFoundation 版本。

音频设备目录和型号别名分别位于 [headphone-models.txt](../server/web/headphone-models.txt) 和 [headphone-aliases.txt](../server/web/headphone-aliases.txt)。网页直接读取这两份静态资源，iPhone、iPad、Mac 和 Vision Pro 在编译时将它们打包。添加新条目时应保留已发布的标准名称，使用单独的别名行记录不同市场名称或型号编号，避免同一别名指向多款设备。涉及原厂车载方案时，应明确车系和方案，保留可能因配置或地区而变化的选装范围。

网页和原生端共用 [设备照片清单](../server/web/device-photos.json) 与 [WebP 资源](../server/web/device-photos/)。照片以标准型号关联，详情页提供作者、作品出处和许可。项目仅缩放原图并转换为 WebP，各照片继续适用清单中的独立许可。扩充时核对具体型号和变体，并登记作者、许可及原始作品链接。

## 编译与检查

如只需要验证编译，可按 CI 的配置构建通用 iOS 目标：

```bash
xcodebuild -project PodsStats.xcodeproj -scheme PodsStats \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build/DD \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGNING_IDENTITY="" \
  build
```

构建结果位于 `build/DD/Build/Products/Release-iphoneos/PodsStats.app`，其中嵌入 iOS 小组件和 Watch 伴侣。CI 还会运行现有的独立统计检查：

```bash
mkdir -p build
swiftc -O PodsStats/Stats.swift Tests/StatsCheck/main.swift -o build/statscheck
./build/statscheck
```

统计检查使用仓库已有的用例覆盖时长、日期与会话计算等逻辑。HealthKit 授权、可选健康项目读取、App Group 数据刷新、Watch 同步和系统分享需在签名设备上检查。

## 构建 macOS 和 visionOS

生成工程后，选择 `PodsStatsMac` 方案在「My Mac」运行，或为 `PodsStatsVision` 方案选择已安装的 visionOS 模拟器。两个目标共享文件导入和报告代码。可用以下命令进行无签名编译检查。

```bash
for arch in arm64 x86_64; do
  xcodebuild -project PodsStats.xcodeproj -scheme PodsStatsMac -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath "build/DD-$arch" \
    ARCHS="$arch" ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO build || exit 1
  lipo -archs "build/DD-$arch/Build/Products/Release/PodsStatsMac.app/Contents/MacOS/PodsStatsMac"
done
xcodebuild -project PodsStats.xcodeproj -scheme PodsStatsVision -destination 'generic/platform=visionOS' CODE_SIGNING_ALLOWED=NO build
```

`PodsStatsMac` 使用 App Sandbox 与用户选取文件权限。`PodsStatsVision` 在实体设备上读取健康记录时需要 HealthKit 签名能力及系统授权。GitHub Actions 的 [Build macOS and visionOS](../.github/workflows/build-native-platforms.yml) 可手动验证两个方案的编译。

## 真机签名

为 iPhone 与 Watch 构建时，在 Xcode 的 **Signing & Capabilities** 中为下表四个目标选择同一个开发者团队，并配置对应的 Bundle ID 和 provisioning profile。

| Xcode 目标 | Bundle ID | 签名能力 |
| --- | --- | --- |
| `PodsStats` | `com.erdong97.podsstats` | HealthKit、App Groups |
| `PodsStatsWidgets` | `com.erdong97.podsstats.widgets` | App Groups |
| `PodsStatsWatch` | `com.erdong97.podsstats.watch` | App Groups |
| `PodsStatsWatchWidgets` | `com.erdong97.podsstats.watch.widgets` | App Groups |

自建签名时，用自己团队可注册的标识替换 Bundle ID，保持嵌套 App 和扩展的前缀关系。将 `PodsStatsWatch` 的 `WKCompanionAppBundleIdentifier` 同步设为新的 iOS 主 App Bundle ID。为四个目标配置同一个已注册的 App Group，并同步更新 [Shared/ListeningSnapshot.swift](../Shared/ListeningSnapshot.swift) 中的 `ListeningSnapshot.group`。主 App 与 iOS 小组件在 iPhone 上通过 App Group 共享快照，Watch 伴侣收到同步后向 Watch 本机的 App Group 写入快照。

GitHub Release 的 iOS IPA 使用 CI 的 `codesign --sign -` 签名，不带适用于用户设备的 provisioning profile。真机安装前需要为主 App 和嵌入的三个目标重新签名。HealthKit 直读取决于主 App 的签名能力、设备数据和系统授权。

## 平台与分发

| 平台 | 构建目标 | 数据入口 |
| --- | --- | --- |
| iPhone 和 iPad | iOS、iPadOS 16 起，IPA | HealthKit 耳机音频暴露、Apple 健康 ZIP／XML。实时活动需要 iOS 16.2 或更高版本，并由系统和硬件决定展示位置。 |
| Apple Watch | watchOS 10 起，随 IPA 安装 | 接收 iPhone 同步的摘要。 |
| Mac | macOS 14 起，按 Apple 芯片（arm64）和 Intel（x86_64）分别提供 DMG | Apple 健康 ZIP／XML。 |
| Apple Vision Pro | visionOS 1 起，原生 App | Apple 健康 ZIP／XML，以及 HealthKit 在该设备上提供的记录。 |
| Windows | x64 安装版和便携版 EXE | Apple 健康 ZIP／XML。 |
| Linux | x64 AppImage | Apple 健康 ZIP／XML。 |
| Android | Android 6.0 起，APK。需要支持 ES Modules 和 Web Worker 的 System WebView | 文件选择器读取 Apple 健康 ZIP／XML。AudioManager 提供可用输出设备。 |
| Wear OS | API 28 起，独立 APK | Android 手机通过 Wear OS Data Layer 发送已确认的报告摘要。 |
| 网页 | 支持 ES Modules 和 Web Worker 的浏览器 | ZIP／XML，本机文件访问权限和音频输出选择取决于浏览器。 |

`Build macOS and visionOS` 工作流按目标架构编译 App 和本地推理库，分别生成 `arm64` 与 `x86_64` 的 DMG。两个版本均使用 ad-hoc 签名。面向公开分发的 Developer ID 签名与 Apple 公证需要相应开发者团队配置。

Windows 和 Linux 使用 Node.js 22，从仓库根目录执行：

```bash
npm --prefix desktop ci
npm --prefix desktop start
npm --prefix desktop run package:win
npm --prefix desktop run package:linux
```

桌面产物写入 `desktop/dist`。Windows 构建同时生成 `-installer.exe` 安装版和 `-portable.exe` 便携版。安装向导可以选择安装范围和位置，安装后可从开始菜单启动，也可在 Windows「设置 → 应用」卸载。便携版双击即可运行。

`Build Windows and Linux` 在对应的原生 runner 上构建。Windows 的两个 EXE 分别上传。当前 Windows EXE 未配置代码签名证书。Linux 生成 AppImage。若构建便携归档，解压后运行 `PodHours/podhours-desktop`，发行版须提供 Electron 所需的桌面库和 Chromium 沙盒支持。

Android 使用 JDK 17、Android SDK Platform 36、Build Tools 36.0.0 和 Gradle 8.13。Windows 上应从英文路径构建，例如 `D:\workspace\podhours-local`，AGP 会拒绝含非 ASCII 字符的项目路径。

```bash
cd android
gradle :assembleDebug :wear:assembleDebug
```

手机和手表调试 APK 分别位于 `android/build/outputs/apk/debug/` 和 `android/wear/build/outputs/apk/debug/`。同一台构建机生成的两个调试包可一起用于联调。

`main` 使用 `PODHOURS_ANDROID_KEYSTORE_BASE64` 和 `PODHOURS_ANDROID_KEYSTORE_PASSWORD` 两个 Actions secret 签署发行 APK，密钥别名为 `podhours`。分发时使用同一次成功构建的手机和手表 APK，后续版本继续使用同一密钥。曾安装本地调试包的设备需要先卸载调试包才能安装发行 APK。

## GitHub Actions 与发行

分发文件采用 `PodHours-<版本>-<平台>-<架构>-<类型>.<扩展名>`。Actions 制品名与包的文件名去掉扩展名后相同，下载 ZIP 后得到的包可以原名上传到 Release。既有 Release 可按当时的文件名下载。

| 平台 | Release 附件文件名 |
| --- | --- |
| iPhone、iPad 和 Apple Watch | `PodHours-<版本>-ios-arm64-adhoc.ipa` |
| Apple 芯片 Mac | `PodHours-<版本>-macos-arm64-installer.dmg` |
| Intel 芯片 Mac | `PodHours-<版本>-macos-x86_64-installer.dmg` |
| Android 手机 | `PodHours-<版本>-android-universal-release.apk` |
| Wear OS | `PodHours-<版本>-wearos-universal-release.apk` |
| Windows 安装版 | `PodHours-<版本>-windows-x86_64-installer.exe` |
| Windows 便携版 | `PodHours-<版本>-windows-x86_64-portable.exe` |
| Linux | `PodHours-<版本>-linux-x86_64-portable.AppImage` |

Android 和 Wear OS 的 `universal` 表示没有按 CPU 架构拆包。Actions 调试 APK 用 `-debug.apk` 后缀。

| 操作 | 结果 |
| --- | --- |
| 向 `main` 推送，或手动运行 **Build IPA** 且留空 `release_tag` | 生成 iOS IPA 制品。`main` 构建成功时同时更新 `dist` 分支的带版本号 IPA、日志和 `build-status.txt`。 |
| 在 `main` 手动运行 **Build IPA**，填入与 App 版本一致的 `release_tag` | 校验 `v<CFBundleShortVersionString>`，以运行对应的 commit 创建 GitHub Release，并上传同名 IPA。 |
| 运行 **CodeQL Advanced** | 分别分析 Actions、Python 和 Swift。Swift 先生成工程，再以 Xcode 手动构建供 CodeQL 分析。 |

发布时同步更新 `project.yml`、`android/build.gradle`、`desktop/package.json`、`desktop/package-lock.json` 和 [RELEASE_NOTES.md](../RELEASE_NOTES.md)。IPA 工作流当前默认使用 `macos-15-intel`。发布完成后，核对各工作流的 commit SHA、`dist` 中 `build-status.txt`、Release 标签和附件摘要。

`dist` 由工作流强制更新。旧 `main` 提交的重跑也有可能覆盖该分支，复验当前版本应从当前 `main` 手动运行。构建失败时优先检查 Actions 的失败步骤和可用的 `PodHours-ios-arm64-build-logs-<运行编号>` 制品。

工作流定义见 [Build IPA](../.github/workflows/build-ipa.yml) 和 [CodeQL Advanced](../.github/workflows/codeql.yml)。网页版和榜单服务的部署流程见 [部署指南](DEPLOYMENT.md)。
