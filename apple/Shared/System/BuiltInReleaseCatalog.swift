// 随包内置的脱机历史发行说明目录。

import Foundation

enum BuiltInReleaseCatalog {
    struct Seed {
        let version: String
        let stage: String
        let isMajor: Bool
        let title: String
        let bullets: [String]
    }

    static func normalizeLanguage(_ raw: String) -> String {
        let lower = raw.replacingOccurrences(of: "_", with: "-").lowercased()
        if lower.hasPrefix("zh-hant") || lower.contains("-tw") || lower.contains("-hk") || lower.contains("-mo") {
            return "zh-Hant"
        }
        if lower.hasPrefix("zh") { return "zh-Hans" }
        if lower.hasPrefix("ja") { return "ja" }
        if lower.hasPrefix("ko") { return "ko" }
        if lower.hasPrefix("fr") { return "fr" }
        if lower.hasPrefix("de") { return "de" }
        if lower.hasPrefix("es") { return "es" }
        if lower.hasPrefix("pt-br") || lower == "pt" { return "pt-BR" }
        if lower.hasPrefix("ru") { return "ru" }
        if lower.hasPrefix("ar") { return "ar" }
        return "en"
    }

    static func entries(for lang: String) -> [Seed] {
        [
            Seed(
                version: "3.4.3",
                stage: "2026-12",
                isMajor: false,
                title: title343[lang] ?? title343["en"]!,
                bullets: bullets343[lang] ?? bullets343["en"]!
            ),
            Seed(
                version: "3.4.2",
                stage: "2026-12",
                isMajor: false,
                title: title342[lang] ?? title342["en"]!,
                bullets: bullets342[lang] ?? bullets342["en"]!
            ),
            Seed(
                version: "3.4.1",
                stage: "2026-12",
                isMajor: false,
                title: title341[lang] ?? title341["en"]!,
                bullets: bullets341[lang] ?? bullets341["en"]!
            ),
            Seed(
                version: "3.4.0",
                stage: "2026-12",
                isMajor: false,
                title: title340[lang] ?? title340["en"]!,
                bullets: bullets340[lang] ?? bullets340["en"]!
            ),
            Seed(
                version: "3.3.0",
                stage: "2026-12",
                isMajor: false,
                title: title330[lang] ?? title330["en"]!,
                bullets: bullets330[lang] ?? bullets330["en"]!
            ),
            Seed(
                version: "3.2.0",
                stage: "2026-12",
                isMajor: false,
                title: title320[lang] ?? title320["en"]!,
                bullets: bullets320[lang] ?? bullets320["en"]!
            ),
            Seed(
                version: "3.1.0",
                stage: "2026-12",
                isMajor: false,
                title: title310[lang] ?? title310["en"]!,
                bullets: bullets310[lang] ?? bullets310["en"]!
            ),
            Seed(
                version: "3.0.0",
                stage: "2026-12",
                isMajor: true,
                title: title300[lang] ?? title300["en"]!,
                bullets: bullets300[lang] ?? bullets300["en"]!
            ),
            Seed(
                version: "2.12.0",
                stage: "2026-12",
                isMajor: false,
                title: title2120[lang] ?? title2120["en"]!,
                bullets: bullets2120[lang] ?? bullets2120["en"]!
            ),
            Seed(
                version: "2.11.1",
                stage: "2026-12",
                isMajor: false,
                title: title2111[lang] ?? title2111["en"]!,
                bullets: bullets2111[lang] ?? bullets2111["en"]!
            ),
            Seed(
                version: "2.11.0",
                stage: "2026-12",
                isMajor: false,
                title: title2110[lang] ?? title2110["en"]!,
                bullets: bullets2110[lang] ?? bullets2110["en"]!
            ),
            Seed(
                version: "2.10.0",
                stage: "2026-11",
                isMajor: false,
                title: title2100[lang] ?? title2100["en"]!,
                bullets: bullets2100[lang] ?? bullets2100["en"]!
            ),
            Seed(
                version: "2.9.0",
                stage: "2026-10",
                isMajor: false,
                title: title290[lang] ?? title290["en"]!,
                bullets: bullets290[lang] ?? bullets290["en"]!
            ),
            Seed(
                version: "2.8.0",
                stage: "2026-09",
                isMajor: false,
                title: title280[lang] ?? title280["en"]!,
                bullets: bullets280[lang] ?? bullets280["en"]!
            ),
            Seed(
                version: "2.7.0",
                stage: "2026-08",
                isMajor: false,
                title: title270[lang] ?? title270["en"]!,
                bullets: bullets270[lang] ?? bullets270["en"]!
            ),
        ]
    }

    private static let title343: [String: String] = [
        "zh-Hans": "Apple 全生态深度加固：macOS 网络权限、visionOS 3D 图标与 33 语全覆盖、watchOS 精准去重引擎",
        "zh-Hant": "Apple 全生態深度加固：macOS 網路權限、visionOS 3D 圖示與 33 語全覆蓋、watchOS 精準去重引擎",
        "en": "Apple Ecosystem Hardening: macOS Networking, visionOS 3D Icon & 33-Language Coverage, watchOS Engine Rebuild",
        "ja": "Apple 全製品強化：macOS ネットワーク権限、visionOS 3D アイコン＆33言語完全対応、watchOS 集計刷新",
        "ko": "Apple 생태계 전면 강화: macOS 네트워크 권한, visionOS 3D 아이콘·33개 언어 완비, watchOS 엔진 개편",
        "fr": "Renforcement Apple : réseau macOS, icône 3D visionOS & 33 langues complètes, moteur watchOS refondu",
        "de": "Apple-Ökosystem-Update: macOS-Netzwerk, visionOS 3D-Icon & 33 Sprachen komplett, watchOS-Engine erneuert",
        "es": "Refuerzo Apple: red en macOS, icono 3D visionOS y 33 idiomas completos, motor watchOS renovado",
        "pt-BR": "Reforço Apple: rede no macOS, ícone 3D visionOS e 33 idiomas completos, motor watchOS renovado",
        "ru": "Укрепление экосистемы Apple: сеть macOS, 3D-иконка visionOS и 33 языка, обновлённый движок watchOS",
        "ar": "تعزيز منظومة Apple: شبكة macOS وأيقونة visionOS ثلاثية الأبعاد و33 لغة كاملة ومحرك watchOS المحدّث",
    ]

