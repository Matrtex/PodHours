## PodsStats 3.4.3

### 简体中文
- **Apple 全生态三轮深度审查全面加固（macOS 23 项 + visionOS 22 项 + watchOS 23 项，累计 68 项修复与强化）**：
  - **macOS 原生端（23 项）**：补齐 App Sandbox 出站网络权限（`com.apple.security.network.client`），恢复云端 AI、本机 Ollama/LM Studio 与在线检查更新；手工编辑终结点地址与密钥保存改为原子校验隔离，按服务商隔离对话历史；修复多窗口并发删除误伤新导入数据、历史周期 WHO 暴露负荷口径与真实主力设备占比、ZIP CRC32 与体积/记录安全上限、损坏本地备份清理入口、本地 AI UTF-8 字节预算裁剪、跨午夜暂停时长一致性、音频配置变更监听、空间盲测异步竞态与 Intel 更新包架构匹配。
  - **visionOS 原生端（22 项）**：新增独立 3D 双层视差应用图标（`AppIcon.solidimagestack`）与构建流水线集成；运行时兼容探测 visionOS 27+ 有限健康历史授权起点以修正日均分母，支持可取消 HealthKit 分页查询与跨天回前台自动刷新；健康授权变化或空样本立即失效旧报告，精准区分备份损坏与锁屏数据保护故障；优化 `StatsEngine` 流式索引归并大幅压低大健康包内存峰值；「仅聆听工作台」应用锁放行设备目录/耳机工具/常规设置；听力测试与空间盲测强制校验外部耳机输出并完整恢复原 `AVAudioSession`；统一 WHO 负荷至实测口径并修正勋章左闭右开小时边界；补齐隐私清单磁盘容量声明（`E174.1`）与局域网 AI 说明；全 33 种语言 1,509 条词条 100% 补齐并清零 Swift 6 并发告警。
  - **watchOS 伴侣端与表盘（20 项缺陷 + 3 项隐私与路由加固）**：重构 `WatchHealthReader` 支持连续分页拉取、时间轴重叠去重、跨午夜/小时精确切分、30 天滑动窗口缓存淘汰、完整设备身份识别与真实今日佩戴会话次数；手表本地与手机同步快照独立持久化并按日期与鲜活度择优合并，杜绝首次读取僵死与过期手机摘要压制；补齐当日/近 7 天能量加权分贝、滚动 30 天与自然月区分、覆盖天数提示与设备截断提示；修复自选耳机表盘同步、节日主题跟随与全界面多语言一致（含 33 语系统健康权限弹窗）；补齐 App Group 隐私码（`1C8F.1`）、全应用锁表盘隐私遮罩、Always-On 全页敏感隐藏及全场景音频路由切换重置扫频确认。

### English
- **Apple Ecosystem Three-Round Audit Hardening (68 Fixes across macOS, visionOS, and watchOS)**:
  - **macOS Native (23 fixes)**: Added missing App Sandbox outbound network entitlement (`com.apple.security.network.client`) restoring Cloud AI, local Ollama/LM Studio, and update checks; enforced atomic endpoint/Keychain isolation and per-provider chat history; prevented cross-window deletion of newly imported reports; fixed historical WHO exposure load, real top-device share, ZIP CRC32/size guards, corrupted backup cleanup, local AI UTF-8 prompt budgeting, midnight pause consistency, audio reconfiguration handling, spatial blind-test races, and Intel DMG selection.
  - **visionOS Native (22 fixes)**: Added dedicated 3D parallax `AppIcon.solidimagestack` asset pipeline; added runtime-safe detection of limited HealthKit history authorization (`getEarliestAuthorizedSampleDate`), cancellable HealthKit paging, and foreground/midnight auto-refresh; cleared stale reports on revoked/empty HealthKit reads and distinguished true backup corruption from file-protection errors; refactored `StatsEngine` with index-grouped streaming union to cut peak memory; scoped Listening-Only App Lock properly; enforced external headphone verification and full `AVAudioSession` restoration in audio labs; aligned WHO load to measured duration and fixed badge hour boundaries; declared `NSPrivacyAccessedAPICategoryDiskSpace` (`E174.1`) and `NSLocalNetworkUsageDescription`; achieved 100% coverage across all 33 localizations (1,509 strings) with zero Swift 6 concurrency warnings.
  - **watchOS & Complications (20 fixes + 3 privacy/audio hardenings)**: Rebuilt `WatchHealthReader` with full pagination, timeline overlap deduplication, midnight/hour splitting, 30-day cache eviction, full device identity, and accurate today session counts; separated watch-local and phone-synced snapshots with freshness-based merging; added true energy-weighted daily/7-day dB, rolling 30-day vs calendar month, coverage notices, and truncation indicators; fixed featured headphone watch face sync, holiday opt-out sync, unified lock/home language plus 33-language HealthKit InfoPlist strings, App Group privacy reason (`1C8F.1`), full-lock complication redaction, Always-On privacy tagging across all pages, and route-change sweep confirmation reset.

---

## PodsStats 3.4.2

### 简体中文
- **全端三轮代码审查安全与隐私全面加固（累计修复 75 项缺陷）**：
  - **云端 AI 与密钥保护**：iOS / Android / Web 切换云端 AI 服务商预设时自动清空原 API Key 且不误启用；严格隔离本机与云端对话历史，不再将本机问答上下文发往云端；Web 端 API Key 迁出 `localStorage` 仅存当前会话 `sessionStorage` 并自动清理旧版明文；Android 引入 Keystore AES-GCM 加密存储密钥，iOS 改用事务型 Keychain 更新防密钥丢失；桌面端补齐云端 AI 主进程请求取消能力。
  - **数据解析与统计准确性全面校正**：
    - iOS：严禁手动补记污染公开排行榜实测时长与能量平均音量统计，修正未来时长、重复设备拆分、加载期刷新丢失、历史范围越界、听力测试播放失败仍出满分页、BLE 断开清理、每日通知重发过期摘要及外观备份不同步等 16 项问题；
    - Android：修复云端 AI 格式化崩溃（`%d` 格式化 `double`）、目录切页线程池闪退、CSV 秒/分/毫秒单位错算与时间轴去重、非音频记录误入、UTF-8 中文耳机名截断、跨日跨小时归属、Health Connect 翻页与步数聚合、仅耳机路由计入佩戴、音频线程竞争、应用锁独立弹窗穿透、硬件加密密钥存储与更新包 CPU 架构精准匹配等 30 项问题；
    - Web / PWA / 排行榜：修复 CSV 单位映射与音量百分比误当分贝、过滤非音频健康数据、隔离估算与实测分贝、支持真实 TSV 解析与大型 ZIP 超限显式报错、修正跨设备会话与同名不同设备空档误合并、按设备/日期范围重排去零并与 AI 对话范围一致、消除排行榜退出与自动同步竞态及日志昵称泄露、支持应用锁跨标签页即时同步并纳入 `/downloads`、改进 PWA 非打断更新与首访按需模块预缓存、修复非法日期锁死报告与双耳机同选残留旧结果、诊断报告 URL 脱敏及 Apple Silicon Mac 架构识别。

