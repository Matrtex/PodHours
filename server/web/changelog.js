import { element, find } from './elements.js';
import { inAndroidApp } from './audio-devices.js';
import { locale, localeEvent, t } from './locale.js';

const repoBase = 'https://github.com/Matrtex/PodHours';

// 内置全版本变更数据（支持离线与 CSP 严格环境秒开，无需外部请求）
const changelogData = [
  {
    version: '3.1.0',
    major: true,
    stage: '2026-12',
    titles: {
      'zh-CN': '全端圣诞夜主题、非重复冬日积雪视觉与无障碍全面完善',
      'zh-TW': '全端聖誕夜主題、非重複冬日積雪視覺與無障礙全面完善',
      en: 'Cross-platform Christmas Eve theme, non-repetitive snowcaps & full Accessibility',
      ja: '全端末クリスマスナイトテーマ、非反復の積雪演出とアクセシビリティ全面強化',
      ko: '전 플랫폼 크리스마스 이브 테마, 비반복 적설 디테일 및 접근성 전면 강화',
      fr: 'Thème Nuit de Noël multiplateforme, calottes de neige uniques et accessibilité renforcée',
      de: 'Weihnachtsnacht-Theme für alle Plattformen, abwechslungsreiche Schneehauben & Barrierefreiheit',
      es: 'Tema Nochebuena multiplataforma, nieve única y accesibilidad integral',
      'pt-BR': 'Tema Noite de Natal multiplataforma, neve variada e acessibilidade completa',
      ru: 'Рождественская тема на всех платформах, уникальные сугробы и полная доступность',
      ar: 'سمة ليلة عيد الميلاد عبر جميع المنصات وتيجان ثلجية غير مكررة ودعم شامل لإمكانية الوصول',
    },
    items: {
      'zh-CN': [
        '全端「圣诞夜」主题：Web、桌面端、iOS/iPadOS/macOS/visionOS/watchOS、小组件、灵动岛与 Android/Wear OS 同步上线松林暗夜、绯红主按钮（WCAG AA 6.26:1 对比度）、香槟金点缀及节日 Bokeh 星芒飘雪模板。',
        '冬日积雪精细化：移除内部输入框的积雪，仅保留外层卡片与弹窗上的 10 种非重复错落顶沿雪帽，并将页面底雪重构为单层边角微融渐隐效果，告别千篇一律与海浪式堆叠。',
        '跨平台无障碍完善：Web 新增 aria-activedescendant 键盘全览、弹窗焦点回落、实时播报与低透明/高对比/强制色系统适配；Apple、Android 与 Wear OS 强化 VoiceOver/TalkBack 读屏、48dp 触控热区与高对比样式。',
        '桌面与网页基础设施收口：集成 Clean URL 规范路由、静态资源内容哈希防撕裂、更新日志、GitHub Issue 一键反馈与多语言 README。',
      ],
      'zh-TW': [
        '全端「聖誕夜」主題：Web、桌面端、Apple 全生態與 Android/Wear OS 同步上線聖誕暗夜配色、香檳金點綴、節日星芒雪花與分享海報樣式。',
        '冬日積雪精修：移除巢狀輸入框積雪，僅在外層卡片與懸浮視窗保留 10 款非重複頂沿雪帽，頁面底雪重構為自然單層微融設計。',
        '全端無障礙完善：新增 ARIA 鍵盤導覽、焦點復歸、即時狀態播報及系統低透明/高對比適配，並全面增強 Apple VoiceOver 與 Android TalkBack 語意支援。',
      ],
      en: [
        'Cross-platform Christmas Eve theme across Web, Desktop, Apple ecosystem (including Widgets & Live Activities), Android & Wear OS with pine-night surfaces, WCAG AA crimson buttons (6.26:1), champagne gold accents & festive posters.',
        'Snow & frost refinement: stripped inner input snowcaps so snow ornaments appear exclusively on outer cards and dialogs using 10 distinct irregular SVG caps, paired with a single-layer subtle bottom snow blend.',
        'Accessibility across every client: added aria-activedescendant listbox navigation, dialog focus restoration, live announcer, reduced-transparency/high-contrast/forced-colors CSS media queries, plus richer VoiceOver & TalkBack semantics.',
        'Web & release polish: Clean URL routing, content-hashed asset URLs, cross-platform Release History & Feedback flows, and localized README previews.',
      ],
      ja: [
        '全端末「クリスマスナイト」テーマ：Web、デスクトップ、Apple製品群（ウィジェット・ライブアクティビティ含む）、Android・Wear OSに対応。',
        '冬エフェクト刷新：入力欄の雪を撤去し、外枠カードとダイアログのみに10種類の異なる雪キャップを配置。ページ下部の積雪も自然な単層グラデーションへ再設計。',
        '全プラットフォームのアクセシビリティ強化：キーボード操作（Home/End・aria-activedescendant）、フォーカス復帰、VoiceOver・TalkBack対応、高コントラスト・透明度低減に対応。',
      ],
      ko: [
        '전 플랫폼 「크리스마스 이브」 테마: 웹, 데스크톱, Apple 전 기기 및 Android/Wear OS에 다크 파인·크림슨(WCAG AA)·샴페인 골드 팔레트 및 축제 눈꽃 적용.',
        '적설 그래픽 개선: 내부 입력창 눈 장식을 제거하고 외부 카드와 팝업에만 서로 다른 10종의 눈 모자를 배치했으며, 하단 눈을 단일 레이어로 정돈했습니다.',
        '전면 접근성 개선: aria-activedescendant 키보드 탐색, 포커스 복원, 실시간 상태 알림, 고대비·투명도 축소 미디어 쿼리 및 VoiceOver/TalkBack 지원을 강화했습니다.',
      ],
      fr: [
        'Thème Nuit de Noël sur Web, Bureau, écosystème Apple, Android et Wear OS avec palette sapin-nuit, boutons carmin WCAG AA et flocons dorés.',
        'Neige affinée : suppression de la neige sur les champs internes pour n’orner que les cartes externes et dialogues avec 10 formes distinctes et un fondu de sol monocouche.',
        'Accessibilité étendue : navigation clavier aria-activedescendant, restauration du focus, lecteur d’écran VoiceOver/TalkBack et modes contraste élevé / transparence réduite.',
      ],
      de: [
        'Weihnachtsnacht-Theme auf Web, Desktop, Apple-Geräten, Android & Wear OS mit Tannengrün, kontraststarkem Karmesin (WCAG AA) und Festtagsposter.',
        'Verfeinerter Wintereffekt: Schneehauben nur noch auf äußeren Karten und Dialogen in 10 variierenden SVG-Formen sowie eine dezente, einlagige Bodenschneekante.',
        'Barrierefreiheit verbessert: ARIA-Tastaturnavigation, Fokus-Rückführung, Live-Ansagen, VoiceOver/TalkBack-Labels und Unterstützung für hohen Kontrast.',
      ],
      es: [
        'Tema Nochebuena en Web, Escritorio, Apple, Android y Wear OS con paleta nocturna, acentos dorados y contraste WCAG AA.',
        'Nieve mejorada: capuchones distintos en tarjetas externas y diálogos sin repetir estilos contiguos, más nieve inferior de una sola capa.',
        'Accesibilidad integral: navegación por teclado aria-activedescendant, restauración de foco, VoiceOver/TalkBack y modo de alto contraste.',
      ],
      'pt-BR': [
        'Tema Noite de Natal em Web, Desktop, ecossistema Apple, Android e Wear OS com alto contraste WCAG AA e flocos festivos.',
        'Neve refinada: removido dos campos internos para adornar apenas cartões externos e diálogos com 10 formas diferentes e base simples.',
        'Acessibilidade aprimorada: navegação por teclado aria-activedescendant, restauração de foco, VoiceOver/TalkBack e modo de alto contraste.',
      ],
      ru: [
        'Рождественская тема на всех платформах: Web, Desktop, Apple, Android и Wear OS с тёмно-хвойной палитрой, контрастом WCAG AA и золотыми акцентами.',
        'Обновлённый снег: шапки только на внешних карточках и диалогах в 10 неповтаряющихся вариантах, а также однослойный аккуратный снег у нижнего края.',
        'Полная доступность: клавиатурная навигация aria-activedescendant, возврат фокуса, поддержка VoiceOver/TalkBack и режима повышенной контрастности.',
      ],
      ar: [
        'سمة ليلة عيد الميلاد عبر الويب وسطح المكتب وأجهزة Apple وAndroid وWear OS بتباين WCAG AA ولمسات ذهبية.',
        'تحسين الثلوج: قصر تيجان الثلج على البطاقات الخارجية والنوافذ بعشرة أشكال متباينة مع طبقة ثلج سفلية أحادية هادئة.',
        'تحسينات شاملة لإمكانية الوصول: دعم لوحة المفاتيح بالكامل، واستعادة التركيز، وقارئات الشاشة VoiceOver وTalkBack ووضع التباين العالي.',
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