    private static let bullets343: [String: [String]] = [
        "zh-Hans": [
            "macOS 原生端（23 项）：补齐沙盒网络权限恢复云端 AI/本机 Ollama 与在线检查更新，强化凭据隔离、多窗口防误删、ZIP CRC32 安全上限、本地 AI 上下文裁剪与 Intel 安装包识别。",
            "visionOS 原生端（22 项）：新增 3D 分层图标 AppIcon.solidimagestack，支持有限健康历史授权探测、可取消分页与跨天刷新、流式归并降内存、仅工作台应用锁、耳机路由强校验、33 语 1,509 条词条全覆盖与 Swift 6 零警告。",
            "watchOS 与表盘（23 项）：重构 WatchHealthReader 分页去重与跨午夜切分，智能合并手机与手表最新摘要，修正当日/7 天加权分贝、滚动 30 天、自选耳机表盘、全应用锁表盘隐私遮罩与全页 Always-On 隐私保护。",
        ],
        "zh-Hant": [
            "macOS 原生端（23 項）：補齊沙盒網路權限恢復雲端 AI／本機 Ollama 與線上檢查更新，強化憑證隔離、多視窗防誤刪與 ZIP CRC32 安全上限。",
            "visionOS 原生端（22 項）：新增 3D 分層圖示、有限健康歷史授權偵測、串流歸併降記憶體、耳機路由強校驗、33 語全覆蓋與 Swift 6 零告警。",
            "watchOS 與錶面（23 項）：重構手錶健康分頁去重與跨午夜切分，智慧合併最新摘要，修正加權分貝、捲動 30 天、自選耳機錶面與全應用鎖錶面遮罩。",
        ],
        "en": [
            "macOS Native (23 fixes): added App Sandbox outbound networking for Cloud AI, Ollama & updates, plus credential isolation, cross-window safety, ZIP CRC32 checks, local AI prompt budgeting, and Intel DMG matching.",
            "visionOS Native (22 fixes): added 3D AppIcon.solidimagestack, limited HealthKit history detection, cancellable queries, streaming union memory reduction, headphone-verified labs, full 33-language coverage, and zero Swift 6 warnings.",
            "watchOS & Complications (23 fixes): rebuilt WatchHealthReader with paging, deduplication & midnight splitting, freshness-based sync merging, weighted daily/7d dB, rolling 30d, featured watch face sync, and App Lock / Always-On privacy redaction.",
        ],
    ]

    private static let title342: [String: String] = [
        "zh-Hans": "全端三轮代码审查安全加固：AI 密钥隔离、统计与解析精度修正及跨端稳定性提升",
        "zh-Hant": "全端三輪程式碼審查安全加固：AI 金鑰隔離、統計與解析精度修正及跨端穩定性提升",
        "en": "Cross-Platform Audit Hardening: AI Credential Safety, Parsing & Stats Accuracy & Stability",
        "ja": "全プラットフォーム監査強化：AI キー保護・解析および統計精度修正・安定性向上",
        "ko": "전 플랫폼 코드 감사 보안 강화: AI 키 격리, 파싱·통계 정확도 개선 및 안정성 향상",
        "fr": "Durcissement multi-plateforme : sécurité des clés IA, précision d'analyse et stabilité",
        "de": "Plattformübergreifendes Audit-Update: KI-Schlüsselschutz, Analysepräzision & Stabilität",
        "es": "Refuerzo integral de auditoría: claves IA aisladas, precisión de análisis y estabilidad",
        "pt-BR": "Reforço multiplataforma: isolamento de chaves IA, precisão de análise e estabilidade",
        "ru": "Аудит безопасности всех платформ: защита ключей ИИ, точность расчётов и стабильность",
        "ar": "تعزيز الأمان عبر جميع المنصات: عزل مفاتيح الذكاء الاصطناعي ودقة التحليل والاستقرار",
    ]

    private static let bullets342: [String: [String]] = [
        "zh-Hans": [
            "云端 AI 安全加固：全端切换服务商预设自动清空原 API Key，本机与云端对话历史彻底隔离，补齐 Keychain 原子写入、Android Keystore 加密、Web 会话态存储与桌面端中止取消。",
            "iOS 与 Android 46 项深度修复：严禁手动补记与估算分贝污染榜单及实测声级，修复听力测试失败误判、Health Connect 翻页与步数聚合、耳机路由校验、目录切页闪退与音频线程竞态。",
            "Web / PWA 29 项加固：修复 CSV/TSV 单位与非音频过滤、大包防静默截断、设备/日期筛选与 AI 一致性、榜单退出竞态与日志脱敏、应用锁跨页签联动、非打断 PWA 更新与 Apple Silicon 识别。",
        ],
        "zh-Hant": [
            "雲端 AI 安全加固：全端切換服務商預設自動清空原 API Key，本機與雲端對話歷史徹底隔離，補齊 Keychain 原子寫入與工作階段金鑰保護。",
            "iOS 與 Android 46 項深度修復：排除手動補記與估算分貝對榜單及實測音量的干擾，修正聽力測試、Health Connect 翻頁聚合與音訊執行緒競態。",
            "Web / PWA 29 項加固：修正 CSV/TSV 單位與非音訊過濾、大包超限顯式提示、跨頁籤應用鎖同步、非打斷 PWA 更新與 Apple Silicon 識別。",
        ],
        "en": [
            "Cloud AI & Credential Safety: switching presets clears prior API keys across all platforms, local/cloud chat histories are strictly isolated, and storage uses atomic Keychain / Keystore / sessionStorage.",
            "iOS & Android (46 fixes): excluded manual logs and estimated dB from measured acoustics and leaderboards, fixed hearing-test error handling, Health Connect pagination, headphone-only tracking, and crashes.",
            "Web & PWA (29 fixes): fixed CSV/TSV unit mapping, non-audio filtering, explicit oversized ZIP errors, scoped AI analytics, leaderboard leave races, cross-tab App Lock, safe PWA updates, and Apple Silicon detection.",
        ],
    ]