### English
- **Three-Round Cross-Platform Security, Privacy & Reliability Hardening (75 Issues Fixed)**:
  - **Cloud AI & Credential Safety**: Switching cloud AI presets on iOS, Android, and Web now clears any previous API Key instead of carrying it across providers; local and cloud chat histories are strictly isolated; Web moves API Keys out of `localStorage` into per-tab `sessionStorage` with automatic legacy cleanup; Android encrypts API Keys via Android Keystore AES-GCM; iOS uses atomic Keychain updates; Electron supports true main-process request cancellation.
  - **Data Parsing & Statistics Integrity**:
    - **iOS (16 fixes)**: Excluded manual sessions from public leaderboard totals and measured dB averages, blocked future-dated logs, fixed duplicate device splits, queued refreshes during HealthKit loads, fixed hearing-test failure handling, BLE cleanup, stale repeating reminders, and appearance backup sync.
    - **Android (30 fixes)**: Fixed Cloud AI `double`/`%d` formatting crashes, catalog executor crashes, CSV duration scaling and timeline deduplication, non-audio record filtering, UTF-8 XML device name truncation, midnight/UTC boundary clipping, Health Connect pagination and step aggregation, headphone-only playback routing, audio thread races, app-lock dialog coverage, and ABI-accurate update selection.
    - **Web / PWA / Leaderboard (29 fixes)**: Fixed CSV unit mapping, volume-percentage vs dB separation, measured-only acoustics, true TSV parsing, explicit oversized/overflow ZIP errors, device-scoped session/gap boundaries and AI feature alignment, leaderboard leave-vs-autosync race and nickname log scrubbing, cross-tab App Lock sync including `/downloads`, non-disruptive PWA updates and lazy worker precaching, invalid date range recovery, identical-device compare reset, diagnostic URL redaction, and Apple Silicon Mac detection.

---

## PodsStats 3.4.1

### 简体中文
- **iPad 专属桌面图标与大屏精细化适配**：
  - 为 iPad 新增独立桌面图标集（`AppIconPad`、3 款精选配色与 129 款多色变体，支持浅色 / 深色 / 着墨外观），基于 `1024x1024` SDF 抗锯齿与 `2x2` 有序抖动算法收细头梁与声波比例并扩大留白，编译期通过 `CFBundleIcons` 与 `CFBundleIcons~ipad` 自动分流映射；
  - 结合 `horizontalSizeClass` 同步优化 iPad 应用内首页星环舞台、设备卡片、设置/工具图标槽位及设备目录缩略图；修复 iPad 全屏铺满展示，并新增 **iPod touch (iOS 15+)** 专版构建目标与 **iPhone Duo** 双栏实机画廊。
- **全端海报社交直分享与 Android 稳定性加固**：
  - 支持将聆听报告海报一键直分享至微信、小红书、微博、QQ、抖音、X、Telegram 与 Instagram；
  - 修复 Android 主端与 Android Lite 冷启动闪退问题，并纳入 Android 模拟器自动化烟测门禁。
- **Web 工作台缓存防护、样式修正与界面精简**：
  - 静态站点导出启用内容哈希资产前缀及网络优先 PWA Service Worker 缓存策略，彻底消除新旧资源混用造成的缓存撕裂；
  - 统一 `/downloads` 全平台下载卡下方就地展开交互；修复亮色模式下 Web 设备目录卡片受 `content-visibility: auto` 直角裁切导致的四角阴影暗角，并柔化浅色投影质感；
  - 移除纯 Web 端更新日志弹窗中多余的「当前安装版本」「检查更新」及「进入应用自动检查更新」选项，修正无桥接鸿蒙系统浏览器的宿主误判，并同步发布完整 GitHub Wiki 使用手册。

### English
- **Dedicated iPad App Icons & Large-Screen Visual Refinements**:
  - Added a dedicated iPad app icon pipeline (`AppIconPad`, 3 featured styles, and 129 color variants supporting Light/Dark/Tinted appearances) powered by `1024x1024` SDF anti-aliasing and `2x2` ordered dithering with wider optical margins and slimmer proportions, automatically split between `CFBundleIcons` and `CFBundleIcons~ipad` at build time;
  - Scaled in-app icons, Star Halo hero stages, settings rows, and headphone directory thumbnails for regular width layouts on iPadOS, fixed full-screen iPad display framing, added **iPod touch (iOS 15+)** target builds, and shipped **iPhone Duo** landscape dual-pane screenshots.
- **Cross-Platform Poster Direct Sharing & Android Cold-Start Fix**:
  - Added one-tap poster sharing to WeChat, Xiaohongshu, Weibo, QQ, Douyin, X, Telegram, and Instagram across Apple, Android, Desktop, and Web clients;
  - Resolved cold-start crashes on both the main Android app and Android Lite, backed by automated Android Emulator smoke checks in CI.
- **Web Cache Integrity, Light-Mode Polish & UI Streamlining**:
  - Introduced content-hashed asset prefixes and network-first Service Worker caching for static deployments to eliminate stale bundle mismatches;
  - Unified `/downloads` to expand all platform cards inline; fixed clipped dark corners around light-mode catalog cards caused by `content-visibility: auto` paint containment and softened light-mode card shadows;
  - Removed redundant installed-version banners, manual update checks, and launch auto-check toggles on pure Web browsers, fixed HarmonyOS system-browser detection, and published the full bilingual GitHub Wiki.

