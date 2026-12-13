import { element, find } from './elements.js';
import { inAndroidApp } from './audio-devices.js';
import { locale, localeEvent, t } from './locale.js';

const repoBase = 'https://github.com/Matrtex/PodHours';

// 内置全版本变更数据（支持离线与 CSP 严格环境秒开，无需外部请求）
const changelogData = [
  {
    version: '3.2.0',
    major: true,
    stage: '2026-12',
    titles: {
      'zh-CN': '全端本机 AI（含 Windows NPU / WebNN / WebGPU）、鸿蒙原生端与全厂商健康导入',
      'zh-TW': '全端本機 AI（含 Windows NPU / WebNN / WebGPU）、鴻蒙原生端與全廠商健康匯入',
      en: 'Cross-Platform On-Device AI (Windows NPU / WebNN / WebGPU), HarmonyOS NEXT & Multi-Vendor Health',
      ja: '全端末オンデバイス AI（Windows NPU / WebNN / WebGPU）・HarmonyOS NEXT・全メーカー健康データ対応',
      ko: '전 플랫폼 온디바이스 AI(Windows NPU / WebNN / WebGPU), HarmonyOS NEXT 및 전체 제조사 건강 지원',
      fr: 'IA locale multiplateforme (Windows NPU / WebNN / WebGPU), HarmonyOS NEXT & santé multi-fabricants',
      de: 'Plattformübergreifende lokale KI (Windows NPU / WebNN / WebGPU), HarmonyOS NEXT & Multi-Hersteller-Import',
      es: 'IA local multiplataforma (Windows NPU / WebNN / WebGPU), HarmonyOS NEXT e importación multivendedor',
      'pt-BR': 'IA local multiplataforma (Windows NPU / WebNN / WebGPU), HarmonyOS NEXT e saúde multi-fabricantes',
      ru: 'Локальный ИИ на всех платформах (Windows NPU / WebNN / WebGPU), HarmonyOS NEXT и импорт всех брендов',
      ar: 'ذكاء اصطناعي محلي لكل المنصات (Windows NPU / WebNN / WebGPU)، ودعم HarmonyOS NEXT وجميع الشركات',
    },
    items: {
      'zh-CN': [
        '全端本机 AI 聆听解读：按 NPU → GPU → CPU 自动择优，网页端原生调用 WebNN / WebGPU Compute Shader / Built-in AI 与 CPU 兜底；桌面端支持 Windows NPU（Intel AI Boost / Ryzen AI / Hexagon）、Foundry Local、Ollama 与 GGUF 模型导入。',
        'HarmonyOS NEXT 鸿蒙原生端与全厂商健康解析：新增标准鸿蒙 Stage 模型 ArkTS 工程（AudioKit + HealthServiceKit）；工作台统一支持华为、三星、小米、OPPO、vivo、荣耀、Google 与 Apple 导出包，Android 14+ 原生接入 Health Connect 与本机耳机持久化记录。',
        '全语种补齐与双模展示升级：补满 Apple 10 门核心语言及 Web 11 语全部漏词，修复 Xcode 26 编译与主题重绘问题，11 语 README 接入随 GitHub 深浅色自动切换的 2026 OLED MacBook Pro 与 iPhone 18 Pro Max 真机图。',
      ],
      'zh-TW': [
        '全端本機 AI 聆聽解讀：依 NPU → GPU → CPU 自動擇優，網頁支援 WebNN / WebGPU / Built-in AI；桌面端新增 Windows NPU 偵測、Foundry Local、Ollama 與本地 GGUF 模型。',
        'HarmonyOS NEXT 鴻蒙原生端與全廠商健康解析：新增鴻蒙原生工程，工作台統一支援華為、三星、小米、OPPO、vivo、榮耀與 Google 匯出包，Android 14+ 接入 Health Connect 與本機耳機記錄。',
        '全語種補齊與雙模展示升級：補齊 Apple 10 語及 Web 11 語全部漏詞，README 支援依 GitHub 深淺模式自動切換白／灰 Mac 與藍／灰 iPhone 實機圖。',
      ],
      en: [
        'Cross-Platform On-Device AI: automatic NPU → GPU → CPU inference using WebNN, WebGPU WGSL Compute Shaders, Chrome/Edge Built-in AI, and CPU fallback on Web; Windows NPU detection (Intel AI Boost / Ryzen AI / Hexagon), Microsoft Foundry Local, Ollama, and local GGUF/ONNX models on Desktop.',
        'HarmonyOS NEXT & Multi-Vendor Health: added native Stage-model ArkTS HarmonyOS client (AudioKit + HealthServiceKit); unified local parser for Apple, Huawei, Samsung, Xiaomi, OPPO, vivo, Honor & Google exports plus Android 14+ Health Connect & persisted local headphone tracking.',
        '100% Core Localization & Adaptive READMEs: closed every missing key across 10 Apple languages and 11 Web languages, fixed Xcode 26 / AppLock / dark-theme bugs, and upgraded READMEs with GitHub light/dark adaptive 2026 OLED MacBook Pro & iPhone 18 Pro Max renders.',
      ],
    },
  },
  {
    version: '3.1.0',
    major: true,
    stage: '2026-12',
    titles: {
      'zh-CN': '全球 15 大节日自动切换、圣诞树重制与非商用协议升级',
      'zh-TW': '全球 15 大節日自動切換、聖誕樹重製與非商用協議升級',
      en: '15 Global Festivals auto-switching, interactive Christmas tree, Non-Commercial License & A11y',
      ja: '世界15大祝日の自動切替・クリスマスツリー刷新・非商用ライセンス改定＆アクセシビリティ',
      ko: '세계 15대 명절 자동 전환, 인터랙티브 크리스마스 트리, 비상업 라이선스 개편 및 접근성',
      fr: '15 fêtes mondiales automatiques, sapin de Noël interactif, licence non commerciale & accessibilité',
      de: '15 weltweite Festtage automatisch, interaktiver Weihnachtsbaum, nicht-kommerzielle Lizenz & A11y',
      es: '15 festivales globales automáticos, árbol de Navidad interactivo, licencia no comercial y accesibilidad',
      'pt-BR': '15 festivais globais automáticos, árvore de Natal interativa, licença não comercial e acessibilidade',
      ru: 'Автосмена 15 мировых праздников, интерактивная ёлка, некоммерческая лицензия и доступность',
      ar: 'تبديل تلقائي لـ15 مناسبة عالمية، شجرة الميلاد التفاعلية، ترخيص غير تجاري وإمكانية الوصول',
    },
    items: {
      'zh-CN': [
        '全球 15 大特殊节日与自动切换：覆盖圣诞、元旦、冬日星夜、农历春节、情人/七夕、元宵、圣帕特里克、樱花季、复活节、国际音乐日、端午、中秋、万圣夜、感恩节与开斋·星月夜；支持公历/农历/伊斯兰历/复活节自动亮灯与二级折叠菜单，非冰雪节日自动切换各自动态颗粒场景。',
        '圣诞夜重制与互动圣诞树：深化松林暗夜、绯红（WCAG AA 6.26:1）与香槟金配色，全端新增四层覆雪冷杉立体圣诞树、彩灯串、小红帽及点击切灯水晶球角标，海报与手表小组件同步实装。',
        '协议修订与全面收口：本体代码变更为 Non-Commercial License（严禁任何形式的商用）；参与公开榜单后可独立切换「每次自动更新榜单」；保留差异化非重复顶沿雪帽、单层底雪渐隐、全端无障碍键盘/读屏支持、Clean URL 路由与静态内容哈希。',
      ],
      'zh-TW': [
        '全球 15 大特殊節日與自動切換：支援聖誕、春節、中秋、櫻花、萬聖夜與開齋夜等 15 套獨立風格；內建公曆/農曆/伊斯蘭曆自動亮燈與二級摺疊選單，非冰雪節日自動卸雪並搭配專屬動態效果。',
        '聖誕夜重製與互動聖誕樹：強化松林暗夜與紅金節慶配色，全端加入立體聖誕樹、彩燈與互動角標，同步至桌機、Apple 全端、小工具及海報模板。',
        '協議修訂與無障礙完善：本體授權更新為禁止任何形式商用的非商業協議；整合非重複雪帽、單層底雪、ARIA 鍵盤導覽及 Clean URL 規範路徑。',
      ],
      en: [
        '15 Global Festivals & Auto-Calendar Switching: distinct themes, animations & ornaments for Christmas Eve, Lunar New Year, Mid-Autumn, Sakura Hanami, Halloween, Eid, World Music Day, Valentine & more — organized in a collapsible submenu with offline Gregorian, Chinese Lunar, Islamic Umm al-Qura & Easter detection.',
        'Revamped Christmas Eve & Interactive Tree: deeper pine-night, crimson (WCAG AA 6.26:1) & gold palette paired with multi-tier snow-covered vector Christmas trees, garland lights, posters, Widgets & Watch ornaments across every platform.',
        'Non-Commercial License & Refinements: updated project license to strictly prohibit commercial use of any kind while keeping distinct outer snowcaps, calm ground snow, full keyboard/VoiceOver/TalkBack accessibility & Clean URLs.',
      ],
      ja: [
        '世界の15大祝日自動切替：クリスマス・旧正月・中秋の名月・夜桜・ハロウィン・イードなど15種を折り畳みメニューに統合し、太陽暦・旧暦・ヒジュラ暦から自動適用。',
        'クリスマス仕様強化＆インタラクティブツリー：深みのある松林グリーン×クリムゾン×ゴールドへ刷新し、全端末・ウィジェット・ポスターに立体クリスマスツリーを実装。',
        '非商用ライセンス改定＆UX洗練：いかなる商用利用も禁止するライセンスへ改定し、非反復積雪・A11yキーボード/VoiceOver対応・Clean URLを収録。',
      ],
      ko: [
        '세계 15대 명절·기념일 자동 전환: 크리스마스·설날·추석·벚꽃·할로윈·이드 등 15가지 고유 테마를 2단 접이식 메뉴에 담아 음력·이슬람력까지 자동 계산해 적용합니다.',
        '크리스마스 이브 개편 & 트리: 짙은 소나무·크림슨(WCAG AA)·골드 팔레트와 입체 크리스마스 트리·전구 장식을 웹·Apple·Android·워치 전 플랫폼에 반영했습니다.',
        '비상업 라이선스 전환 및 접근성 완비: 모든 상업적 이용을 금지하는 라이선스로 개정하고, 비반복 적설과 전 플랫폼 VoiceOver/TalkBack 및 키보드 탐색을 완비했습니다.',
      ],
      fr: [
        '15 fêtes mondiales automatiques : thèmes et animations propres (Noël, Nouvel An lunaire, Hanami, Mi-Automne, Halloween, Aïd…) regroupés dans un sous-menu avec détection calendrier multi-calendriers.',
        'Réveillon de Noël & sapin interactif : palette sapin-nuit et carmin WCAG AA avec sapin vectoriel illuminé sur Web, Apple, Android, widgets et posters.',
        'Licence non commerciale & accessibilité : interdiction stricte de tout usage commercial, calottes de neige non répétitives, navigation ARIA et Clean URL.',
      ],
      de: [
        '15 weltweite Festtage automatisch: eigene Farb- und Partikelwelten (Weihnachten, Mond-Neujahr, Kirschblüte, Halloween, Eid…) im ausklappbaren Untermenü mit Kalender-Automatik.',
        'Überarbeitetes Weihnachtsnacht-Design: tiefes Tannengrün, WCAG-AA-Karmesin und interaktive Vektor-Weihnachtsbäume auf allen Plattformen & Postern.',
        'Nicht-kommerzielle Lizenz & Barrierefreiheit: striktes Verbot jeglicher gewerblicher Nutzung sowie abwechslungsreiche Schneehauben, ARIA-Tastaturnavigation und Clean URLs.',
      ],
      es: [
        '15 festivales globales con cambio automático: paletas y partículas únicas (Navidad, Año Nuevo Lunar, Sakura, Halloween, Eid…) en submenú plegable con detección automática de calendarios.',
        'Nochebuena renovada y árbol interactivo: tonos pino oscuro y carmesí WCAG AA con árbol navideño vectorial en Web, Apple, Android, widgets y pósters.',
        'Licencia no comercial y accesibilidad: prohíbe todo uso comercial; mantiene nieve variada, navegación ARIA y Clean URLs.',
      ],
      'pt-BR': [
        '15 festivais globais automáticos: temas e animações distintas (Natal, Ano-Novo Lunar, Sakura, Halloween, Eid…) em submenu retrátil com detecção automática de calendários.',
        'Natal renovado com árvore interativa: paleta verde-pinho, carmesim WCAG AA e ouro com árvore vetorial em todas as plataformas.',
        'Licença não comercial e acessibilidade: proíbe qualquer uso comercial; inclui neve variada em cartões externos, navegação ARIA e Clean URLs.',
      ],
      ru: [
        '15 мировых праздников и автосмена: уникальные палитры и анимации (Новый год, Лунный НГ, Сакура, Хэллоуин, Ид и др.) в подменю с офлайн-расчётом календарей.',
        'Обновлённый Сочельник и ёлка: насыщенная хвойно-малиновая палитра (WCAG AA), интерактивная ёлка и праздничные виджеты на всех устройствах.',
        'Некоммерческая лицензия и доступность: строгий запрет любого коммерческого использования, уникальные сугробы, полная клавиатурная и скринридер-поддержка.',
      ],
      ar: [
        'تبديل تلقائي لـ15 مناسبة عالمية: تصاميم وتأثيرات مستقلة (عيد الميلاد، السنة القمرية، أزهار الكرز، هالوين، عيد الفطر والأضحى…) مع تقويم ذكي دون اتصال.',
        'تحديث ليلة الميلاد وشجرة تفاعلية: ألوان غنية وتباين WCAG AA مع شجرة ميلاد متجهة وزينة عبر كل المنصات والودجات.',
        'رخصة غير تجارية وإمكانية الوصول: حظر تام لأي استخدام تجاري مع تيجان ثلجية متنوعة وتنقل كامل بلوحة المفاتيح وقارئات الشاشة.',
      ],
    },
  },
  {
    version: '3.0.0',
    major: true,
    stage: '2026-12',
    titles: {
      'zh-CN': 'Apple 液态玻璃全端进化、性能温控、趣味报告与设备图库升级',
      'zh-TW': 'Apple 液態玻璃全端進化、效能溫控、趣味報告與裝置圖庫升級',
      en: 'Liquid Glass evolution, thermal throttling, Insights & device catalog overhaul',
      ja: 'Liquid Glass 全端末刷新、省電力・発熱制御、インサイト機能と機種図鑑強化',
      ko: 'Liquid Glass 전 플랫폼 개편, 발열·성능 최적화, 인사이트 및 기기 도감 업그레이드',
      fr: 'Évolution Liquid Glass, contrôle thermique, rapports ludiques et catalogue enrichi',
      de: 'Liquid Glass für alle Plattformen, Thermik-Drosselung, Insights & Gerätekatalog',
      es: 'Evolución Liquid Glass, control térmico, informes interactivos y catálogo renovado',
      'pt-BR': 'Evolução Liquid Glass, controle térmico, insights interativos e catálogo renovado',
      ru: 'Обновление Liquid Glass, термоконтроль, отчёты «Инсайты» и расширенный каталог',
      ar: 'ترقية Liquid Glass الشاملة، والتحكم الحراري، والإحصاءات التفاعلية، ودليل الأجهزة',
    },
    items: {
      'zh-CN': [
        '性能与发热重构：iOS 统一共享渲染底层，冬季降雪与倾斜检测自动降频，新增「极简省电模式」一键停用背景动效与高斯模糊，切回前台 180 秒防抖。',
        '网页趣味报告与听音实验室：上线「示例报告」、聆听时光机、12 枚成就勋章、双耳机 PK（按需惰性计算）、360° 空间声场盲测、高频扫频与冬日音景混音台。',
        '真机图库与官方参数：扩充至 1,777 款音频设备与 53 张高清透明图，device-specs.json 涵盖 110 款详情规格与 39 组前缀匹配规则，示例报告换上 AirPods Pro 3 与 Sony WH-1000XM6 等新旗舰。',
        '全端反馈、更新日志与诊断中心：新增应用内版本历史、GitHub Issue 一键反馈与匿名诊断日志导出；BLE 蓝牙读取改用精准路由匹配并在切换时清空旧电量。',
        '合规与安全升级：新增 Apple PrivacyInfo.xcprivacy 隐私清单与全端开源许可声明，清零 Dependabot 依赖漏洞。',
      ],
      'zh-TW': [
        '效能與發熱重構：iOS 統一共享渲染底層，冬季降雪與傾斜監測自動降頻，新增「極簡省電模式」一鍵停用動效與高斯模糊，切回前景 180 秒防抖。',
        '網頁趣味報告與聽音實驗室：上線「範例報告」、聆聽時光機、12 枚成就勳章、雙耳機 PK（按需計算）、360° 空間聲場盲測與冬日音景混音台。',
        '實機圖庫與官方規格：擴充至 1,777 款裝置與 53 張透明去背圖，範例報告換上 AirPods Pro 3、Sony WH-1000XM6、AirPods Max (USB-C) 等旗艦機型。',
        '全端回饋、更新日誌與診斷中心：新增應用程式內版本歷史、GitHub Issue 回報與匿名診斷匯出；精準匹配藍牙路由電量並修正跨天與清除語系殘留。',
        '合規與安全升級：加入 Apple PrivacyInfo.xcprivacy 與全端開源授權聲明，清零依賴套件安全警示。',
      ],
      en: [
        'Thermal & power architecture: unified iOS shared backdrop layer, automatic thermal throttling, Low-Power / Minimal Effects toggle, and 180s foreground HealthKit cooldown.',
        'Web Insights & Listening Lab: sample report, Listening Time Machine, 12 badges, lazy headphone comparison, 360° spatial blind radar, sweep check, and winter soundscape mixer.',
        'Product visuals & specs: expanded to 1,777 audio models with 53 transparent cutouts, 110 detailed spec profiles, and latest sample rigs (AirPods Pro 3, WH-1000XM6, AirPods Max USB-C).',
        'Cross-platform Changelog, Feedback & Diagnostics: offline-first version history, one-click GitHub Issue templates, anonymized runtime logs, and accurate per-route BLE battery matching.',
        'Privacy & dependency hardening: added Apple PrivacyInfo.xcprivacy manifests, Third-Party Licenses dialog, and resolved all Dependabot dependency alerts.',
      ],
      ja: [
        '発熱・消費電力の抜本最適化：iOS の共有背景レイヤーを統一し、発熱状態に応じた降雪モーション制御と省電力「シンプルモード」を追加。',
        '趣味レポートとリスニング実験室：サンプルレポート、リスニングタイムマシン、12種のバッジ、オンデマンド機種比較、360°立体音響レーダーを搭載。',
        '製品図鑑と最新フラッグシップ対応：1,777機種・53枚の透過画像へ拡充し、サンプルに AirPods Pro 3 や Sony WH-1000XM6 を採用。',
        '全端末向け更新履歴・フィードバック・診断ログ：オフライン対応の更新履歴と GitHub Issue 連携を追加し、BLEバッテリー誤表示を修正。',
        'プライバシー準拠と依存関係更新：Apple PrivacyInfo.xcprivacy とライセンス画面を追加し、既知の脆弱性を解消。',
      ],
      ko: [
        '발열 및 전력 구조 개선: iOS 공용 배경 레이어 통합, 발열 상태별 모션 자동 감속 및 초절전 미니멀 모드 추가.',
        '웹 인사이트 & 청취 연구실: 샘플 보고서, 타임머신, 업적 배지 12종, 지연 계산 기기 비교, 360° 공간 음향 레이더 및 사운드스케이프 믹서.',
        '제품 이미지 & 사양 확장: 1,777종 오디오 기기·53종 투명 컷아웃 수록 및 AirPods Pro 3, Sony WH-1000XM6 등 최신 샘플 반영.',
        '전 플랫폼 업데이트 로그·피드백·진단 센터: 오프라인 버전 기록, GitHub Issue 양식 연동 및 경로별 정확한 BLE 배터리 표시.',
        '개인정보 및 보안 강화: Apple PrivacyInfo.xcprivacy, 오픈소스 라이선스 모달 추가 및 보안 경고 전면 해결.',
      ],
      fr: [
        'Performances & thermique : calque de fond unifié sur iOS, limitation thermique automatique et mode minimal basse consommation.',
        'Rapports Insights & labo audio : rapport d’exemple, machine à remonter le temps, 12 badges, comparateur paresseux et radar spatial 360°.',
        'Catalogue & visuels : 1 777 appareils, 53 visuels détourés et exemples actualisés (AirPods Pro 3, Sony WH-1000XM6).',
        'Journal des mises à jour, retours & diagnostics : historique hors ligne sur toutes les plateformes, modèles GitHub Issue et lecture BLE par sortie exacte.',
        'Confidentialité & sécurité : ajout de PrivacyInfo.xcprivacy, boîte des licences tierces et correctifs de dépendances.',
      ],
      de: [
        'Leistung & Thermik: vereinheitlichte iOS-Hintergrundebene, automatische Thermal-Drosselung und Energiesparmodus ohne schwere Effekte.',
        'Insights & Hör-Labor: Beispielbericht, Zeitmaschine, 12 Abzeichen, Lazy-Vergleich, 360°-Raumklangradar und Winter-Soundmixer.',
        'Katalog & Produktbilder: 1.777 Audiogeräte, 53 freigestellte Bilder sowie aktuelle Beispielmodelle (AirPods Pro 3, WH-1000XM6).',
        'Plattformweites Changelog, Feedback & Diagnose: Offline-Versionsverlauf, GitHub-Issue-Vorlagen und präzise BLE-Akkuabfrage.',
        'Datenschutz & Sicherheit: Apple PrivacyInfo.xcprivacy ergänzt, Open-Source-Lizenzen integriert und Abhängigkeitswarnungen behoben.',
      ],
      es: [
        'Rendimiento y control térmico: capa compartida iOS, atenuación térmica automática y modo mínimo de ahorro energético.',
        'Informes Insights y laboratorio de audio: informe de ejemplo, máquina del tiempo, 12 insignias, comparativa bajo demanda y radar espacial 360°.',
        'Catálogo y fotos reales: 1.777 dispositivos con 53 imágenes transparentes y modelos recientes (AirPods Pro 3, Sony WH-1000XM6).',
        'Historial de versiones, comentarios y diagnóstico en todas las plataformas: registro sin conexión, enlace directo a GitHub Issues y lectura BLE exacta.',
        'Privacidad y seguridad: manifiesto Apple PrivacyInfo.xcprivacy, visor de licencias y dependencias actualizadas.',
      ],
      'pt-BR': [
        'Desempenho e controle térmico: camada unificada no iOS, redução automática por temperatura e modo econômico minimalista.',
        'Insights e laboratório de áudio: relatório de exemplo, máquina do tempo, 12 conquistas, comparação sob demanda e radar espacial 360°.',
        'Catálogo e imagens: 1.777 dispositivos, 53 recortes transparentes e modelos atuais no exemplo (AirPods Pro 3, Sony WH-1000XM6).',
        'Changelog, feedback e diagnóstico multiplataforma: histórico offline integrado, envio direto para GitHub Issues e leitura exata de bateria BLE.',
        'Privacidade e segurança: inclusão de PrivacyInfo.xcprivacy, modal de licenças e correções de dependências.',
      ],
      ru: [
        'Производительность и нагрев: единый фоновый слой iOS, автоснижение нагрузки при нагреве и минималистичный режим энергосбережения.',
        'Раздел «Инсайты» и аудиолаборатория: демо-отчёт, «Машина времени», 12 достижений, отложенное сравнение наушников и 360° радар.',
        'Каталог устройств и фото: расширен до 1 777 моделей и 53 прозрачных снимков, в примерах — AirPods Pro 3 и Sony WH-1000XM6.',
        'Журнал обновлений, отзывы и диагностика: офлайн-история на всех платформах, шаблоны GitHub Issue и точный опрос заряда BLE.',
        'Приватность и безопасность: добавлены PrivacyInfo.xcprivacy, окно лицензий и устранены уязвимости зависимостей.',
      ],
      ar: [
        'الأداء والحرارة: توحيد طبقة الخلفية على iOS، والتخفيف التلقائي مع الحرارة، ووضع التوفير البسيط.',
        'التقارير التفاعلية ومختبر الصوت: تقرير تجريبي، آلة الزمن، ١٢ شارة إنجاز، مقارنة عند الطلب، ورادار صوتي 360°.',
        'الدليل والصور الرسمية: تغطية ١٬٧٧٧ جهازًا و٥٣ صورة شفافة مع أحدث السماعات (AirPods Pro 3 وSony WH-1000XM6).',
        'سجل التحديثات والملاحظات والتشخيص عبر المنصات: سجل إصدارات يعمل دون إنترنت وربط مباشر مع GitHub Issues وقراءة دقيقة لبطارية BLE.',
        'الخصوصية والأمان: إضافة PrivacyInfo.xcprivacy ونافذة التراخيص ومعالجة تنبيهات الاعتماديات.',
      ],
    },
  },
  {
    version: '2.12.0',
    major: true,
    stage: '2026-12',
    titles: {
      'zh-CN': '全端信息架构重构、按需榜单请求与后台异步统计',
      'zh-TW': '全端資訊架構重構、按需榜單請求與背景非同步統計',
      en: 'Cross-platform IA overhaul, on-demand rankings & background workers',
      ja: '全端末の情報設計刷新、ランキングオンデマンド取得とバックグラウンド集計',
      ko: '전 플랫폼 정보 구조 개편, 온디맨드 순위 조회 및 백그라운드 연산',
      fr: 'Refonte de l’architecture d’information, classements à la demande et calcul asynchrone',
      de: 'Neue Informationsarchitektur, Bedarfsabruf der Ranglisten & Hintergrund-Threads',
      es: 'Reorganización de vistas, ranking bajo demanda y cálculo en segundo plano',
      'pt-BR': 'Reestruturação das abas, ranking sob demanda e processamento em segundo plano',
      ru: 'Реорганизация разделов, загрузка рейтинга по запросу и фоновые расчёты',
      ar: 'إعادة تنظيم الواجهات والترتيب عند الطلب والحساب في الخلفية',
    },
    items: {
      'zh-CN': [
        'iPhone 与 iPad 将「今天 / 统计 / 设备 / 个人」重构为逻辑一致的四栏导航，Mac、Vision Pro 与 Apple Watch 各自适配专属布局。',
        'Web、Windows、Linux 与 Android 导入健康档案后自动切换至「报告」视图，并将聆听趋势、日历与近期记录前置。',
        '历史日期、设备分组与年度报告全面移入后台计算；静态资源支持条件请求，日历仅计算所选日期会话。',
      ],
      'zh-TW': [
        'iPhone 與 iPad 重構「今天 / 統計 / 裝置 / 個人」四欄導覽，Mac、Vision Pro 與 Apple Watch 各自最佳化版面。',
        'Web、Windows、Linux 與 Android 匯入後自動切換到報告檢視，趨勢與近期紀錄優先顯示。',
        '歷史日期與年度報告移至背景計算，靜態資源支援條件快取請求。',
      ],
      en: [
        'Streamlined iPhone/iPad navigation across Today, Stats, Devices & Profile, plus dedicated macOS, visionOS & watchOS views.',
        'Web, desktop & Android workspaces jump straight into the report after import, prioritizing trends, calendar & recent sessions.',
        'Moved heavy history/annual report calculations off the main thread and added conditional asset caching.',
      ],
    },
  },
  {
    version: '2.11.1',
    major: false,
    stage: '2026-12',
    titles: {
      'zh-CN': '冬日积雪冰裂纹衔接优化与三栏液态玻璃页脚',
      'zh-TW': '冬日積雪冰裂紋銜接最佳化與三欄液態玻璃頁尾',
      en: 'Refined winter frost joints, shaped snowcaps & glass footer',
      ja: '冬エフェクトの氷割れ・積雪フィット改善と3カラムガラスフッター',
      ko: '겨울 서리 이음새 및 버튼 맞춤 눈꽃, 3열 글래스 푸터 개선',
      fr: 'Raccords de givre améliorés, calottes de neige ajustées et pied en verre',
      de: 'Feinschliff für Eisrisse, passgenaue Schneehauben & Glas-Footer',
      es: 'Ajuste fino de grietas de hielo, nieve adaptable y pie de vidrio',
      'pt-BR': 'Ajuste fino de gelo e neve adaptável nos controles e rodapé de vidro',
      ru: 'Улучшенные ледяные узоры, шапки снега по контуру и стеклянный футер',
      ar: 'تحسين حواف الجليد وتيجان الثلج وتذييل زجاجي ثلاثي الأعمدة',
    },
    items: {
      'zh-CN': [
        '修复 Hero 与卡片边角的冰裂纹断层问题，加密 Web 与 Apple 全端的飘落雪花。',
        '顶栏图标按钮、品牌徽标及每页首张卡片配上贴合圆角轮廓的积雪点缀，换装三栏液态玻璃页脚。',
      ],
      'zh-TW': [
        '修正卡片邊角冰裂紋斷層並增加背景雪花密度。',
        '為頂欄圖示按鈕與首張卡片搭配貼合圓角的積雪裝飾，升級三欄液態玻璃頁尾。',
      ],
      en: [
        'Aligned corner ice-crack overlays cleanly without button-level gaps and enriched falling snow particles.',
        'Paired shaped snowcaps to top header controls, brand icon & lead cards, and introduced the 3-column Liquid Glass footer.',
      ],
    },
  },
  {
    version: '2.11.0',
    major: true,
    stage: '2026-12',
    titles: {
      'zh-CN': 'Apple Liquid Glass 全面换装、14 套配色与全站搜索下拉框',
      'zh-TW': 'Apple Liquid Glass 全面換裝、14 套配色與全站搜尋下拉選單',
      en: 'Full Apple Liquid Glass redesign, 14 themes & searchable dropdowns',
      ja: 'Apple Liquid Glass 全面刷新、14種のテーマと検索対応ドロップダウン',
      ko: 'Apple Liquid Glass 전면 개편, 14종 테마 및 검색형 드롭다운',
      fr: 'Refonte Apple Liquid Glass, 14 thèmes et listes déroulantes avec recherche',
      de: 'Komplettes Apple Liquid Glass Design, 14 Themes & durchsuchbare Menüs',
      es: 'Rediseño Apple Liquid Glass, 14 temas y menús desplegables con búsqueda',
      'pt-BR': 'Novo visual Apple Liquid Glass, 14 temas e menus com busca',
      ru: 'Полный редизайн Apple Liquid Glass, 14 тем и выпадающие списки с поиском',
      ar: 'تصميم Apple Liquid Glass الكامل و١٤ سمة وقوائم قابلة للبحث',
    },
    items: {
      'zh-CN': [
        '网页端与 Apple 客户端全面启用 Apple 液态玻璃质感，新增 14 套带实时搜索的主题配色与地球图标语言菜单。',
        '全站下拉选单统一样式并支持搜索过滤；上线发版标签触发与构建产物定时清理 GitHub Actions。',
      ],
      'zh-TW': [
        '網頁與 Apple 用戶端全面換裝液態玻璃設計，新增 14 套搜尋配色與地球圖示語系切換。',
        '統一全站下拉選單樣式並加入搜尋過濾；新增 Tag 自動發版與定期清理工作流程。',
      ],
      en: [
        'Applied Apple Liquid Glass styling with 14 searchable color themes and compact globe-icon language switcher.',
        'Unified all select dropdowns with built-in search and streamlined tag-based release & cleanup CI workflows.',
      ],
    },
  },
  {
    version: '2.10.0',
    major: true,
    stage: '2026-11',
    titles: {
      'zh-CN': '全端可选应用锁（生物识别 + 4 位独立 PIN 码）',
      'zh-TW': '全端可選應用程式鎖（生物辨識 + 4 位獨立 PIN 碼）',
      en: 'Optional App Lock with system biometrics & 4-digit PIN across all clients',
      ja: '全端末対応のアプリロック（生体認証＋4桁PIN）を追加',
      ko: '전 플랫폼 앱 잠금 추가 (생체 인증 + 4자리 PIN)',
      fr: 'Verrouillage d’application optionnel par biométrie et code PIN à 4 chiffres',
      de: 'Optionale App-Sperre mit Systembiometrie & 4-stelligem PIN-Code',
      es: 'Bloqueo opcional de aplicación con biometría y PIN de 4 dígitos',
      'pt-BR': 'Bloqueio opcional por biometria do sistema e PIN de 4 dígitos',
      ru: 'Дополнительная блокировка приложения по биометрии и 4-значному PIN',
      ar: 'قفل تطبيق اختياري بالتحقق الحيوي ورمز PIN من ٤ أرقام',
    },
    items: {
      'zh-CN': [
        '支持在 iPhone、iPad、Mac、Vision Pro、Android、Wear OS 及兼容 HTTPS 浏览器中启用系统生物认证或 4 位 PIN。',
        '支持锁定整应用或仅锁定聆听工作台，可自定义宽限期与后台自动重锁时间。',
      ],
      'zh-TW': [
        '支援在 Apple 全端、Android、Wear OS 與瀏覽器中開啟系統驗證或 4 位 PIN 碼。',
        '可選擇保護整個應用或僅鎖定聆聽工作台，並設定背景自動重鎖時間。',
      ],
      en: [
        'Added system biometric authentication and standalone 4-digit PIN across Apple, Android, Wear OS, Desktop & HTTPS Web.',
        'Supports whole-app or workspace-only protection with configurable grace timeouts and instant lock.',
      ],
    },
  },
  {
    version: '2.9.0',
    major: true,
    stage: '2026-10',
    titles: {
      'zh-CN': '逐日聆听日历、全端耳机工具箱与权限管理中心',
      'zh-TW': '逐日聆聽日曆、全端耳機工具箱與權限管理中心',
      en: 'Daily calendar breakdown, Headphone Tools & Apple permission center',
      ja: '日別カレンダー、全端末イヤホンツールと権限管理センター',
      ko: '일별 캘린더 분석, 이어폰 도구 및 권한 관리 센터',
      fr: 'Calendrier quotidien, outils pour écouteurs et centre des autorisations',
      de: 'Tageskalender, Kopfhörer-Werkzeuge & Berechtigungszentrale',
      es: 'Calendario diario, herramientas para auriculares y centro de permisos',
      'pt-BR': 'Calendário diário, ferramentas de fone e central de permissões',
      ru: 'Календарь по дням, инструменты для наушников и центр разрешений',
      ar: 'التقويم اليومي وأدوات السماعات ومركز إدارة الأذونات',
    },
    items: {
      'zh-CN': [
        '全端上线降噪对比评分、左右耳塞贴合度自测、除尘护理指南及双声道扫频工具。',
        '提供「今日」日历逐日钻取，以及 macOS Apple Silicon / Intel 双架构安装包与 Windows x64 安装包。',
      ],
      'zh-TW': [
        '全端上線降噪比較、耳塞密合度測試與除塵保養指南。',
        '提供逐日日曆鑽取，並分別提供 macOS 雙晶片及 Windows 安裝檔。',
      ],
      en: [
        'Launched ANC comparison, ear tip seal check, cleaning guide & gentle sweep across every client.',
        'Added interactive daily calendar drill-down alongside Apple Silicon/Intel macOS DMGs and Windows installers.',
      ],
    },
  },
  {
    version: '2.8.0',
    major: true,
    stage: '2026-09',
    titles: {
      'zh-CN': '健康指标关联分析、公开排行榜与 Siri 快捷指令',
      'zh-TW': '健康指標關聯分析、公開排行榜與 Siri 捷徑',
      en: 'Health correlations, public leaderboards & Siri Shortcuts',
      ja: '健康指標との相関分析、公開ランキングと Siri ショートカット対応',
      ko: '건강 지표 상관분석, 공개 리더보드 및 Siri 단축어 지원',
      fr: 'Corrélations de santé, classements publics et raccourcis Siri',
      de: 'Gesundheitskorrelationen, öffentliche Bestenlisten & Siri-Kurzbefehle',
      es: 'Correlaciones de salud, clasificación pública y atajos de Siri',
      'pt-BR': 'Correlações de saúde, ranking público e atalhos da Siri',
      ru: 'Корреляции со здоровьем, публичный рейтинг и быстрые команды Siri',
      ar: 'ارتباطات الصحة ولوحة الصدارة واختصارات Siri',
    },
    items: {
      'zh-CN': [
        'iPhone 与 iPad 支持按近 7/30/90 天对比聆听时长与步数、睡眠、运动及静息心率/HRV。',
        '公开排行榜按周、月、年独立统计且原始健康数据永不离开本机。',
      ],
      'zh-TW': [
        '支援將聆聽時長與步數、睡眠、運動和心率進行近 7/30/90 天關聯比較。',
        '公開排行榜依週、月、年獨立統計且原始健康資料始終留在本機。',
      ],
      en: [
        'Correlate daily listening duration with steps, exercise, sleep, resting heart rate & HRV over 7/30/90 days.',
        'Added anonymous weekly/monthly/yearly leaderboards and expanded Siri Shortcuts.',
      ],
    },
  },
  {
    version: '2.7.0',
    major: true,
    stage: '2026-08',
    titles: {
      'zh-CN': '灵动岛实时活动、Wear OS 手表伴侣与双屏适配',
      'zh-TW': '動態島即時動態、Wear OS 手錶伴侶與雙螢幕適配',
      en: 'Live Activities, Wear OS companion & dual-screen foldable support',
      ja: 'ライブアクティビティ、Wear OS コンパニオンと折りたたみ画面対応',
      ko: '라이브 액티비티, Wear OS 워치 앱 및 폴더블 듀얼스크린 지원',
      fr: 'Activités en direct, compagnon Wear OS et support écrans pliables',
      de: 'Live-Aktivitäten, Wear OS Begleit-App & Foldable-Unterstützung',
      es: 'Actividades en vivo, app para Wear OS y pantallas plegables',
      'pt-BR': 'Atividades ao Vivo, app Wear OS e suporte a telas dobráveis',
      ru: 'Живые активности, компаньон Wear OS и поддержка складных экранов',
      ar: 'الأنشطة المباشرة وتطبيق Wear OS ودعم الشاشات القابلة للطي',
    },
    items: {
      'zh-CN': [
        '上线 Apple Watch 与 Wear OS 伴侣同步，支持 133 款主屏幕图标自定义切换。',
        '支持灵动岛及锁屏实时进度、聆听地图与 iCloud 自动备份设置。',
      ],
      'zh-TW': [
        '上線 Apple Watch 與 Wear OS 手錶伴侶同步，內建 133 款桌面圖示自訂切換。',
        '新增動態島即時進度與設定自動備份支援。',
      ],
      en: [
        'Introduced Apple Watch & Wear OS companion summary sync plus 133 selectable home-screen app icons.',
        'Added iOS Live Activities / Dynamic Island progress and automatic settings backup.',
      ],
    },
  },
];