    private static let title341: [String: String] = [
        "zh-Hans": "iPad 专属桌面与大屏图标适配、海报直分享、Android 稳定性修复与网页精简打磨",
        "zh-Hant": "iPad 專屬桌面與大螢幕圖示適配、海報直分享、Android 穩定性修復與網頁精簡打磨",
        "en": "Dedicated iPad App Icons & Big-Screen UI, Poster Social Sharing, Android Crash Fix & Web Polish",
        "ja": "iPad 専用アイコン＆大画面最適化・ポスター直接共有・Android 起動修正・Web 改善",
        "ko": "iPad 전용 아이콘 및 대화면 최적화, 포스터 직접 공유, Android 크래시 수정 및 웹 개선",
        "fr": "Icônes iPad dédiées, partage social de posters, correctif Android et raffinements Web",
        "de": "Dedizierte iPad-App-Icons, Poster-Direktteilung, Android-Crashfix & Web-Feinschliff",
        "es": "Iconos dedicados para iPad, compartir pósters directo, corrección en Android y mejoras Web",
        "pt-BR": "Ícones dedicados no iPad, compartilhamento direto de pôsteres, correção no Android e polimento Web",
        "ru": "Отдельные иконки для iPad, прямая публикация постеров, исправление Android и улучшения Web",
        "ar": "أيقونات مخصّصة لـ iPad، مشاركة مباشرة للملصقات، إصلاح بدء Android وتحسينات الويب",
    ]

    private static let bullets341: [String: [String]] = [
        "zh-Hans": [
            "为 iPad 新增 133 款独立大屏桌面图标集（SDF 抗锯齿与 CFBundleIcons~ipad 自动分流），并全面优化 iPad 应用内星环、设备卡、设置与目录图标尺寸；修正 iPad 全屏展示并新增 iPod touch (iOS 15+) 专版。",
            "全端支持将聆听海报直接分享至微信、小红书、微博、QQ、抖音、X、Telegram 与 Instagram；修复 Android 主端与 Lite 冷启动闪退。",
            "修复亮色模式 Web 设备目录四角暗角、统一 /downloads 详情展示、引入哈希资产防缓存撕裂并移除纯网页端多余检查更新选项。",
        ],
        "zh-Hant": [
            "為 iPad 新增 133 款獨立大螢幕桌面圖示集並最佳化 App 內各處圖示比例，修正 iPad 全螢幕顯示並新增 iPod touch (iOS 15+) 專版。",
            "全端支援海報直分享至各大社群平台，並修復 Android 主端與 Lite 冷啟動閃退問題。",
            "修復淺色模式 Web 目錄四角暗角、啟用雜湊快取防撕裂並移除純網頁端多餘的檢查更新選項。",
        ],
        "en": [
            "Added 133 standalone SDF-antialiased iPad app icons (CFBundleIcons~ipad split) and scaled in-app icons across iPadOS layouts; fixed full-screen iPad framing and added an iPod touch (iOS 15+) build target.",
            "Enabled direct report poster sharing to WeChat, Xiaohongshu, Weibo, QQ, Douyin, X, Telegram, and Instagram; fixed Android & Lite cold-start crashes.",
            "Fixed clipped corners on light-mode Web catalog cards, unified /downloads detail panels, introduced hashed static assets, and removed browser-irrelevant update check controls.",
        ],
    ]

    private static let title340: [String: String] = [
        "zh-Hans": "多协议云端 AI 对话、24 枚 Watch 质感勋章、32/64 位双架构与自动更新直连下载",
        "zh-Hant": "多協定雲端 AI 對話、24 枚 Watch 質感勳章、32/64 位雙架構與自動更新直連下載",
        "en": "Multi-Protocol Cloud AI, 24 Metallic Badges, 32/64-bit Builds & Direct Update Downloads",
        "ja": "マルチプロトコルクラウド AI・24 種バッジ・32/64bit 対応＆直結アップデート",
        "ko": "멀티 프로토콜 클라우드 AI, 24종 배지, 32/64비트 지원 및 직결 업데이트",
        "fr": "IA cloud multi-protocoles, 24 badges métalliques, 32/64 bits & téléchargement direct",
        "de": "Multi-Protokoll-Cloud-KI, 24 Abzeichen, 32/64-Bit-Builds & Direkt-Updates",
        "es": "IA cloud multiprotocolo, 24 medallas, 32/64 bits y descarga directa de actualizaciones",
        "pt-BR": "IA na nuvem multiprotocolo, 24 medalhas, 32/64 bits e atualizações diretas",
        "ru": "Облачный ИИ, 24 металлические награды, 32/64-бит сборки и прямые обновления",
        "ar": "ذكاء اصطناعي سحابي متعدد البروتوكولات، 24 وسامًا، دعم 32/64 بت وتحديثات مباشرة",
    ]