---

## PodsStats 3.4.0

### 简体中文
- **全端自动更新直连 GitHub 下载与回退机制**：iOS / macOS / visionOS、Windows / Linux 桌面端、Android（主端 / Lite）与网页工作台检查更新时，先探测对应平台最新安装包是否可直连 GitHub 下载，可达则一键直接拉取/打开安装包，不可达时自动平滑回退至 GitHub Releases 发布页；更新日志「大版本」筛选改为严格按 `x.x.x` 首位 `x`（即仅 `x.0.0`）判定。
- **Android 与 Windows 原生 32 位 / 64 位双架构全覆盖**：
  - Android 新增原生 C11 JNI 字节流加速核心 `libpodhours_native.so`（适配 Android 15/16 16KB 页对齐与 R8 规则保护），同步发布 `arm64-v8a`（64 位）、`armeabi-v7a`（32 位）、`universal` 多版本 APK 及 Google Play `.aab`；
  - Windows 桌面端切换至最后一个完整支持 `win32-ia32` 的正式版 `electron@43.9.2`，同步打包发布 64 位（`x86_64`）与 32 位（`x86`）安装版及便携版 4 款 `.exe`。
- **官网独立多平台下载中心（`/downloads`）与自动设备检测**：新增参考现代跨端下载页布局的 `/downloads` 下载中心，打开官网即可自动检测访客系统与 32/64 位架构并优先置顶展示推荐安装包（支持 Android 32/64 位选择弹窗、iOS 原地二维码与直连 GitHub 下载）；同时官网冬季三件套特效（飘雪、边缘结冰、顶部积雪）改为默认全部开启。
- **云端多协议 AI、24 枚 Watch 质感勋章、通透度调节与 iOS 丝滑优化**：
  - 支持自定义终结点与多协议云端 AI（OpenAI / Responses / Anthropic Claude / Google Gemini / 预设主流服务商）及对话式聆听分析；
  - 全面扩充并重绘 24 枚 Apple Watch 质感金属全彩成就勋章，修正外沿积雪两侧圆弧贴合，全端新增液态玻璃通透度调节并优化 iOS 滚动与渲染帧率；
  - 替换全部 11 语 README 中的 iPhone 实机图，并新增 iPad Pro 13-inch（浅银白/深空灰）与 Apple Watch Ultra 3（浅原色钛银/深深空黑）原生实机双模画廊。

### English
- **Direct GitHub Auto-Update Downloads with Automatic Release Fallback**: Checking for updates across Apple (iOS/macOS/visionOS), Windows/Linux Desktop, Android/Lite, and Web now probes direct GitHub installer reachability first—downloading/opening the matching package directly when reachable and seamlessly falling back to GitHub Releases otherwise. The changelog "Major releases only" filter now strictly matches `x.0.0` major releases.
- **Native 32-bit & 64-bit Support for Android & Windows**:
  - Added a native C11 JNI acceleration library (`libpodhours_native.so`, 16KB page-aligned with R8 keep rules) on Android, shipping `arm64-v8a` (64-bit), `armeabi-v7a` (32-bit), `universal` APKs, and Google Play `.aab` bundles;
  - Switched Desktop to `electron@43.9.2` to ship full 64-bit (`x86_64`) and 32-bit (`x86`) Windows installer & portable `.exe` packages alongside Linux AppImage.
- **Dedicated Multi-Platform Download Center (`/downloads`) & Auto-Detection**: Launched `/downloads` with automatic visitor OS & 32/64-bit detection to highlight the recommended platform first (including Android 32/64-bit chooser modal, inline iOS QR code, and direct GitHub links); enabled all three winter effects (snowfall, corner frost, snowcaps) by default on the website.
- **Multi-Protocol Cloud AI, 24 Metallic Watch-Style Badges, Translucency & Refreshed Apple Gallery**:
  - Added custom multi-protocol cloud AI endpoints (OpenAI / Responses / Anthropic / Gemini + presets) with conversational listening analysis;
  - Redesigned 24 Apple Watch-inspired metallic achievement badges, refined snowcap corner curvature, added cross-platform Liquid Glass translucency controls, and eliminated iOS scroll jank;
  - Refreshed all iPhone simulator captures across 11 READMEs and added native iPad Pro 13-inch and Apple Watch Ultra 3 light/dark adaptive galleries.

---

## PodsStats 3.3.0

### 简体中文
- **全仓目录架构重构与强制工程规范上线**：将顶层目录规范归类为 `apple/`、`clients/`、`miniapps/`、`server/`、`tools/`、`docs/` 六大模块，并对 `apple/PodsStats/`、`apple/Shared/`、`server/web/{styles,scripts,data,images}` 内部彻底分门别类；统一全仓 `.editorconfig` / `.gitattributes` / Prettier / Ruff 格式化标准、全仓 LF 换行符、Swift `camelCase + CodingKeys` 命名规范及简体中文模块说明注释，并固化至 `AGENTS.md`、`docs/CONVENTIONS.md` 与 `tools/check_repo.py` 自动化门禁。
- **全平台接入隐私声明与透明数据边界**：新增中英双语 `PRIVACY.md` 与全端独立「隐私声明」入口与页面（Web 11 语弹窗、Desktop 菜单、HarmonyOS、iOS / macOS / visionOS / watchOS、Android 主端 / Lite / Wear OS、微信 / 支付宝 / 抖音小程序、安卓快应用与鸿蒙元服务），清晰披露原始数据零上传、零追踪与可选联网边界。
- **原生应用体验、趣味玩法与多端演进**：
  - iOS / iPadOS 第一个标签页由「今天」升级更名为 **「概览」（Overview）** 并换用 `square.grid.2x2` 图标，同步联动应用锁、自选背景、布局整理、33 语本地化与 11 语文档；
  - 全 App 端补齐应用内「检查更新」+「进入 App 自动检查更新」开关及全部 10 大 Web 趣味玩法（聆听时光机、12 枚全彩勋章、双耳机 PK、听音实验室 4 大件等）；
  - Android 全模块重构为 100% 零 WebView 纯原生 Java（主端 + Android Lite + Wear OS），Web 前端迁移至 React 19 + Vite 预渲染并接入 GitHub Pages 自定义域名（`https://podhours.daipai.dev/`）双模式回退，同时新增微信 / 支付宝 / 抖音小程序、安卓快应用、鸿蒙元服务与全端异形屏安全区手动适配；
  - 修复 iOS 诊断日志卡死、首页星环粒子动效、健康关联结论分析、语言跟随系统显示、应用锁按 Tab 区分以及 Web 多设备横评溢出与双耳机 PK 导出问题。
