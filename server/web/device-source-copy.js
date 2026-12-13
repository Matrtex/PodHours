import { locale } from './locale.js';

// 设备直读面板的动态文案受平台能力影响，只在当前界面选取对应语言。
const messages = {
  history: {
    'zh-CN': '可直接检测音频设备。支持导入 Apple / 华为·鸿蒙 / 三星 / 小米 / OPPO / vivo / 荣耀 / Google 健康导出包。',
    'zh-TW': '可直接偵測音訊裝置。支援匯入 Apple / 華為·鴻蒙 / 三星 / 小米 / OPPO / vivo / 榮耀 / Google 健康匯出檔。',
    en: 'Check audio devices here. Import health exports from Apple, Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor, or Google.',
    ja: 'オーディオ機器を検出できます。Apple・Huawei/HarmonyOS・Samsung・Xiaomi・OPPO・vivo・Honor・Google のデータを取り込めます。',
    ko: '오디오 기기를 확인하세요. Apple, Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor, Google 건강 내보내기를 지원합니다.',
    fr: 'Détectez les sorties audio. Importez les exports Apple, Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor ou Google.',
    de: 'Audiogeräte prüfen. Unterstützt Exporte von Apple, Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor und Google.',
    es: 'Detecta dispositivos de audio. Importa archivos de Apple, Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor o Google.',
    'pt-BR': 'Detecte dispositivos de áudio. Importe arquivos de Apple, Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor ou Google.',
    ru: 'Проверьте аудиоустройства. Поддерживается импорт из Apple, Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor и Google.',
    ar: 'افحص أجهزة الصوت هنا. يدعم استيراد بيانات Apple وHuawei/HarmonyOS وSamsung وXiaomi وOPPO وvivo وHonor وGoogle.',
  },
  ios: {
    'zh-CN': '在 PodsStats 内授权读取 Apple 健康，或在网页导入文件。',
    'zh-TW': '在 PodsStats 內授權讀取 Apple 健康，或在網頁匯入檔案。',
    en: 'Grant Apple Health access in PodsStats, or import a file here.',
    ja: 'PodsStats でヘルスケアへのアクセスを許可するか、ここでファイルを読み込んでください。',
    ko: 'PodsStats에서 Apple 건강에 접근을 허용하거나 여기에서 파일을 가져오세요.',
    fr: 'Autorisez l’accès à Santé dans PodsStats ou importez un fichier ici.',
    de: 'Erlaube in PodsStats den Zugriff auf Apple Health oder importiere hier eine Datei.',
    es: 'Autoriza el acceso a Salud en PodsStats o importa un archivo aquí.',
    'pt-BR': 'Autorize o acesso ao app Saúde no PodsStats ou importe um arquivo aqui.',
    ru: 'Разрешите доступ к приложению «Здоровье» в PodsStats или импортируйте файл здесь.',
    ar: 'اسمح بالوصول إلى تطبيق صحتي في PodsStats أو استورد ملفًا هنا.',
  },
  timer: {
    'zh-CN': '按系统媒体播放状态估算，包含扬声器。离开此页自动暂停。',
    'zh-TW': '依系統媒體播放狀態估算，包含揚聲器。離開此頁自動暫停。',
    en: 'Estimates media time, including speakers. Pauses when you leave this page.',
    ja: 'スピーカーを含むメディア再生時間の推定値です。ページを離れると一時停止します。',
    ko: '스피커를 포함한 미디어 재생 시간을 추정합니다. 이 페이지를 떠나면 일시 정지됩니다.',
    fr: 'Estimation du temps de lecture, haut-parleurs compris. Pause automatique en quittant cette page.',
    de: 'Geschätzte Wiedergabezeit inklusive Lautsprecher. Beim Verlassen der Seite pausiert die Messung.',
    es: 'Estima el tiempo de reproducción, incluidos los altavoces. Se pausa al salir de esta página.',
    'pt-BR': 'Estima o tempo de reprodução, inclusive nos alto-falantes. A contagem pausa ao sair desta página.',
    ru: 'Оценка времени воспроизведения, включая динамики. При уходе со страницы таймер ставится на паузу.',
    ar: 'تقدير لمدة تشغيل الوسائط بما يشمل مكبرات الصوت. يتوقف مؤقتًا عند مغادرة الصفحة.',
  },
  batteryError: {
    'zh-CN': '无法读取标准蓝牙电量，请检查设备支持和授权。',
    'zh-TW': '無法讀取標準藍牙電量，請檢查裝置支援和授權。',
    en: 'Could not read the Bluetooth Battery Service. Check device support and permission.',
    ja: 'Bluetooth のバッテリー残量を取得できません。対応状況と権限をご確認ください。',
    ko: '블루투스 배터리 정보를 읽을 수 없습니다. 기기 지원 및 권한을 확인하세요.',
    fr: 'Niveau de batterie Bluetooth indisponible. Vérifiez la compatibilité et l’autorisation.',
    de: 'Bluetooth-Akkustand nicht verfügbar. Geräteunterstützung und Berechtigung prüfen.',
    es: 'No se pudo leer la batería Bluetooth. Comprueba la compatibilidad y el permiso.',
    'pt-BR': 'Não foi possível ler a bateria Bluetooth. Confira a compatibilidade e a permissão.',
    ru: 'Не удалось узнать заряд Bluetooth-устройства. Проверьте совместимость и разрешение.',
    ar: 'تعذّرت قراءة مستوى بطارية Bluetooth. تحقّق من دعم الجهاز والإذن.',
  },
  fileError: {
    'zh-CN': '无法重新读取，请再选择一次文件。',
    'zh-TW': '無法重新讀取，請再次選取檔案。',
    en: 'Could not read the file again. Please select it again.',
    ja: '再読み込みできません。ファイルを再度選択してください。',
    ko: '다시 읽을 수 없습니다. 파일을 다시 선택하세요.',
    fr: 'Impossible de relire le fichier. Sélectionnez-le à nouveau.',
    de: 'Datei konnte nicht erneut gelesen werden. Bitte erneut auswählen.',
    es: 'No se pudo volver a leer el archivo. Selecciónalo de nuevo.',
    'pt-BR': 'Não foi possível reler o arquivo. Selecione-o novamente.',
    ru: 'Не удалось перечитать файл. Выберите его снова.',
    ar: 'تعذّرت إعادة قراءة الملف. اختره من جديد.',
  },
};