    private static let bullets340: [String: [String]] = [
        "zh-Hans": [
            "自动更新直连 GitHub 探测安装包下载，不可达自动回退 Release 页；大版本筛选调整为严格按 x.0.0 首位主版本号判定。",
            "Android（C11 JNI 加速 + arm64-v8a / armeabi-v7a / universal APK & AAB）与 Windows（x86_64 & x86 安装/便携版）原生支持 32/64 位；官网上线自动识别平台的 /downloads 下载中心并默认开启冬季特效。",
            "支持自定义多协议云端 AI 与对话式分析、24 枚 Watch 质感全彩勋章、全端液态玻璃通透度调节、积雪贴合修正与 iOS 帧率优化，同步更新 iPhone 并新增 iPad / Apple Watch 实机图。",
        ],
        "zh-Hant": [
            "自動更新支援直連 GitHub 探測下載安裝包，不可達自動退回 Release 頁；大版本篩選調整為嚴格依 x.0.0 主版本號判定。",
            "Android 與 Windows 全面支援 32/64 位雙架構；官網上線自動偵測裝置的 /downloads 下載中心並預設開啟冬季特效。",
            "支援多協定雲端 AI 對話、24 枚 Watch 質感勳章、液態玻璃通透度調整與 iOS 流暢度最佳化。",
        ],
        "en": [
            "Direct GitHub installer downloads for auto-updates with automatic fallback to Releases; changelog major filter now strictly matches x.0.0 versions.",
            "Native 32-bit & 64-bit packages for Android (C11 JNI + arm64-v8a / armeabi-v7a / universal APK & AAB) and Windows (x86_64 & x86), plus an auto-detecting /downloads page and default-on winter effects.",
            "Added multi-protocol cloud AI chat, 24 Apple Watch-style metallic badges, Liquid Glass translucency controls, refined snowcap curvature, smoother iOS rendering, and new iPhone/iPad/Watch captures.",
        ],
    ]

    private static let title330: [String: String] = [
        "zh-Hans": "全仓分门别类重构与规范门禁、全平台隐私声明、概览标签升级与全端原生进化",
        "zh-Hant": "全倉分門別類重構與規範門禁、全平台隱私聲明、概覽分頁升級與全端原生進化",
        "en": "Repo Reorganization & Rule Gates, Cross-Platform Privacy Policy, Overview Tab & Native Polish",
        "ja": "リポジトリ全面整理・全端末プライバシーポリシー・概要タブ刷新＆ネイティブ強化",
        "ko": "저장소 구조 재정비, 전 플랫폼 개인정보 보호정책, 개요 탭 개편 및 네이티브 고도화",
        "fr": "Réorganisation du dépôt, confidentialité multiplateforme, onglet Aperçu & améliorations natives",
        "de": "Repository-Neuordnung, plattformübergreifender Datenschutz, Übersicht-Tab & Native-Feinschliff",
        "es": "Reorganización del repositorio, privacidad multiplataforma, pestaña Resumen y mejoras nativas",
        "pt-BR": "Reorganização do repositório, privacidade multiplataforma, aba Visão geral e melhorias nativas",
        "ru": "Реорганизация репозитория, политика конфиденциальности, вкладка «Обзор» и нативные улучшения",
        "ar": "إعادة تنظيم المستودع، سياسة الخصوصية لكل المنصات، تبويب نظرة عامة وتحسينات أصلية",
    ]

    private static let bullets330: [String: [String]] = [
        "zh-Hans": [
            "全仓目录分门别类整理为 apple / clients / miniapps / server / tools / docs，统一代码格式、命名、LF 换行符与中文模块注释，并落地 AGENTS.md 与自动校验门禁。",
            "全平台接入隐私声明；iOS 首标签页由「今天」升级为「概览」并同步 33 语；补齐应用内检查更新开关与全套 10 大趣味玩法，修复诊断日志卡死与星环粒子动效。",
            "Web 升级 React 19 + Vite 与自定义域名 Pages，Android 全模块纯原生零 WebView 重构，并新增多端小程序、快应用、鸿蒙元服务与异形屏手动安全区适配。",
        ],
        "zh-Hant": [
            "全倉目錄分門別類重構並統一格式化與中文註解，於 AGENTS.md 與 check_repo.py 落地自動規範門禁。",
            "全平台接入隱私聲明；iOS 首分頁升級為「概覽」並同步 33 語；補齊檢查更新與 10 大趣味玩法並修復診斷日誌與星環粒子問題。",
            "Web 升級 React 19 + Vite 與自訂網域 Pages，Android 全面純原生化並擴展多端小程式、快應用與鴻蒙元服務。",
        ],
        "en": [
            "Reorganized the repository into apple / clients / miniapps / server / tools / docs with unified formatting, naming, LF endings, Chinese headers, and automated AGENTS.md + check_repo.py gates.",
            "Added cross-platform Privacy Policy; renamed the first iOS tab to Overview across 33 locales; added in-app update checks and all 10 interactive fun features while fixing diagnostics freeze & particle ring animation.",
            "Upgraded Web to React 19 + Vite with custom-domain Pages, rebuilt Android/Lite/Wear OS with zero WebView, and added mini-programs, Quick App, HarmonyOS Atomic Service & display-cutout inset controls.",
        ],
    ]