- **11 语 README 真机画廊重构**：引入 41 组（25 组 2026 OLED MacBook Pro 浅白/深灰 + 16 组 Xcode iOS 26 真机抓取 iPhone 18 Pro Max 冰川蓝/深空灰）随 GitHub 深浅色自动切换的全景功能展示图。

### English
- **Repository Reorganization, Formatting Unification & Automated Convention Gates**: Reorganized the repository into 6 clean top-level modules (`apple/`, `clients/`, `miniapps/`, `server/`, `tools/`, `docs/`) and categorized `apple/PodsStats/`, `apple/Shared/`, and `server/web/{styles,scripts,data,images}`. Unified formatting (`.editorconfig`, `.gitattributes`, Prettier, Ruff), LF line endings, Swift `camelCase + CodingKeys` naming, and concise Simplified Chinese module headers—enforced permanently via `AGENTS.md`, `docs/CONVENTIONS.md`, and `tools/check_repo.py`.
- **Cross-Platform Privacy Policy**: Added bilingual `PRIVACY.md` / `docs/PRIVACY.en.md` and dedicated in-app Privacy Policy views across Web (11 languages), Desktop, HarmonyOS, iOS/macOS/visionOS/watchOS, Android/Lite/Wear OS, WeChat/Alipay/Douyin mini-programs, Quick App, and HarmonyOS Atomic Service.
- **Native UX, Fun Labs & Multi-Platform Highlights**:
  - Renamed the first iOS/iPadOS tab from *Today* to **Overview** (`square.grid.2x2`) across navigation, App Lock, wallpaper pages, 33 Apple localizations, and 11 READMEs;
  - Added in-app Update Check + auto-check toggle and ported all 10 interactive Web fun features (Time Machine, 12 badges, VS Arena, Listening Lab) to native Apple & Android apps;
  - Rebuilt Android (`:app`, `:lite`, `:wear`) as 100% native zero-WebView Java, migrated Web UI to React 19 + Vite SSR prerendering with GitHub Pages custom-domain dual-fallback (`https://podhours.daipai.dev/`), added WeChat/Alipay/Douyin mini-programs, Quick App, HarmonyOS Atomic Service, and display-cutout manual inset tuning;
  - Fixed iOS diagnostics freeze, home particle ring motion, health correlation narrative insights, system-language picker label, per-tab App Lock, and Web comparison modal overflow / VS Arena export.
- **Refreshed 11-Language README Hardware Showcase**: Expanded to 41 adaptive light/dark `<picture>` showcases (25 MacBook Pro Silver/Space Gray + 16 Xcode iOS 26 simulator iPhone 18 Pro Max Glacier Blue/Space Gray captures).

---

## PodsStats 3.2.0

### 简体中文
- **全端本机 AI 聆听解读（NPU / GPU / CPU 自动择优）**：全面打破“仅限 Apple 端本地 AI”限制，按 `NPU → GPU → CPU` 自动调用本机最优算力离线生成护耳健康分、节律稳定度、沉浸度与个性化建议。网页端原生支持 **WebNN（NPU/GPU/CPU）**、**WebGPU WGSL Compute Shader**、**Chrome/Edge Built-in AI** 及 CPU 兜底；Windows / Linux 桌面端新增 **Windows NPU 硬件探测（Intel AI Boost / AMD Ryzen AI / Qualcomm Hexagon）**，支持 **Microsoft Foundry Local (Windows NPU / DirectML)**、Ollama、LM Studio 与本机 `.gguf`/`.onnx` 模型；Android 与鸿蒙端同步支持 SoC NPU / NNAPI / AICore / 麒麟 NPU 能力探测。
- **新增 HarmonyOS NEXT（鸿蒙原生 Stage 模型工程）**：在 `harmonyos/` 新增标准 API 12+ ArkTS 客户端工程，集成 `@kit.ArkWeb` 离线工作台、`@kit.AudioKit` 蓝牙/USB 耳机识别与音量估算持久化记录、`@kit.HealthServiceKit` 步数/心率健康摘要及原生本机 AI 桥接。
- **全厂商健康数据解析与 Android Health Connect 接入**：统一本地解析引擎新增支持 **华为运动健康 / 鸿蒙、三星健康（双表头 CSV/ZIP）、小米运动健康 / Zepp（嵌入式 JSON CSV）、OPPO 欢太健康 (OHealth)、vivo 健康、荣耀运动健康、Google Takeout 与 PodHours 通用 JSON/CSV**；首页新增 8 厂商可切换导出指南（全 11 语）；Android 端升级 `PlaybackMeter` 为持久化本机耳机监听记录器，并在 Android 14+ 原生接入 `HealthConnectManager` 只读步数/睡眠/静息心率与各厂商健康 App 快捷直达。
- **Apple / Web 全量多语言补齐与原生修复**：修复 Xcode 26 `StatsTabView` Debug 编译类型推导超时、无签名模拟器 `AppLock` 误锁及深色主题切换实时重绘问题；将 Apple 端 10 门核心语言（`en` / `zh-Hant` / `ja` / `ko` / `fr` / `de` / `es` / `pt-BR` / `ru` / `ar`）全部 867 条词条及 Web 端 11 语全部补满至 100% 覆盖。
- **11 语 README 真机双模视觉升级**：实拍 18 张 2026 OLED MacBook Pro（浅色模式银白 / 深色模式深空灰）与 4 张 iPhone 18 Pro Max（浅色模式冰川蓝 / 深色模式深空灰）原生实机图，并接入 GitHub 原生 `<picture>` 随深浅色主题自动切换。