function currentVersion() {
  const text = document.querySelector('.footer-version')?.textContent?.trim();
  return text ? text.replace(/^v/i, '') : '3.1.0';
}

function detectPlatformLabel() {
  if (inAndroidApp) return 'Android';
  if (/Electron/i.test(navigator.userAgent)) {
    return /Mac/i.test(navigator.platform || navigator.userAgent) ? 'Desktop (macOS)' : 'Desktop (Electron)';
  }
  return 'Web';
}

function localizedField(map, fallbackKey = 'en') {
  return map[locale] ?? map[fallbackKey] ?? map['zh-CN'];
}

export function installChangelogUI() {
  const dialog = find('changelog-dialog');
  if (!dialog) return;

  const list = find('changelog-list');
  const empty = find('changelog-empty');
  const searchInput = find('changelog-search');
  const filterAllBtn = find('changelog-filter-all');
  const filterMajorBtn = find('changelog-filter-major');
  const envSummary = find('changelog-env-summary');
  const statusEl = find('changelog-status');
  const triggers = [
    find('open-changelog'),
    find('open-changelog-badge'),
    find('open-changelog-btn'),
  ].filter(Boolean);

  let mode = 'all';

  function updateSummary() {
    if (!envSummary) return;
    envSummary.textContent = `v${currentVersion()} · PodHours ${detectPlatformLabel()}`;
  }

  function render() {
    if (!list) return;
    updateSummary();
    const installed = currentVersion();
    const query = (searchInput?.value || '').trim().toLowerCase();

    const filtered = changelogData.filter((entry) => {
      if (mode === 'major' && !entry.major) return false;
      if (!query) return true;
      const title = localizedField(entry.titles).toLowerCase();
      const items = localizedField(entry.items).join(' ').toLowerCase();
      return (
        entry.version.toLowerCase().includes(query)
        || `v${entry.version}`.toLowerCase().includes(query)
        || title.includes(query)
        || items.includes(query)
      );
    });

    list.replaceChildren(...filtered.map((entry) => {
      const isCurrent = entry.version === installed;
      const card = element('article', undefined, `changelog-card${isCurrent ? ' is-current' : ''}`);

      const head = element('div', undefined, 'changelog-card-head');
      const left = element('div', undefined, 'changelog-card-left');
      left.append(element('span', `v${entry.version}`, 'changelog-ver-pill'));
      if (isCurrent) {
        left.append(element('span', t('当前版本'), 'changelog-tag-pill is-current'));
      } else {
        left.append(element('span', t(entry.major ? '大版本' : '维护修复'), 'changelog-tag-pill'));
      }

      const right = element('div', undefined, 'changelog-card-right');
      right.append(element('span', entry.stage, 'changelog-stage'));
      const tagLink = element('a', undefined, 'changelog-tag-link');
      tagLink.href = `${repoBase}/releases/tag/v${entry.version}`;
      tagLink.target = '_blank';
      tagLink.rel = 'noopener noreferrer';
      tagLink.setAttribute('aria-label', t('在 GitHub 查看此版本'));
      tagLink.title = t('在 GitHub 查看此版本');
      tagLink.textContent = '↗';
      right.append(tagLink);

      head.append(left, right);

      const title = element('h3', localizedField(entry.titles), 'changelog-card-title');
      const ul = element('ul', undefined, 'changelog-bullets');
      for (const item of localizedField(entry.items)) {
        ul.append(element('li', item));
      }

      const cardFoot = element('div', undefined, 'changelog-card-foot');
      const copyBtn = element('button', t('复制更新摘要'), 'button button-quiet button-small changelog-copy-btn');
      copyBtn.type = 'button';
      copyBtn.addEventListener('click', async () => {
        const text = `PodHours v${entry.version} (${entry.stage})\n${localizedField(entry.titles)}\n${localizedField(entry.items).map((x) => `- ${x}`).join('\n')}`;
        try {
          await navigator.clipboard.writeText(text);
          if (statusEl) statusEl.textContent = t('已复制更新摘要');
        } catch {
          if (statusEl) statusEl.textContent = t('复制受限，可直接前往 GitHub 查看');
        }
      });
      cardFoot.append(copyBtn);

      card.append(head, title, ul, cardFoot);
      return card;
    }));

    if (empty) empty.hidden = filtered.length > 0;
  }

  function setFilter(nextMode) {
    mode = nextMode;
    filterAllBtn?.setAttribute('aria-pressed', String(nextMode === 'all'));
    filterMajorBtn?.setAttribute('aria-pressed', String(nextMode === 'major'));
    render();
  }

  let lastFocused = null;
  function openChangelog() {
    lastFocused = document.activeElement instanceof HTMLElement ? document.activeElement : null;
    if (statusEl) statusEl.textContent = '';
    render();
    if (!dialog.open) dialog.showModal();
  }

  // 允许桌面客户端菜单或外部桥接直接呼出应用内更新日志弹窗
  window.podHoursOpenChangelog = openChangelog;

  for (const trigger of triggers) {
    trigger.addEventListener('click', openChangelog);
  }
  searchInput?.addEventListener('input', render);
  filterAllBtn?.addEventListener('click', () => setFilter('all'));
  filterMajorBtn?.addEventListener('click', () => setFilter('major'));
  dialog.addEventListener('close', () => {
    if (statusEl) statusEl.textContent = '';
    if (lastFocused?.isConnected) lastFocused.focus({ preventScroll: true });
    lastFocused = null;
  });
  window.addEventListener(localeEvent, () => {
    render();
  });

  render();
}