const controls = {
  'zh-CN': ['打开 PodsStats', '读取蓝牙电量', '重读已选文件', '开始计时', '暂停计时', '清零', '媒体播放中', '等待播放', '计时已暂停'],
  'zh-TW': ['開啟 PodsStats', '讀取藍牙電量', '重讀已選檔案', '開始計時', '暫停計時', '歸零', '媒體播放中', '等待播放', '計時已暫停'],
  en: ['Open PodsStats', 'Bluetooth battery', 'Read file again', 'Start timer', 'Pause timer', 'Reset', 'Playing', 'Waiting for media', 'Timer paused'],
  ja: ['PodsStats を開く', 'Bluetooth 残量', '再読み込み', '計測開始', '一時停止', 'リセット', '再生中', '再生待ち', '計測を一時停止中'],
  ko: ['PodsStats 열기', '블루투스 배터리', '파일 다시 읽기', '측정 시작', '일시 정지', '초기화', '재생 중', '재생 대기 중', '측정 일시 정지됨'],
  fr: ['Ouvrir PodsStats', 'Batterie Bluetooth', 'Relire le fichier', 'Démarrer', 'Pause', 'Réinitialiser', 'Lecture en cours', 'En attente de lecture', 'Chrono en pause'],
  de: ['PodsStats öffnen', 'Bluetooth-Akku', 'Datei neu lesen', 'Timer starten', 'Pausieren', 'Zurücksetzen', 'Wiedergabe', 'Warte auf Wiedergabe', 'Timer pausiert'],
  es: ['Abrir PodsStats', 'Batería Bluetooth', 'Volver a leer', 'Iniciar contador', 'Pausar', 'Restablecer', 'Reproduciendo', 'Esperando reproducción', 'Contador en pausa'],
  'pt-BR': ['Abrir PodsStats', 'Bateria Bluetooth', 'Reler arquivo', 'Iniciar contagem', 'Pausar', 'Redefinir', 'Reproduzindo', 'Aguardando reprodução', 'Contagem pausada'],
  ru: ['Открыть PodsStats', 'Заряд Bluetooth', 'Прочитать заново', 'Запустить таймер', 'Пауза', 'Сбросить', 'Воспроизведение', 'Ожидание', 'Таймер на паузе'],
  ar: ['فتح PodsStats', 'بطارية Bluetooth', 'إعادة قراءة الملف', 'بدء المؤقت', 'إيقاف مؤقت', 'تصفير', 'جارٍ التشغيل', 'بانتظار التشغيل', 'المؤقت متوقف مؤقتًا'],
};

export function deviceCopy() {
  const [open, battery, reread, start, pause, reset, playing, waiting, paused] = controls[locale] ?? controls.en;
  const message = (key) => messages[key][locale] ?? messages[key].en;
  return { open, battery, reread, start, pause, reset, playing, waiting, paused, message };
}