### English
- **Cross-Platform On-Device AI Insights (NPU → GPU → CPU Auto-Fallback)**: Extended local AI listening insights beyond Apple to every platform with automatic `NPU → GPU → CPU` hardware selection, computing Hearing Health, Rhythm Stability, Immersion scores, and personalized guidance strictly on-device. Web browsers leverage **WebNN (NPU/GPU/CPU)**, **WebGPU WGSL Compute Shaders**, **Chrome/Edge Built-in AI**, and vectorized CPU fallback; Desktop adds **Windows NPU detection (Intel AI Boost / AMD Ryzen AI / Qualcomm Hexagon)** with **Microsoft Foundry Local (Windows NPU / DirectML)**, Ollama, LM Studio, and local `.gguf`/`.onnx` model support; Android and HarmonyOS NEXT expose SoC NPU/NNAPI/AICore/Kirin NPU capabilities.
- **Native HarmonyOS NEXT Client (`harmonyos/`)**: Added a full Stage-model ArkTS (API 12+) HarmonyOS project featuring an offline `@kit.ArkWeb` workbench, `@kit.AudioKit` headphone route & volume-estimated session persistence, `@kit.HealthServiceKit` steps/heart-rate summaries, and local AI hardware probing.
- **Multi-Vendor Health Parser & Android Health Connect**: Expanded the on-device parser to automatically detect and read **Huawei Health / HarmonyOS, Samsung Health (dual-header CSV/ZIP), Xiaomi Mi Fitness / Zepp (embedded-JSON CSV), OPPO OHealth, vivo Health, Honor Health, Google Takeout, and portable PodHours JSON/CSV** with an interactive 8-vendor export guide in 11 languages. Upgraded Android `PlaybackMeter` to persist headphone history locally and integrated native Android 14+ `HealthConnectManager` read-only summaries plus one-tap OEM health app launchers.
- **Apple Fixes & 100% Core Localization Coverage**: Fixed Xcode 26 Debug type-checker timeout in `StatsTabView`, unsigned-simulator `AppLock` lockout, and dark-to-dark backdrop reactivity; filled every missing key across all 10 core Apple `.lproj` bundles (867 keys each) and all 11 Web languages.
- **GitHub Adaptive Light/Dark Hardware Showcases**: Upgraded all 11 README files with `<picture>` adaptive screenshots (Silver White 2026 OLED MacBook Pro & Glacier Blue iPhone 18 Pro Max in light mode; Space Gray hardware in dark mode).

---

## PodsStats 3.1.0

### 简体中文
- **全球 15 大特殊节日系统、可折叠二级菜单与按日期自动切换**：新增圣诞夜、元旦跨年、冬日星夜、农历春节、情人节 / 七夕、元宵灯会、圣帕特里克节、樱花花见季、复活节 / 地球日、国际音乐日、端午节、中秋节、万圣夜、感恩节与开斋·星月夜共 15 套差异化节日主题；内建公历、农历（含除夕/闰月排除）、伊斯兰乌姆库拉历及复活节离线算法，支持「按节日日期自动切换」开关与可折叠二级菜单收纳，非冰雪节日自动卸除飘雪并切换为各自独立动态特效（天灯、烟花、花瓣、音符、落枫、孔明灯、蝙蝠星月等）。
- **圣诞夜浓厚氛围重构与全端圣诞树上线**：将圣诞夜深化为深邃松林夜色、高对比绯红（WCAG AA 6.26:1）与香槟暖金配色；新增四层覆雪冷杉圣诞树（含树顶星、礼盒与点击切灯互动）、彩灯挂串、徽标圣诞帽及互动水晶球角标，覆盖网页、Windows/Linux 桌面端、iPhone、iPad、Mac、Vision Pro、Apple Watch、桌面小组件、灵动岛、海报模板及 Android / Wear OS。
- **许可协议变更为非商业用途（严禁任何形式商用）**：将项目本体重构与原创代码由 MIT 变更为自定义 **PodHours Non-Commercial License**，明令禁止任何直接或间接商用、收费分发、广告变现、商业 SaaS 部署或闭源商业捆绑，同步更新 11 语 README、桌面端元数据、网页与 Apple 33 语声明页（内置第三方库仍遵守各自原始许可证）。
- **冬日积雪与底雪精细调优**：去除内嵌输入框、下拉框等子控件的顶沿积雪，仅保留外层卡片与弹窗上的 10 款差异化不重复雪帽样式；页面底部积雪精简为低存在感单层边角微融渐隐层，消除海浪式多层堆叠视觉疲劳。
- **跨平台无障碍（Accessibility）与 Clean URL 完善**：Web 端新增 `aria-activedescendant` 键盘全览、弹窗焦点回落、折叠区 `aria-expanded` 同步与实时播报及高对比/低透明适配；Apple、Android 与 Wear OS 增强 VoiceOver/TalkBack、标题语义与 48dp 触控热区；启用 `/catalog`、`/tools`、`/leaderboard`、`/report` 规范路径与静态内容哈希。
- **全端基础能力汇总**：延续 3.0.0 架构，完整集成 120Hz 高刷新率可调开关、发热与性能降频、Apple 隐私清单（`PrivacyInfo.xcprivacy`）、全端开源组件与非商用许可声明、参与公开榜单后可选「每次自动更新榜单」、1,777 款设备与 53 张高清透明实物图（含 110 款官方详尽参数）、离线多语言更新日志、GitHub Issue 一键反馈及诊断日志中心。