    private static let title320: [String: String] = [
        "zh-Hans": "全端本机 AI（含 Windows NPU）、鸿蒙原生端、全厂商健康解析与 10 语全覆盖",
        "zh-Hant": "全端本機 AI（含 Windows NPU）、鴻蒙原生端、全廠商健康解析與 10 語全覆蓋",
        "en": "Cross-Platform Local AI (Windows NPU / WebNN / WebGPU), HarmonyOS NEXT & Full 10-Language Polish",
        "ja": "全端末オンデバイス AI・HarmonyOS NEXT・全メーカー健康データ＆10言語完全対応",
        "ko": "전 플랫폼 온디바이스 AI, HarmonyOS NEXT, 전체 제조사 건강 지원 및 10개 언어 완성",
        "fr": "IA locale multiplateforme, HarmonyOS NEXT, santé multi-fabricants & traductions complètes",
        "de": "Plattformübergreifende lokale KI, HarmonyOS NEXT, Multi-Hersteller-Import & 100 % Lokalisierung",
        "es": "IA local multiplataforma, HarmonyOS NEXT, salud multivendedor y localización completa",
        "pt-BR": "IA local multiplataforma, HarmonyOS NEXT, saúde multi-fabricantes e localização completa",
        "ru": "Локальный ИИ на всех платформах, HarmonyOS NEXT, импорт всех брендов и полная локализация",
        "ar": "الذكاء الاصطناعي المحلي لكل المنصات وHarmonyOS NEXT ودعم جميع الشركات واكتمال الترجمات",
    ]

    private static let bullets320: [String: [String]] = [
        "zh-Hans": [
            "修复 Xcode 26 Debug 编译超时、无钥匙串权限模拟器 AppLock 误锁与深色主题互切背景实时刷新问题。",
            "全量补齐 Apple 端 10 门核心语言（共 867 条词条 100% 覆盖）及 Web 端 11 语漏词。",
            "全端上线 NPU → GPU → CPU 自适应本机 AI 解读（含 Windows NPU / WebNN / WebGPU）、HarmonyOS NEXT 原生工程、全厂商健康数据导出解析及 Android 14+ Health Connect 摘要。",
        ],
        "zh-Hant": [
            "修復 Xcode 26 編譯逾時、模擬器 AppLock 誤鎖與深色主題切換即時重繪問題。",
            "全量補齊 Apple 端 10 門核心語言（867 條詞條 100% 覆蓋）與 Web 端 11 語漏詞。",
            "全端上線 NPU → GPU → CPU 自適應本機 AI 解讀、HarmonyOS NEXT 鴻蒙原生工程與全廠商健康匯入。",
        ],
        "en": [
            "Fixed Xcode 26 Debug type-checking timeout, unsigned-simulator AppLock lockout, and live dark-theme backdrop refresh.",
            "Completed 100% localization coverage across all 10 core Apple languages (867 keys each) and all 11 Web languages.",
            "Shipped cross-platform NPU → GPU → CPU local AI insights (Windows NPU / WebNN / WebGPU), native HarmonyOS NEXT client, multi-vendor health export parsing, and Android 14+ Health Connect support.",
        ],
    ]

    private static let title310: [String: String] = [
        "zh-Hans": "全球 15 大节日自动切换、圣诞树重制与非商用协议升级",
        "zh-Hant": "全球 15 大節日自動切換、聖誕樹重製與非商用協議升級",
        "en": "15 Global Festivals auto-switching, Christmas tree, Non-Commercial License & Accessibility",
        "ja": "世界15大祝日自動切替・クリスマスツリー刷新・非商用ライセンス改定＆A11y強化",
        "ko": "세계 15대 명절 자동 전환, 크리스마스 트리, 비상업 라이선스 개편 및 접근성",
        "fr": "15 fêtes mondiales automatiques, sapin interactif, licence non commerciale & accessibilité",
        "de": "15 Festtage automatisch, interaktiver Weihnachtsbaum, nicht-kommerzielle Lizenz & A11y",
        "es": "15 festivales globales automáticos, árbol interactivo, licencia no comercial y accesibilidad",
        "pt-BR": "15 festivais globais automáticos, árvore interativa, licença não comercial e acessibilidade",
        "ru": "Автосмена 15 праздников, интерактивная ёлка, некоммерческая лицензия и доступность",
        "ar": "تبديل تلقائي لـ15 مناسبة عالمية، شجرة الميلاد، ترخيص غير تجاري وإمكانية الوصول",
    ]