### English
- **15 Global Holiday Themes, Collapsible Submenu & Date Auto-Switching**: Added 15 distinct holiday themes (Christmas Eve, New Year's Eve, Winter Starlight, Lunar New Year, Valentine's / Qixi, Lantern Festival, St. Patrick's Day, Cherry Blossom Hanami, Easter / Earth Day, World Music Day, Dragon Boat Festival, Mid-Autumn Festival, Halloween, Thanksgiving, and Eid Starlight); built-in offline Gregorian, Chinese Lunar (New Year's Eve / leap-month safe), Islamic Umm al-Qura, and Easter calculators power an "Auto-switch by Holiday Date" toggle and collapsible submenu, replacing snow with bespoke animations (sky lanterns, fireworks, cherry blossoms, music notes, autumn maple leaves, bats & crescent moon, etc.).
- **Rebuilt Christmas Eve Atmosphere & Cross-Platform Christmas Tree**: Refreshed Christmas Eve with deep pine forest tones, WCAG AA-compliant crimson (6.26:1), and champagne gold accents; added a 4-tier snow-capped fir tree (with star topper, gift boxes, and clickable blinking fairy lights), string lights, Santa hat logo badges, and snowglobe accents across Web, Electron Desktop, Apple apps, Widgets, Live Activities, Share Posters, Android, and Wear OS.
- **License Transition to Strictly Non-Commercial**: Replaced MIT with the custom **PodHours Non-Commercial License** for original code and cross-platform enhancements, prohibiting any direct or indirect commercial use, paid distribution, ad monetization, commercial SaaS hosting, or closed-source commercial bundling across 11 README translations, Desktop metadata, Web, and 33 Apple `.lproj` localizations (bundled third-party libraries remain under their respective licenses).
- **Refined Snow Caps & Bottom Edge Fade**: Removed snow caps from nested inputs and selects, retaining 10 distinct non-repeating snow cap designs exclusively on outer cards and modal dialogs; simplified bottom viewport snow to a subtle corner-fading rim.
- **Accessibility (A11y) & Clean URLs**: Added `aria-activedescendant` keyboard navigation, modal focus restoration, live `aria-expanded` announcements, and high-contrast / reduced-transparency fallbacks on Web; enhanced VoiceOver/TalkBack semantics and 48dp touch targets on native apps; enabled clean routes (`/catalog`, `/tools`, `/leaderboard`, `/report`) and static cache-busting hashes.
- **Cross-Platform Core & Leaderboard Auto-Update**: Carried forward 120Hz frame-rate controls, thermal throttling mitigations, `PrivacyInfo.xcprivacy`, opt-in leaderboard auto-refresh, 1,777 audio devices with 53 transparent WebP cutouts and 110 curated full specs, offline multi-language changelog, GitHub Issue pre-fill feedback, and diagnostics logging.

---

## PodsStats 3.0.0

### 简体中文
- **iOS 高刷支持、性能与发热架构级优化**：开启 iPhone `CADisableMinimumFrameDurationOnPhone` 并提供「开启高刷新率 + 目标帧率（自动 / 120 Hz / 90 Hz / 80 Hz / 60 Hz）」可配置开关；重构滚动卡片移除多层嵌套 `.ultraThinMaterial` 实时模糊及外层离屏阴影，为霜花/雪帽与点阵时钟启用纹理光栅缓存，趋势图表与 1,777 款设备缩略图全面改为零主线程解码异步加载，消除滑动掉帧与 15 Pro Max 发烫。
- **安装包体积大幅缩减**：App 内 133 款图标预览改为 SwiftUI 实时渐变矢量绘制（剔除冗余 PNG），129 款备用图标改用 8-bit 索引调色板高压缩编码，本地推理库切至 `MinSizeRel`（`-Os`）按节裁剪，Xcode Release 开启 `-Osize`、`DEAD_CODE_STRIPPING`、符号表全面剥离与资产空间压缩。
- **全新视觉大屏与交互玩法**：iPhone、iPad 与网页端上线 LED 点阵时钟、音频频谱律动条、外发光平滑渐变波浪趋势曲线、24 小时极坐标点阵雷达时钟与黄金时段徽章、星尘粒子环设备舞台轮播（`AUTO-DETECTED`）以及自定义外观展示设备。
- **本机智能抠图、小组件联动与真实蓝牙电量**：iOS 设备详情页内置图片编辑与裁剪器，支持 iOS 17+ `Vision` 前景主体本机智能抠图与浅/深色背景预览；桌面小组件新增 4 套可选风格并支持实时预览联动；依托系统音频路由及标准 BLE GATT Battery Service（`0x180F`）真实展示外设连接状态与电量。
- **网页端趣味体验与海报导出全面进化**：新增零数据门槛「示例报告」、聆听时光机生活刻度、12 枚成就勋章、双耳机 PK 对决台、听音实验室（高频极限扫频、360° 空间声场盲测、冬日音景混音台、WHO 声暴露安全预算）及我的耳机柜；全端分享海报重构为多主题视觉大片（支持点阵霓虹、冬日霜雪、液态玻璃与黑胶唱片机样式）。
- **设备图标、官方描述与声学参数大升级**：全面重查并替换 9 张透明去背瑕疵及形态欠佳设备图（Apple TV 4K、MacBook Pro、AirPods Pro 3、EarPods USB-C、Nothing Ear (3)/Ear (a)、Sony WF-1000XM5、Harman Kardon Aura Studio 4 及车载 Hi-Fi 音响），新增 Sony WH-1000XM6、HUAWEI FreeBuds Pro 4、Marshall Major V 专属高清透明图（图库增至 53 张）；基于最新官方公开规格将 `device-specs.json` 详尽型号参数扩充至 110 款、系列前缀规则扩充至 39 组（照片精准关联 148 项，主库增补 `Sonos Ace` 共覆盖 1,777 款设备）。
- **合规隐私清单与全端开源许可声明**：Apple 全端工程新增强制 `PrivacyInfo.xcprivacy` 隐私清单与出口加密豁免声明；新增 `THIRD_PARTY_LICENSES.md` 并于 iOS 设置页及网页页脚提供「开源许可与免责声明」详情直达，全面覆盖第三方协议、品牌商标归属与非医疗诊断免责；网页工作台将「选择健康文件」独立为 Hero 下方的第二张卡片，完整展示首屏发光耳机主视觉。
- **全端更新日志、意见反馈与诊断日志中心**：iPhone、iPad、Mac、visionOS、Apple Watch、Android、Wear OS、Windows、Linux 及网页端全面上线离线可读、支持多语言与关键词检索的「更新日志 / Version History」（Apple 端同步融合 GitHub Releases 在线版本检测）及「意见反馈」直达入口；iOS 与网页端内置运行时诊断弹窗，实时追踪热控状态、内存占用与耗时并支持复制/导出 `.log`；全端按钮统一为 Apple 液态玻璃胶囊及圆形图标规范。
- **安全与工程收口**：升级并锁定桌面端传递依赖（`tar`、`minimatch`、`rimraf` 等），清零 Dependabot 安全告警与依赖漏洞。

### English
- **iOS High Refresh Rate & Thermal/Performance Overhaul**: Enabled `CADisableMinimumFrameDurationOnPhone` with selectable target FPS (`Auto / 120 / 90 / 80 / 60 Hz`); eliminated nested `.ultraThinMaterial` blur layers and offscreen card shadows, added raster texture caching for frost/snow and dot-matrix elements, and moved chart & 1,777-device thumbnail decoding off the main thread.
- **Aggressive Binary Size Reduction**: Replaced 133 static icon preview PNGs with SwiftUI vector gradients, indexed-palette compressed 129 alternate icons, compiled local inference with `MinSizeRel` (`-Os`), and enabled `-Osize`, dead code stripping, and symbol stripping in Release builds.
- **Visual Overhaul & Interactive Labs**: Launched LED dot-matrix clock, audio spectrum bars, glowing smoothed trend waves, 24-hour polar listening radar, particle-ring gear stage, and **Try Sample Report** (180-day simulation), alongside Time Machine, 12 Achievement Badges, VS Arena, Listening Lab (high-frequency sweep, 360° spatial soundstage blind test, Web Audio winter soundscape mixer, WHO exposure budget), Gear Locker, and 7 share poster themes.
- **On-Device Subject Cutout, Widget Styles & Real BLE Battery**: Added iOS 17+ Apple Vision foreground subject extraction/cropping on device sheets, 4 customizable Home Screen widget styles with live preview, and real peripheral battery readout via BLE GATT (`0x180F`) and system audio routing.
- **Catalog Artwork & Spec Expansion**: Replaced 9 flawed cutouts and added custom transparent 512×512 WebP renders for Sony WH-1000XM6, HUAWEI FreeBuds Pro 4, and Marshall Major V (53 cutouts total, 148 photo mappings, 110 detailed specs, 39 brand-series fallback rules, and 1,777 devices including `Sonos Ace`).
- **Privacy Manifest, Licenses, Changelog, Feedback & Diagnostics**: Added `PrivacyInfo.xcprivacy`, `THIRD_PARTY_LICENSES.md`, searchable offline changelog across all 10 targets, pre-filled GitHub Issue feedback, runtime thermal/memory diagnostics logs, and cleared Desktop Dependabot alerts.

---

## PodsStats 2.12.0

### 简体中文
- iPhone 和 iPad 的「今天」可切换日期。「统计」集中提供筛选、分析、分享、年度报告、个人纪录、健康关联与排行榜。没有记录时可从前两页直接打开数据来源。
- 「设备」整合输出检测、耳机工具、型号目录和对比。「个人」按数据与权限、目标与总结、外观和反馈排列。Mac 和 Vision Pro 使用设备、设置与导入菜单，Apple Watch 优先呈现摘要和同步状态。
- 网页、Windows、Linux 与 Android 的工作台可直接选取或拖入文件。导入后首个导航入口切到报告，趋势、日历和近期记录靠前。休息计时移入耳机工具，Android 在有报告时提供手表同步。
- 修复窄屏语言菜单、榜单周期按钮和应用锁下拉选项的遮挡。网页快捷日期按导出日计算，筛选更新期间暂停导出和手表同步。
- Apple 各端复用当日统计，历史日期、设备分组、年度报告和桌面趋势在后台计算。网页按需请求榜单，复用格式器，日历只计算所选日期的会话，静态资源支持条件请求。

### English
- Added date switching in iPhone/iPad **Today** and consolidated filters, insights, sharing, annual recaps, records, health correlations, and leaderboards in **Stats**; reorganized **Devices** and **Profile**, plus Watch/Mac/visionOS refinements.
- Streamlined Workbench import on Web, Desktop, and Android with report-first tab switching after import and Wear OS sync when matching records exist.
- Fixed narrow-screen menu/dropdown overlaps, anchored Web quick ranges to export dates, moved history/annual/trend calculations off the UI thread, and added `ETag` conditional caching.

---

## PodsStats 2.11.1

### 简体中文
- 修正大面板与首屏 Hero 的边缘冰裂衔接，不再在悬浮按钮高度断层；同步加密了网页和 Apple 全端的背景雪花。
- 网页顶栏的下载按钮和语言切换一样只保留图标，并为左上角品牌图标、顶栏 4 枚圆形按钮和每页首张顶部卡片配上贴合形状的积雪。
- 网页底部换成三栏液态玻璃页脚，方便直接切换视图、查看版本及直达开源下载页面。

### English
- Refined hero and card corner frost fracture continuity without breaks around floating controls and increased snowfall density across Web and Apple clients.
- Converted the top-bar download control to icon-only with shaped snow caps across top bar buttons, logo, and primary page cards, plus a three-column Liquid Glass footer.

---

## PodsStats 2.11.0

### 简体中文
- 全站网页与 Apple 客户端换装 Apple Liquid Glass 液态玻璃设计：加入 14 套带搜索栏的主题配色，语言切换改成纯地球图标入口并支持搜索。
- 新增冬季氛围特效（雪花飘落、右上角与左下角冰裂纹、顶沿积雪），支持默认展示或随时分项开关。
- 设备目录扩充到 1,776 款音频设备（涵盖耳机、音箱、车载音响、解码器与助听器等），加入 50 张透明背景实物图和详情参数弹窗。
- 统一网页全站下拉选择框样式并支持搜索；新增 `Check` 轻量查错、`Release` 标签全端自动发版与 `Cleanup` 定时清理工作流。

### English
- Introduced Apple Liquid Glass styling, 14 searchable theme palettes, searchable globe language selector, and toggleable winter effects (snowfall, asymmetric corner frost fractures, snow caps).
- Expanded the device catalog to 1,776 models with 50 transparent product images and unified searchable dropdowns, plus `Check`, `Release`, and `Cleanup` GitHub Actions workflows.

---

## PodsStats 2.10.0

### 简体中文
- 新增可选应用锁。iPhone、iPad、Mac、Vision Pro、Android 和 Wear OS 可使用设备支持的系统验证和独立四位数字 PIN。Apple Watch、Windows 和 Linux 可使用四位数字 PIN。兼容浏览器可在 HTTPS 上设置系统验证。
- 可保护整个应用或仅保护聆听工作台，分别设置单次解锁期限和后台重新锁定时间，也可手动立即锁定。应用锁默认关闭。
- 网页浅色主题保留首页耳机背景图，语言菜单使用与配色菜单一致的样式。
- 发布包与 Actions 制品采用统一的版本、平台、架构和包类型命名。