    private static let bullets310: [String: [String]] = [
        "zh-Hans": [
            "全球 15 大特殊节日与按日期自动切换：包含圣诞夜、元旦、冬日星夜、春节、情人/七夕、元宵、圣帕特里克、樱花季、复活节、音乐日、端午、中秋、万圣、感恩与开斋·星月夜；支持二级折叠菜单、公历/农历/伊斯兰历离线识别与非冰雪节日专属动效。",
            "圣诞夜浓厚重制与立体圣诞树：强化松林夜色、绯红（WCAG AA 6.26:1）与香槟金质感，并在今日首页、Mac/Vision、Apple Watch、桌面小组件与海报模板引入可互动亮灯的四层覆雪冷杉圣诞树。",
            "许可修订、榜单自动同步与全端无障碍：项目协议变更为严禁任何形式商用的非商业协议；参与榜单后可单独开关是否每次自动更新榜单；延续外层卡片非重复雪帽、单层底雪及完整 VoiceOver / 键盘 / 高对比无障碍支持。",
        ],
        "zh-Hant": [
            "全球 15 大節日與自動切換：涵蓋聖誕、春節、中秋、櫻花與萬聖等 15 套獨立風格；支援離線歷法自動亮燈、二級摺疊選單與差異化節日粒子。",
            "聖誕夜重製與互動聖誕樹：深化松林暗夜紅金配色，並於首頁、Mac/Vision、Apple Watch、小工具與海報模板實作立體聖誕樹。",
            "協議修訂與無障礙強化：正式改採禁止任何形式商用的非商業使用協議；維持非重複雪帽、單層底雪與 VoiceOver 語意及高對比支援。",
        ],
        "en": [
            "15 Global Festivals & Auto-Calendar Switching: unique palettes, ornaments & particle canvases across 15 cultural holidays with a collapsible picker submenu and offline Gregorian, Chinese Lunar, Islamic Umm al-Qura & Easter detection.",
            "Revamped Christmas Eve & Interactive Tree: deeper pine-night, WCAG AA crimson & champagne gold colors paired with multi-tier snow-covered Christmas trees on Today, Mac/Vision, Apple Watch, Widgets & share posters.",
            "Non-Commercial License & A11y overhaul: updated project license to prohibit commercial use of any kind while keeping distinct outer-card snowcaps, calm ground snow, VoiceOver labels & high-contrast borders.",
        ],
        "ja": [
            "世界15大祝日の自動切替：太陽暦・旧暦・ヒジュラ暦から自動認識し、折り畳みメニューと祝日別の固有演出を搭載。",
            "クリスマス仕様強化＆立体ツリー：松林グリーン×クリムゾン×ゴールドへ刷新し、ホーム・Mac・Watch・ウィジェット・ポスターにクリスマスツリーを実装。",
            "非商用ライセンス改定＆A11y強化：一切の商用利用を禁止するライセンスへ改定し、非反復積雪と VoiceOver / 高コントラスト最適化を収録。",
        ],
        "ko": [
            "세계 15대 명절 자동 전환: 음력·이슬람력까지 오프라인 인식하며 접이식 메뉴와 명절별 고유 그래픽을 제공합니다.",
            "크리스마스 이브 개편 & 트리: 짙은 소나무·크림슨·골드 팔레트와 인터랙티브 크리스마스 트리를 iOS·Mac·워치·위젯·포스터에 적용했습니다.",
            "비상업 라이선스 전환 및 접근성 완비: 모든 상업적 이용을 금지하고 비반복 적설과 VoiceOver·고대비 지원을 한층 강화했습니다.",
        ],
    ]

    private static let title300: [String: String] = [
        "zh-Hans": "Apple 液态玻璃全端进化、性能温控、趣味报告与设备图库升级",
        "zh-Hant": "Apple 液態玻璃全端進化、效能溫控、趣味報告與裝置圖庫升級",
        "en": "Liquid Glass evolution, thermal throttling, Insights & device catalog overhaul",
        "ja": "Liquid Glass 全端末刷新、省電力・発熱制御、インサイトと図鑑強化",
        "ko": "Liquid Glass 전 플랫폼 개편, 발열 최적화, 인사이트 및 도감 강화",
        "fr": "Évolution Liquid Glass, contrôle thermique, rapports ludiques et catalogue enrichi",
        "de": "Liquid Glass Redesign, Thermik-Drosselung, Insights & Gerätekatalog",
        "es": "Evolución Liquid Glass, control térmico, informes interactivos y catálogo",
        "pt-BR": "Evolução Liquid Glass, controle térmico, insights e catálogo renovado",
        "ru": "Обновление Liquid Glass, термоконтроль, «Инсайты» и расширенный каталог",
        "ar": "ترقية Liquid Glass الشاملة، والتحكم الحراري، والإحصاءات ودليل الأجهزة",
    ]