### English
- Added optional App Lock across all platforms with 4-digit PIN and biometric/WebAuthn system verification, scoped protection (full app or workbench-only), unlock expiry, and background auto-relock timers.
- Standardized cross-platform artifact naming (`PodHours-<ver>-<platform>-<arch>-<type>`).

---

## PodsStats 2.9.0

### 简体中文
- macOS 14 及以上分芯片提供下载。打开苹果菜单 →「关于本机」，显示 Apple M 系列芯片时选 `PodHours-macOS-Apple-Silicon-arm64.dmg`，显示 Intel 处理器时选 `PodHours-macOS-Intel-x86_64.dmg`。
- iPhone 和 iPad 新增「个人 → 权限管理」，支持一键申请、检查状态和按功能申请。可管理健康读取、每日通知、照片添加和耳机头部动作，并查看实时活动开关。健康项目允许读取的具体内容可在系统设置中核对。
- iPhone 和 iPad 首页首次读取健康数据时，进度圈和提示文字在可见区域内居中。
- 修复手机网页语言按钮显示不全、导航换行后遮挡标题的问题。设备筛选和海报配色支持长选项换行，窄屏上可通过地球图标切换语言。
- iPhone 和 iPad 的日期、语言、统计和分享控件会按可用空间调整布局。优化 Mac、Vision Pro、手表和小组件的长文本显示，以及 Android 深色模式和折叠屏布局。
- iPhone 和 iPad 的「今天」新增日历和逐日切换，可查看所选日期的概览、会话、耳机和趋势，并快速回到今天或导出日。
- iPhone 和 iPad 新增本机信息、蓝牙输出记忆与复检、最近检测时间和 Apple「查找」入口。兼容 AirPods 可查看空间音频提示、检测头部动作并访问 Apple 的密封测试、聆听模式和清洁指南。
- Apple 各端、Android、Wear OS、Windows、Linux 和网页新增耳机工具，提供降噪听感评分对比、左右耳贴合自评、清洁清单、护理日期、取下耳机后的短扫频和复听。
- 网页、Windows、Linux 与 Android 手机共用 11 种语言的工具界面。Android 手机接入本机及音频输出检测、蓝牙设置与 Google 查找。
- Windows 新增 x64 安装版 EXE，支持选择安装位置、创建开始菜单入口和通过系统设置卸载。便携版继续提供。

### English
- Added Apple Silicon & Intel macOS `.dmg` splits, iOS permissions manager, calendar day-by-day browser, Bluetooth output detection & Find My / Google Find shortcuts, cross-platform Audio Tools (ANC, seal check, cleaning sweep) in 11 languages, and Windows x64 installer EXE.

---

## PodsStats 2.8.0

### 简体中文
- 网页新增面向生成式搜索的优化。增加可直接读取的统计口径和隐私说明、结构化元数据、`robots.txt` 和 `sitemap.xml`。浏览器地区和时区在设备和数据来源区显示。
- iPhone 和 iPad 新增健康关联分析，可选近 7、30 或 90 天。按天比较聆听时长和步数、运动时间、睡眠、静息心率及心率变异性。HealthKit 已同步的 iPhone 与 Apple Watch 数据在本机合并。
- 健康分析提供云端公开榜单对比。可查看参榜人数和本机同周期已读取时长。单个榜达到 10 位参与者时显示平均值、中位数和第 90 百分位。健康数据留在本机。
- Siri 与快捷指令扩展到今日佩戴次数、每日目标进度、累计聆听时长、今日最常用耳机和数据更新时间。

### English
- Added Health Correlations (7/30/90 days comparing listening hours against steps, sleep, exercise, resting HR, and HRV), leaderboard statistical benchmarks (mean/median/P90), expanded Siri Shortcuts, and SEO/GEO metadata (`robots.txt`, `sitemap.xml`).

---

## PodsStats 2.7.0

### 简体中文
- Apple Watch 支持在表上请求同步 iPhone 摘要，显示每日目标进度及数据更新时间。今日和近七天表盘组件会区分过期和没有数据的状态。
- 新增 Wear OS 伴侣。Android 手机上的健康文件导入完成后，可以经确认把当前报告摘要发到已配对的手表。手机和手表 APK 使用相同的发行签名。
- iPhone 和 iPad 的「个人 → 应用图标」提供 133 款图标的实际预览，可在 App 内切换主屏幕图标。
- 「个人 → 设置备份」可选开启自动备份。选择 iCloud 云盘或其他可用文件夹后，App 在前台自动保存变更的设置，也可立即备份。原有手动导入和导出仍可使用。
- iPhone 新增锁屏实时活动和灵动岛进度。每日总结通知支持自选时间，可显示缓存的聆听摘要。聆听地图可以记录城市手记，并按需查询天气和空气质量。
- 更新 App 的今日概览、报告、设备卡和液态玻璃视觉。新增 Windows、Linux、Android 分发包及 macOS DMG。Android 支持系统文件选择器、音频输出清单和 Surface Duo 双屏布局。

### English
- Launched Apple Watch & Wear OS companions, 133 alternate iOS app icons, automatic iCloud/folder settings backup, Lock Screen Live Activities & Dynamic Island progress, daily summary notifications, Listening Map with weather/AQI lookup, and Electron/Android builds.

---

最低版本为 iOS／iPadOS 16、watchOS 10、macOS 14、Android 6.0 和 Wear OS 2（API 28）。Wear OS 同步需要 Google Play 服务。IPA 采用 ad-hoc 签名，安装与配对前须按文档重签。macOS DMG 包含 ad-hoc 签名的 App。
Minimum supported OS versions: iOS/iPadOS 16, watchOS 10, macOS 14, Android 6.0, and Wear OS 2 (API 28; requires Google Play services). IPA and macOS DMG releases use ad-hoc signing; follow [docs/BUILD.en.md](docs/BUILD.en.md) to re-sign before device installation.