    private static let bullets300: [String: [String]] = [
        "zh-Hans": [
            "性能与发热重构：统一共享渲染层，冬季飘雪与倾斜监测自动降频；新增「极简省电模式」一键关停动效与高斯模糊，前台切回 HealthKit 增加 180 秒冷却防抖，同步修复跨天日界与 BLE 蓝牙电量路由错读。",
            "全新视觉与分享海报：上线 LED 点阵数字时钟、音频频谱律动条、外发光趋势曲波、24 小时点阵雷达及四套小组件视觉风格；海报重构为点阵霓虹、冬日霜雪、液态玻璃与黑胶唱片机模板。",
            "智能抠图与真机参数库：支持 iOS 17+ 本机 Vision 前景主体抠图及浅/深色背景预览；覆盖 1,777 款设备与 53 张透明参考图，device-specs.json 扩展至 110 款详尽规格。",
            "全端诊断、意见反馈与更新日志：内置全端离线可读的多语言版本历史、GitHub Issue 一键带环境模板反馈，以及实时追踪热控状态与耗时的诊断中心。",
            "合规与安全清单：新增 PrivacyInfo.xcprivacy 隐私清单与全端开源许可声明页面，清零依赖安全告警。",
        ],
        "zh-Hant": [
            "效能與發熱重構：統一共用算繪底層，冬季降雪與傾斜偵測自動降頻；新增「極簡省電模式」並加上 180 秒防抖，同時修正跨天重整與藍牙電量錯讀。",
            "全新視覺與分享海報：上線 LED 點陣時鐘、音訊頻譜律動條、24 小時雷達與四套桌面小工具風格；重構點陣霓虹、霜雪、液態玻璃與黑膠海報模板。",
            "本機智慧去背與規格庫：支援 iOS 17+ Vision 前景去背與雙色背景預覽；擴充至 1,777 款音訊裝置與 53 張透明實拍參考圖。",
            "全端診斷、意見回饋與更新日誌：內建支援離線瀏覽的版本歷史、GitHub Issue 範本回報與運行診斷中心。",
            "合規與安全清單：加入 PrivacyInfo.xcprivacy 隱私權清單與全端開源授權聲明頁，清零依賴套件安全警報。",
        ],
        "en": [
            "Power & thermal overhaul: unified shared backdrop layer, automatic thermal throttling, Minimal Power-Saving toggle, 180s foreground HealthKit debounce, day-boundary refresh, and accurate BLE per-route battery matching.",
            "Visual stage & posters: added LED dot-matrix clock, audio spectrum bars, 24h polar radar, 4 home-screen widget styles, and redesigned share posters (Neon Dot, Winter Frost, Liquid Glass, Vinyl Deck).",
            "On-device cutout & catalog expansion: iOS 17+ Vision foreground subject cutout with light/dark preview across 1,777 listed devices, 53 transparent cutouts, and 110 detailed spec profiles.",
            "Cross-platform Changelog, Feedback & Diagnostics: offline-ready localized release history, one-tap GitHub Issue prefill templates, and runtime thermal/memory diagnostic logs.",
            "Compliance & security: added Apple PrivacyInfo.xcprivacy manifests, Third-Party Licenses view, and resolved dependency security alerts.",
        ],
        "ja": [
            "発熱・省電力の抜本改善：共有背景レイヤー統一、サーマル制御、シンプル省電力モード、180秒デバウンス、日付変更時更新、BLE経路別バッテリー精度向上。",
            "新ビジュアル＆シェアポスター：LEDドット時計、スペクトラムバー、24時間レーダー、4種のウィジェットスタイルと4種の新ポスターテーマを搭載。",
            "オンデバイス切り抜きと機種図鑑強化：iOS 17+ Vision 切り抜きに対応し、1,777機種・53枚の透過画像と110機種の詳細スペックを収録。",
            "全端末向け更新履歴・フィードバック・診断ログ：オフライン閲覧可能なバージョン履歴と GitHub Issue 連携を実装。",
            "プライバシーとセキュリティ：Apple PrivacyInfo.xcprivacy とライセンス画面を追加し、依存関係の脆弱性を解消。",
        ],
        "ko": [
            "발열·전력 구조 개선: 공유 배경 레이어 통합, 발열 자동 감속, 절전 미니멀 모드, 180초 쿨다운, 자정 날짜 전환 갱신 및 정확한 BLE 배터리 매칭 적용.",
            "비주얼 및 공유 포스터: LED 도트 시계, 스펙트럼 바, 24시간 레이더, 위젯 4종 스타일 및 신규 포스터 테마 4종 추가.",
            "기기 내 누끼 및 도감 확장: iOS 17+ Vision 배경 제거 지원, 1,777개 오디오 기기·53개 투명 이미지 및 110종 상세 사양 반영.",
            "전 플랫폼 업데이트 로그·피드백·진단 센터: 오프라인 버전 기록, GitHub Issue 원클릭 연동 및 런타임 진단 로그 지원.",
            "규정 준수 및 보안: Apple PrivacyInfo.xcprivacy, 오픈소스 라이선스 뷰 추가 및 보안 경고 해소.",
        ],
    ]

    private static let title2120: [String: String] = [
        "zh-Hans": "全端信息架构重构、按需榜单请求与后台异步统计",
        "zh-Hant": "全端資訊架構重構、按需榜單請求與背景非同步統計",
        "en": "Cross-platform IA overhaul, on-demand rankings & background workers",
    ]

    private static let bullets2120: [String: [String]] = [
        "zh-Hans": [
            "iPhone 和 iPad 将「今天 / 统计 / 设备 / 个人」重构为清晰一致的四栏导航，Mac、Vision Pro 与 Apple Watch 各自适配专属布局。",
            "Web、桌面客户端与 Android 导入健康档案后自动切入报告页，并将聆听趋势、日历与近期记录前置。",
            "历史日期、设备分组与年度报告全面移至后台线程计算；静态资源支持条件缓存，日历仅计算所选日期会话。",
        ],
        "zh-Hant": [
            "iPhone 與 iPad 重構「今天 / 統計 / 裝置 / 個人」四欄導覽，Mac、Vision Pro 與手錶各自最佳化版面。",
            "網頁與桌面/Android 匯入後自動切至報告頁，趨勢、日曆與近期紀錄優先呈現。",
            "歷史日期與年度報告移入背景執行緒，靜態資源支援條件快取請求。",
        ],
        "en": [
            "Reorganized iOS/iPadOS around Today, Stats, Devices & Profile, with tailored macOS, visionOS & watchOS workspaces.",
            "Web, Desktop & Android automatically navigate to the report upon import with trends, calendar & recent sessions upfront.",
            "Offloaded historical summaries, device groups & yearly reports to background tasks and added conditional asset caching.",
        ],
    ]

    private static let title2111: [String: String] = [
        "zh-Hans": "冬日积雪冰裂纹衔接优化与三栏液态玻璃页脚",
        "zh-Hant": "冬日積雪冰裂紋銜接最佳化與三欄液態玻璃頁尾",
        "en": "Refined winter frost joints, shaped snowcaps & glass footer",
    ]

    private static let bullets2111: [String: [String]] = [
        "zh-Hans": [
            "修正卡片边角与 Hero 的冰裂纹断层，加密 Apple 全端与网页飘落雪花。",
            "顶部圆角控件、徽标与每页首张卡片配备贴合轮廓的积雪装饰，网页底栏升级三栏液态玻璃页脚。",
        ],
        "zh-Hant": [
            "修正邊角冰裂紋斷層並同步加密飄落雪花。",
            "頂欄按鈕與每頁首張卡片配置貼合圓角的積雪裝飾，網頁頁尾升級為三欄液態玻璃排版。",
        ],
        "en": [
            "Smoothed corner ice-crack seams and enriched falling snowflakes across Web and Apple apps.",
            "Matched shaped snowcaps to top controls, logo & lead cards alongside a new 3-column Liquid Glass footer.",
        ],
    ]

    private static let title2110: [String: String] = [
        "zh-Hans": "Apple Liquid Glass 全面换装、14 套配色与全站搜索下拉框",
        "zh-Hant": "Apple Liquid Glass 全面換裝、14 套配色與全站搜尋下拉選單",
        "en": "Full Apple Liquid Glass redesign, 14 themes & searchable dropdowns",
    ]

    private static let bullets2110: [String: [String]] = [
        "zh-Hans": [
            "全端采用 Apple Liquid Glass 质感，提供 14 套带搜索的配色方案与紧凑地球图标多语言开关。",
            "设备目录扩充至 1,776 款产品；上线统一下拉搜索，新增基于 Tag 的自动发版与定时清理工作流。",
        ],
        "zh-Hant": [
            "全端換裝液態玻璃風格，提供 14 套可搜尋配色與地球圖示多語切換。",
            "擴充設備目錄並統一全站可搜尋下拉選單樣式，優化 CI 自動發版流程。",
        ],
        "en": [
            "Adopted Apple Liquid Glass visuals, 14 searchable themes & globe-icon language selector.",
            "Unified searchable dropdowns across Web UI and introduced tag-triggered release & artifact cleanup workflows.",
        ],
    ]

    private static let title2100: [String: String] = [
        "zh-Hans": "全端可选应用锁（生物识别 + 4 位独立 PIN 码）",
        "zh-Hant": "全端可選應用程式鎖（生物辨識 + 4 位獨立 PIN 碼）",
        "en": "Optional App Lock with system biometrics & 4-digit PIN across clients",
    ]

    private static let bullets2100: [String: [String]] = [
        "zh-Hans": [
            "支持 iPhone、iPad、Mac、Vision Pro、Android、Wear OS 及兼容 HTTPS 浏览器开启系统生物认证或 4 位 PIN 锁。",
            "可选锁定整应用或仅锁聆听工作台，可设单次宽限期、后台自动重锁与立即锁定。",
        ],
        "zh-Hant": [
            "於 Apple 全端、Android、Wear OS 與瀏覽器加入系統驗證或 4 位 PIN 鎖。",
            "支援鎖定整應用或僅保護工作台，並可自訂重鎖逾時時間。",
        ],
        "en": [
            "Added system biometric lock and 4-digit PIN across Apple platforms, Android, Wear OS, Desktop & HTTPS Web.",
            "Protect either the full app or listening workspace with configurable re-lock timers.",
        ],
    ]

    private static let title290: [String: String] = [
        "zh-Hans": "逐日聆听日历、全端耳机工具箱与权限管理中心",
        "zh-Hant": "逐日聆聽日曆、全端耳機工具箱與權限管理中心",
        "en": "Daily calendar breakdown, Headphone Tools & permission center",
    ]

    private static let bullets290: [String: [String]] = [
        "zh-Hans": [
            "全端上线降噪对比打分、左右耳塞贴合检测、除尘护理记录及双声道扫频。",
            "「今天」支持逐日日历钻取，提供 Apple Silicon / Intel macOS 双架构安装包与 Windows x64 安装包。",
        ],
        "zh-Hant": [
            "全端新增降噪比較、耳塞密合測試與除塵保養工具。",
            "支援日曆逐日瀏覽與雙架構 macOS / Windows 安裝包分發。",
        ],
        "en": [
            "Launched ANC comparison, ear tip seal check, care logs & sweep check on every client.",
            "Added interactive daily calendar drill-down plus dedicated Apple Silicon/Intel DMGs and Windows installers.",
        ],
    ]

    private static let title280: [String: String] = [
        "zh-Hans": "健康指标关联分析、公开排行榜与 Siri 快捷指令",
        "zh-Hant": "健康指標關聯分析、公開排行榜與 Siri 捷徑",
        "en": "Health correlations, public leaderboards & Siri Shortcuts",
    ]

    private static let bullets280: [String: [String]] = [
        "zh-Hans": [
            "支持近 7/30/90 天对比聆听时长与步数、运动、睡眠、静息心率及心率变异性。",
            "上线周/月/年公开匿名榜单并扩展 Siri 与快捷指令自动化。",
        ],
        "zh-Hant": [
            "支援近 7/30/90 天聆聽與步數、睡眠及心率關聯分析。",
            "上線週／月／年匿名排行榜並擴充 Siri 捷徑指令。",
        ],
        "en": [
            "Correlate listening durations with steps, exercise, sleep, resting heart rate & HRV over 7/30/90 days.",
            "Added weekly/monthly/yearly public leaderboards and expanded Siri Shortcuts.",
        ],
    ]

    private static let title270: [String: String] = [
        "zh-Hans": "灵动岛实时活动、Wear OS 手表伴侣与双屏适配",
        "zh-Hant": "動態島即時動態、Wear OS 手錶伴侶與雙螢幕適配",
        "en": "Live Activities, Wear OS companion & dual-screen support",
    ]

    private static let bullets270: [String: [String]] = [
        "zh-Hans": [
            "上线 Apple Watch 与 Wear OS 手表同步、133 款可替换桌面图标与 iCloud 自动备份。",
            "支持 iOS 锁屏实时活动与灵动岛显示，适配 Android 折叠双屏。",
        ],
        "zh-Hant": [
            "上線 Apple Watch 與 Wear OS 手錶同步、133 款可切換圖示與設定自動備份。",
            "新增 iOS 靈動島即時動態並最佳化雙螢幕排版。",
        ],
        "en": [
            "Introduced Apple Watch & Wear OS companion sync, 133 selectable app icons & automatic iCloud settings backup.",
            "Added Dynamic Island / Lock Screen Live Activities and dual-screen foldable layouts.",
        ],
    ]
}
