import { extraMessages } from './locale-extra.js';
import { funMessages } from './locale-fun.js';

export const languages = {
  'zh-CN': '简体中文',
  'zh-TW': '繁體中文',
  en: 'English',
  ja: '日本語',
  ko: '한국어',
  fr: 'Français',
  de: 'Deutsch',
  es: 'Español',
  'pt-BR': 'Português (Brasil)',
  ru: 'Русский',
  ar: 'العربية',
};

const languageSearchAliases = {
  'zh-CN': '简体中文 chinese simplified cn 汉语 中文',
  'zh-TW': '繁體中文 繁体中文 traditional tw hk 台湾 香港',
  en: 'english 英文 英语 us uk',
  ja: '日本語 japanese 日文 日语 jp',
  ko: '한국어 korean 韩文 韩语 朝鲜语 kr',
  fr: 'français french 法文 法语 france',
  de: 'deutsch german 德文 德语 germany',
  es: 'español spanish 西班牙文 西班牙语 spain',
  'pt-BR': 'português brasil portuguese 葡萄牙文 葡萄牙语 巴西 brazil',
  ru: 'русский russian 俄文 俄语 russia',
  ar: 'العربية arabic 阿拉伯文 阿拉伯语',
};

const localeKey = 'podhours.web.language';
export let locale = 'zh-CN';
export const localeEvent = 'podhours:language';
const statusCopy = new WeakMap();

// 每行依次为简体中文、英文、繁体中文和阿拉伯文。花括号中的名称对应运行时参数。
const messages = new Map(`
在浏览器中分析 Apple 健康的耳机聆听数据，浏览耳机型号和公开聆听排行榜。|Analyze Apple Health headphone listening data, browse audio devices and view public listening rankings.|在瀏覽器中分析 Apple 健康的耳機聆聽資料，瀏覽音訊裝置與公開聆聽排行榜。|حلّل بيانات الاستماع عبر سماعات الرأس من Apple Health، وتصفّح أجهزة الصوت ولوحة الصدارة العامة.
PodHours · 耳机聆听报告|PodHours · Headphone Listening Report|PodHours · 耳機聆聽報告|PodHours · تقرير الاستماع عبر سماعات الرأس
跳到主要内容|Skip to main content|跳至主要內容|تخطَّ إلى المحتوى الرئيسي
PodHours 首页|PodHours home|PodHours 首頁|الصفحة الرئيسية لـ PodHours
主要导航|Main navigation|主要導覽|التنقّل الرئيسي
工作台|Workspace|工作區|مساحة العمل
报告|Report|報告|التقرير
设备目录|Devices|裝置目錄|الأجهزة
耳机工具|Headphone tools|耳機工具|أدوات السماعات
本机与音频输出|This device and audio outputs|本機與音訊輸出|هذا الجهاز ومخارج الصوت
检测设备|Detect devices|偵測裝置|اكتشاف الأجهزة
选择输出|Choose output|選擇輸出|اختيار مخرج الصوت
系统默认输出|System default output|系統預設輸出|مخرج الصوت الافتراضي للنظام
可用输出 · {value}|Available outputs · {value}|可用輸出 · {value}|المخارج المتاحة · {value}
媒体输出 · {value}|Media output · {value}|媒體輸出 · {value}|مخرج الوسائط · {value}
蓝牙设置|Bluetooth settings|藍牙設定|إعدادات Bluetooth
查找设备|Find device|尋找裝置|العثور على الجهاز
查找 AirPods|Find AirPods|尋找 AirPods|العثور على AirPods
设备已变化，请重新确认输出。|Devices changed. Confirm the output again.|裝置已變更，請重新確認輸出。|تغيّرت الأجهزة. تأكد من مخرج الصوت مجددًا.
无法读取输出，请在系统中确认。|Can’t read audio outputs. Check your system settings.|無法讀取輸出，請在系統設定中確認。|تعذّرت قراءة مخارج الصوت. تحقّق منها في إعدادات النظام.
降噪对比|Noise cancellation|降噪比較|مقارنة إلغاء الضوضاء
耳塞贴合|Ear tip fit|耳塞密合度|ملاءمة أطراف السماعات
除尘护理|Cleaning and care|除塵保養|التنظيف والعناية
保持环境声稳定，暂停音乐，按顺序手动切换耳机模式。|Keep background noise steady. Pause your music and switch modes manually in the order shown.|保持環境音穩定，暫停音樂，依序手動切換耳機模式。|حافظ على ثبات الضوضاء المحيطة وأوقف الموسيقى مؤقتًا وبدّل أوضاع السماعات يدويًا بالترتيب الموضّح.
关闭降噪|Noise cancellation off|關閉降噪|إلغاء الضوضاء متوقف
开启降噪|Noise cancellation on|開啟降噪|إلغاء الضوضاء مفعّل
按听到的环境声评分，0 最安静，10 最响。|Rate the background noise you hear from 0 (quietest) to 10 (loudest).|依聽到的環境音評分，0 最安靜，10 最大聲。|قيّم الضوضاء التي تسمعها من 0 (الأهدأ) إلى 10 (الأعلى صوتًا).
主观响度降低了 {value} 分。|Your loudness rating went down by {value}.|你感受到的音量降低了 {value} 分。|انخفض تقييمك لعلوّ الصوت بمقدار {value}.
主观响度升高了 {value} 分。请检查模式和耳塞密封。|Your loudness rating went up by {value}. Check the mode and ear tip seal.|你感受到的音量提高了 {value} 分。請確認模式與耳塞密合度。|ارتفع تقييمك لعلوّ الصوت بمقدار {value}. تحقّق من الوضع وإحكام أطراف السماعات.
两次评分相同。请确认降噪模式后重试。|Both ratings are the same. Check the noise cancellation mode and try again.|兩次評分相同。請確認降噪模式後再試一次。|التقييمان متساويان. تحقّق من وضع إلغاء الضوضاء وأعد المحاولة.
重新测试|Test again|重新測試|إعادة الاختبار
确认耳机已连接，调低音量，关闭单声道音频。|Connect your headphones, lower the volume and turn off mono audio.|確認耳機已連接，調低音量並關閉單聲道音訊。|تأكّد من توصيل السماعات واخفض مستوى الصوت وأوقف الصوت الأحادي.
我已确认输出和音量|I’ve checked the output and volume|我已確認輸出與音量|تحقّقت من المخرج ومستوى الصوت
分别试听两侧的低音，轻调耳塞，比较低音是否饱满、佩戴是否稳固。|Listen to each ear separately. Gently adjust the tips and check for full bass and a secure fit.|分別試聽兩側低音，輕調耳塞，確認低音是否飽滿、配戴是否穩固。|استمع إلى الجهير في كل أذن على حدة. اضبط الأطراف برفق وقارن عمق الجهير وثبات السماعات.
左耳|Left ear|左耳|الأذن اليسرى
右耳|Right ear|右耳|الأذن اليمنى
试听左耳|Play left|試聽左耳|تشغيل اليسرى
试听右耳|Play right|試聽右耳|تشغيل اليمنى
贴合良好|Good fit|密合良好|ملاءمة جيدة
需要调整|Needs adjustment|需要調整|تحتاج إلى ضبط
左右两侧均已确认贴合。|You confirmed a good fit on both sides.|已確認左右兩側皆密合。|أكّدت ملاءمة السماعتين لكلتا الأذنين.
调整耳塞角度或换个尺寸，再试听标记的一侧。|Adjust the angle or try a different tip size, then replay the marked side.|調整耳塞角度或換個尺寸，再試聽標記的一側。|اضبط زاوية الطرف أو جرّب مقاسًا آخر، ثم أعد الاستماع إلى الجانب المحدد.
停止播放|Stop playback|停止播放|إيقاف التشغيل
正在试听左耳…|Playing on the left…|正在試聽左耳…|جارٍ التشغيل في الأذن اليسرى…
正在试听右耳…|Playing on the right…|正在試聽右耳…|جارٍ التشغيل في الأذن اليمنى…
播放已停止。|Playback stopped.|播放已停止。|توقّف التشغيل.
无法播放，请检查系统输出和浏览器音频权限。|Can’t play audio. Check the system output and browser sound permissions.|無法播放，請檢查系統輸出與瀏覽器音訊權限。|تعذّر التشغيل. تحقّق من مخرج النظام وأذونات الصوت في المتصفح.
AirPods Pro 官方贴合度测试|Apple’s AirPods Pro fit test|AirPods Pro 官方密合度測試|اختبار الملاءمة الرسمي لسماعات AirPods Pro
取下耳机，断开电源，检查耳塞和网罩。|Remove your headphones, disconnect power and check the tips and mesh.|取下耳機，拔除電源，檢查耳塞與網罩。|انزع السماعات وافصلها عن الطاقة وافحص الأطراف والشبكات.
按厂商说明用柔软的干布清除表面灰尘，避免尖锐工具。|Follow the manufacturer’s instructions. Wipe away dust with a soft, dry cloth and avoid sharp tools.|依製造商指示使用柔軟的乾布清除表面灰塵，避免使用尖銳工具。|اتبع تعليمات الشركة المصنّعة. أزل الغبار بقطعة قماش ناعمة وجافة وتجنّب الأدوات الحادّة.
确认完全干燥后装回耳塞，再连接耳机。|Let everything dry completely before refitting the tips and reconnecting your headphones.|確認完全乾燥後裝回耳塞，再連接耳機。|اترك كل الأجزاء تجف تمامًا قبل إعادة تركيب الأطراف وتوصيل السماعات.
记录本次护理|Log cleaning|記錄本次保養|تسجيل التنظيف
最近护理 · {value}|Last cleaned · {value}|最近保養 · {value}|آخر تنظيف · {value}
清除护理记录|Clear cleaning record|清除保養紀錄|مسح سجل التنظيف
仅在本次会话中保留护理时间。|The cleaning time is saved for this session only.|保養時間只會保留到這次工作階段結束。|يُحفظ وقت التنظيف لهذه الجلسة فقط.
清洁后复听|Listen again after cleaning|清潔後再試聽|إعادة الاستماع بعد التنظيف
AirPods 清洁指南|AirPods cleaning guide|AirPods 清潔指南|دليل تنظيف AirPods
我已取下耳机并调低音量|I’ve taken off my headphones and lowered the volume|我已取下耳機並調低音量|نزعت السماعات وخفضت مستوى الصوت
轻柔扫频|Gentle frequency sweep|輕柔掃頻|مسح ترددي خافت
正在扫频…|Sweeping frequencies…|正在掃頻…|جارٍ مسح الترددات…
扫频用于检查杂音，清除灰尘仍需手动清洁。|Use the sweep to listen for distortion. Remove dust by hand.|掃頻用於檢查雜音，清除灰塵仍需手動清潔。|استخدم المسح الترددي لسماع أي تشويش. أزل الغبار يدويًا.
无法清除护理记录，请检查本机存储权限。|Can’t clear the cleaning record. Check local storage permissions.|無法清除保養紀錄，請檢查本機儲存權限。|تعذّر مسح سجل التنظيف. تحقّق من أذونات التخزين المحلي.
重新检测完成。|Device scan complete.|重新偵測完成。|اكتملت إعادة فحص الأجهزة.
排行榜|Rankings|排行榜|الصدارة
下载应用|Download app|下載應用程式|تنزيل التطبيق
更改网页配色|Change website theme|更改網頁配色|تغيير مظهر الموقع
网页配色|Website theme|網頁配色|مظهر الموقع
跟随设备|Follow system|跟隨裝置|حسب إعداد الجهاز
浅色|Light|淺色|فاتح
石墨|Graphite|石墨|جرافيت
深海|Deep sea|深海|أعماق البحر
暮色|Twilight|暮色|الشفق
网页语言|Website language|網頁語言|لغة الموقع
跟随浏览器|Use browser language|使用瀏覽器語言|استخدام لغة المتصفح
耳机聆听报告|Headphone Listening Report|耳機聆聽報告|تقرير الاستماع عبر سماعات الرأس
从 Apple 健康导入记录，回看聆听时长、最常用的耳机和每天的使用习惯。|Import your Apple Health records to see listening time, favorite headphones and daily habits.|從 Apple 健康匯入記錄，回顧聆聽時長、最常使用的耳機和每日使用習慣。|استورد سجلات Apple Health لعرض مدة الاستماع والسماعات الأكثر استخدامًا وعاداتك اليومية.
选择健康文件|Choose health file|選擇健康檔案|اختيار ملف البيانات الصحية
也可以把 ZIP 或 XML 拖到这里|Or drop a ZIP or XML file here|也可以將 ZIP 或 XML 拖曳至此|أو اسحب ملف ZIP أو XML إلى هنا
健康数据导入进度|Health data import progress|健康資料匯入進度|تقدّم استيراد البيانات الصحية
取消导入|Cancel import|取消匯入|إلغاء الاستيراد
原始健康数据仅在当前浏览器内处理|Your health data is processed in this browser.|原始健康資料僅在目前的瀏覽器內處理|تُعالَج بياناتك الصحية داخل هذا المتصفح.
从 iPhone 导出健康数据|Export health data from iPhone|從 iPhone 匯出健康資料|تصدير البيانات الصحية من iPhone
打开 iPhone 的「健康」App，轻点个人头像。|Open the Health app on your iPhone and tap your profile picture.|開啟 iPhone 的「健康」App，點一下個人頭像。|افتح تطبيق «صحتي» على iPhone واضغط على صورة ملفك الشخصي.
选择「导出所有健康数据」。|Choose “Export All Health Data”.|選擇「匯出所有健康資料」。|اختر «تصدير كل البيانات الصحية».
将 ZIP 存到「文件」，回到这里选取。|Save the ZIP in Files, then select it here.|將 ZIP 儲存到「檔案」，再回到這裡選取。|احفظ ملف ZIP في تطبيق «الملفات»، ثم اختره هنا.
聆听报告|Listening report|聆聽報告|تقرير الاستماع
导出 CSV|Export CSV|匯出 CSV|تصدير CSV
分享聆听人格|Share listening persona|分享聆聽人格|مشاركة نمط الاستماع
日期快捷选择|Date presets|日期快速選取|نطاقات التاريخ الجاهزة
全部|All|全部|الكل
近 7 天|7 days|近 7 天|آخر ٧ أيام
近 30 天|30 days|近 30 天|آخر ٣٠ يومًا
近 90 天|90 days|近 90 天|آخر ٩٠ يومًا
近一年|Past year|近一年|العام الماضي
起始日期|Start date|開始日期|تاريخ البدء
结束日期|End date|結束日期|تاريخ الانتهاء
耳机|Headphones|耳機|سماعات الرأس
全部耳机|All headphones|所有耳機|جميع السماعات
重置筛选|Reset filters|重設篩選|إعادة ضبط عوامل التصفية
修正耳机名称|Rename headphones|修正耳機名稱|تغيير اسم السماعة
这个范围内没有耳机聆听记录。|No headphone listening records in this range.|這個範圍內沒有耳機聆聽記錄。|لا توجد سجلات استماع عبر السماعات في هذا النطاق.
总聆听时长|Listening time|總聆聽時長|مدة الاستماع
活跃天数|Active days|活躍天數|أيام النشاط
日均时长|Daily average|每日平均時長|المتوسط اليومي
平均音量|Average volume|平均音量|متوسط مستوى الصوت
聆听次数|Sessions|聆聽次數|الجلسات
高音量占比（≥80 dB）|Time at ≥80 dB|高音量占比（≥80 dB）|الوقت عند ٨٠ ديسيبل فأكثر
聆听趋势|Listening trends|聆聽趨勢|اتجاهات الاستماع
聆听日历|Listening calendar|聆聽行事曆|تقويم الاستماع
选择日期查看当天记录|Select a day to see its activity|選擇日期以查看當天記錄|اختر يومًا لعرض نشاطه
聆听时长从少到多|Listening time from shortest to longest|聆聽時長由少至多|مدة الاستماع من الأقصر إلى الأطول
少|Less|少|أقل
多|More|多|أكثر
耳机分布|Headphone breakdown|耳機使用分布|توزيع الاستخدام حسب السماعة
聆听时段|Listening by hour|聆聽時段|الاستماع حسب الساعة
星期分布|Listening by weekday|星期分布|الاستماع حسب يوم الأسبوع
音量分布|Volume breakdown|音量分布|التوزيع حسب مستوى الصوت
记录来源|Record sources|記錄來源|مصادر السجلات
近期聆听记录|Recent sessions|近期聆聽記錄|الجلسات الأخيرة
最长一次|Longest session|最長一次|أطول جلسة
报告详情|Report details|報告詳情|تفاصيل التقرير
聆听人格|Listening persona|聆聽人格|نمط الاستماع
查看聆听排行榜|View listening rankings|查看聆聽排行榜|عرض لوحة صدارة الاستماع
清除本次导入|Clear imported data|清除本次匯入|مسح البيانات المستوردة
音频设备目录|Audio device directory|音訊裝置目錄|دليل أجهزة الصوت
搜索设备|Search devices|搜尋裝置|البحث عن أجهزة
型号、品牌、分类或编号|Model, brand, category or ID|型號、品牌、分類或編號|الطراز أو العلامة التجارية أو الفئة أو رقم الطراز
品牌|Brand|品牌|العلامة التجارية
全部品牌|All brands|所有品牌|جميع العلامات التجارية
分类|Category|分類|الفئة
全部分类|All categories|所有分類|جميع الفئات
只看收藏|Favorites only|僅顯示收藏|المفضّلة فقط
重试|Retry|重試|إعادة المحاولة
音频设备型号|Audio device models|音訊裝置型號|طُرُز أجهزة الصوت
显示更多型号|Show more models|顯示更多型號|عرض المزيد من الطُّرُز
聆听排行榜|Listening rankings|聆聽排行榜|لوحة صدارة الاستماع
排行榜周期|Ranking period|排行榜週期|فترة الترتيب
本周|This week|本週|هذا الأسبوع
本月|This month|本月|هذا الشهر
本年|This year|本年|هذا العام
聆听时长排名|Listening time rankings|聆聽時長排名|الترتيب حسب مدة الاستماع
排名|Rank|排名|الترتيب
昵称|Nickname|暱稱|الاسم المستعار
时长|Time|時長|المدة
正在获取排行榜…|Loading rankings…|正在取得排行榜…|جارٍ تحميل لوحة الصدارة…
加入排行榜|Join rankings|加入排行榜|الانضمام إلى لوحة الصدارة
榜单由参与者自报。确认后仅公开昵称和 UTC 周、月、年的汇总分钟数。请使用同一浏览器更新或移除记录。|Participants submit their own totals. Only your nickname and your weekly, monthly and yearly totals in UTC become public after you confirm. Use this browser to update or remove your entry.|榜單由參與者自行回報。確認後僅公開暱稱及 UTC 週、月、年的彙總分鐘數。請使用同一個瀏覽器更新或移除記錄。|يرسل المشاركون مجموع مددهم بأنفسهم. بعد تأكيدك، يُنشر اسمك المستعار وإجمالي الدقائق للأسبوع والشهر والسنة وفق UTC فقط. استخدم هذا المتصفح لتحديث إدخالك أو حذفه.
先导入健康文件|Import a health file first|請先匯入健康檔案|استورد ملف البيانات الصحية أولًا
公开昵称|Public nickname|公開暱稱|الاسم المستعار العلني
我同意公开以上信息|I agree to make this information public|我同意公開上述資訊|أوافق على نشر هذه المعلومات
发布到排行榜|Publish to rankings|發佈至排行榜|النشر على لوحة الصدارة
退出并删除记录|Leave and remove entries|退出並移除記錄|المغادرة وحذف الإدخالات
设备型号|Device model|裝置型號|طراز الجهاز
收藏型号|Favorite model|收藏型號|إضافة الطراز إلى المفضّلة
取消收藏|Remove from favorites|取消收藏|إزالة من المفضّلة
关闭设备详情|Close device details|關閉裝置詳情|إغلاق تفاصيل الجهاز
编号与别名|IDs and aliases|編號與別名|الأرقام والأسماء البديلة
原厂音响配置因车型版本和地区而异。|Factory audio configurations vary by vehicle trim and region.|原廠音響配置因車型版本和地區而異。|تختلف تجهيزات الصوت الأصلية بحسب فئة السيارة والمنطقة.
关闭名称设置|Close name settings|關閉名稱設定|إغلاق إعدادات الاسم
报告显示名称|Name shown in the report|報告顯示名稱|الاسم الظاهر في التقرير
目录型号|Directory models|目錄型號|الطُّرُز في الدليل
应用|Apply|套用|تطبيق
还原名称|Restore name|還原名稱|استعادة الاسم
关闭海报|Close poster|關閉海報|إغلاق الملصق
聆听人格海报预览|Listening persona poster preview|聆聽人格海報預覽|معاينة ملصق نمط الاستماع
配色|Color theme|配色|الألوان
暮色靛蓝|Indigo dusk|暮色靛藍|الشفق النيلي
沉静森林|Quiet forest|靜謐森林|غابة هادئة
暖焰|Warm ember|暖焰|جمر دافئ
比例|Aspect ratio|長寬比|نسبة الأبعاد
语言|Language|語言|اللغة
下载图片|Download image|下載圖片|تنزيل الصورة
系统分享|Share|系統分享|مشاركة
GitHub 源码|GitHub source|GitHub 原始碼|الشيفرة على GitHub
半入耳|Semi-in-ear|半入耳式|شبه داخل الأذن
入耳式|In-ear|入耳式|داخل الأذن
包耳式|Over-ear|包耳式|محيطة بالأذن
贴耳式|On-ear|貼耳式|فوق الأذن
开放式|Open-ear|開放式|مفتوحة الأذن
骨传导|Bone conduction|骨傳導|توصيل عظمي
耳夹式|Ear clip|耳夾式|مشبك الأذن
耳挂式|Ear hook|耳掛式|خطّاف الأذن
智能音频眼镜|Smart audio glasses|智慧音訊眼鏡|نظارات صوتية ذكية
监听耳机|In-ear monitor|監聽耳機|سماعات مراقبة
游戏耳机|Gaming headset|遊戲耳機|سماعات ألعاب
车载音响|Car audio|車載音響|صوت السيارة
音箱|Speakers|揚聲器|مكبّرات صوت
回音壁|Soundbars|聲霸|مكبّرات صوت شريطية
功放与接收器|Amps and receivers|擴大機與接收器|مضخّمات ومستقبلات
电视|Televisions|電視|أجهزة تلفاز
助听设备|Hearing aids|助聽裝置|معينات سمعية
数字音频|Digital audio|數位音訊|صوت رقمي
内置输出|Built-in output|內建輸出|مخرج مدمج
还没有收藏的型号|No favorite models yet|尚未收藏任何型號|لم تُضف طُرُزًا إلى المفضّلة بعد
没有符合条件的设备|No matching devices|沒有符合條件的裝置|لا توجد أجهزة مطابقة
{value} 款设备|Devices found: {value}|{value} 款裝置|الأجهزة المطابقة: {value}
正在读取音频设备目录…|Loading the audio device directory…|正在讀取音訊裝置目錄…|جارٍ تحميل دليل أجهزة الصوت…
暂时无法读取音频设备目录|Unable to load the audio device directory|暫時無法讀取音訊裝置目錄|تعذّر تحميل دليل أجهزة الصوت
周榜|Weekly ranking|週榜|ترتيب الأسبوع
月榜|Monthly ranking|月榜|ترتيب الشهر
年榜|Yearly ranking|年榜|ترتيب السنة
不到 1 分钟|Under 1 minute|不到 1 分鐘|أقل من دقيقة
所选范围暂无数据。|No data in the selected range.|所選範圍內沒有資料。|لا توجد بيانات في النطاق المحدّد.
{range}。选择日期查看时长。|{range}. Select a day to see its listening time.|{range}。選擇日期查看時長。|{range}. اختر يومًا لعرض مدة الاستماع فيه.
全部记录|All records|所有記錄|جميع السجلات
次数：{value}|Sessions: {value}|次數：{value}|الجلسات: {value}
活跃日平均|Average on active days|活躍日平均|المتوسط في أيام النشاط
最长连续聆听|Longest listening streak|最長連續聆聽|أطول سلسلة استماع
最忙的一天|Top listening day|聆聽最多的一天|أكثر أيام الاستماع
时长最多的月份|Top listening month|聆聽最多的月份|أكثر أشهر الاستماع
结束日期必须晚于或等于开始日期。|The end date must be on or after the start date.|結束日期必須晚於或等於開始日期。|يجب ألا يسبق تاريخ الانتهاء تاريخ البدء.
正在本地读取健康文件…|Reading your health file locally…|正在本機讀取健康檔案…|جارٍ قراءة ملف البيانات الصحية محليًا…
已完成本地分析。|Local analysis complete.|已完成本機分析。|اكتمل التحليل المحلي.
健康文件分析器加载失败，请刷新页面后重试。|Couldn't load the health file reader. Reload the page to try again.|健康檔案分析器載入失敗，請重新整理頁面後再試。|تعذّر تحميل قارئ الملفات الصحية. أعد تحميل الصفحة وحاول مجددًا.
正在加载榜单…|Loading rankings…|正在載入榜單…|جارٍ تحميل لوحة الصدارة…
本期暂无参榜记录。|No entries for this period yet.|本期尚無參榜記錄。|لا توجد إدخالات لهذه الفترة بعد.
暂时无法加载榜单。|Couldn't load rankings.|暫時無法載入榜單。|تعذّر تحميل لوحة الصدارة.
正在计算当前 UTC 周期…|Calculating totals for the current UTC periods…|正在計算目前的 UTC 週期…|جارٍ حساب الإجماليات للفترات الحالية وفق UTC…
无法获取当前榜单周期。|Couldn't fetch the current ranking periods.|無法取得目前的榜單週期。|تعذّر جلب فترات الترتيب الحالية.
重新计算|Recalculate|重新計算|إعادة الحساب
当前周期需累计至少 1 分钟才可参榜。|At least one minute in a current period is required to join.|目前的週期需累計至少 1 分鐘才可參榜。|يلزم تسجيل دقيقة واحدة على الأقل في إحدى الفترات الحالية للانضمام.
正在提交…|Submitting…|正在送出…|جارٍ الإرسال…
浏览器无法保存参榜凭据。请允许本地存储后重试。|Couldn't save your ranking credentials. Enable local storage and try again.|瀏覽器無法儲存參榜憑證。請允許使用本機儲存空間後重試。|تعذّر حفظ بيانات اعتماد لوحة الصدارة. اسمح بالتخزين المحلي ثم حاول مجددًا.
已更新公开榜单。|Public entries updated.|已更新公開榜單。|حُدّثت الإدخالات العامة.
昵称须为 1 至 24 个字符，并且不能包含控制字符。|Use 1 to 24 characters for your nickname, with no control characters.|暱稱須為 1 至 24 個字元，且不得含有控制字元。|يجب أن يتكوّن الاسم المستعار من ١ إلى ٢٤ حرفًا بدون رموز تحكّم.
当前周期的聆听时长无效。请重新计算后提交。|The listening time for this period is invalid. Recalculate before submitting.|目前週期的聆聽時長無效。請重新計算後送出。|مدة الاستماع لهذه الفترة غير صالحة. أعد الحساب قبل الإرسال.
榜单周期已更新，请确认新汇总后提交。|The ranking periods changed. Review the new totals before submitting.|榜單週期已更新，請確認新的彙總後送出。|تغيّرت فترات الترتيب. راجع الإجماليات الجديدة قبل الإرسال.
提交失败，请稍后重试。|Couldn't submit. Try again later.|送出失敗，請稍後再試。|تعذّر الإرسال. حاول مجددًا لاحقًا.
退出排行榜并删除此浏览器提交的公开条目？|Leave the rankings and remove the public entries submitted from this browser?|退出排行榜並刪除此瀏覽器送出的公開項目？|هل تريد مغادرة لوحة الصدارة وحذف الإدخالات العامة المرسلة من هذا المتصفح؟
暂时无法退出排行榜，请稍后重试。|Couldn't leave the rankings. Try again later.|暫時無法退出排行榜，請稍後再試。|تعذّرت مغادرة لوحة الصدارة. حاول مجددًا لاحقًا.
已删除周、月、年榜公开条目。|Weekly, monthly and yearly entries removed.|已移除週、月及年榜的公開項目。|حُذفت إدخالات الأسبوع والشهر والسنة العامة.
日期,聆听秒数|Date,Listening seconds|日期,聆聽秒數|التاريخ,ثواني الاستماع
PodHours-每日聆听.csv|PodHours-daily-listening.csv|PodHours-每日聆聽.csv|PodHours-الاستماع-اليومي.csv
已取消导入。|Import canceled.|已取消匯入。|أُلغي الاستيراد.
已清除本次导入。|Imported data cleared.|已清除本次匯入。|مُسحت البيانات المستوردة.
原始名称 {value}。修改仅用于本次报告。|Original name: {value}. This change applies to the current report.|原始名稱為 {value}。修改僅適用於本次報告。|الاسم الأصلي: {value}. يسري هذا التغيير على التقرير الحالي.
请输入耳机名称。|Enter a headphone name.|請輸入耳機名稱。|أدخل اسم سماعة الرأس.
未知耳机|Unknown headphones|未知耳機|سماعة غير معروفة
请选择有效的设备和日期范围。|Select a valid device and date range.|請選擇有效的裝置和日期範圍。|اختر جهازًا ونطاق تاريخ صالحين.
无法确定当前榜单周期。|Couldn't determine the current ranking periods.|無法判定目前的榜單週期。|تعذّر تحديد فترات الترتيب الحالية.
请选择 Apple 健康导出的 ZIP 或 XML。|Select a ZIP or XML exported from Apple Health.|請選擇 Apple 健康匯出的 ZIP 或 XML。|اختر ملف ZIP أو XML مُصدّرًا من Apple Health.
文件中没有可统计的耳机音频暴露记录。|The file contains no headphone audio exposure records to analyze.|檔案中沒有可統計的耳機音訊暴露記錄。|لا يحتوي الملف على سجلات تعرّض لصوت سماعات الرأس قابلة للتحليل.
请选择有效的 Apple 健康导出文件。|Select a valid Apple Health export.|請選擇有效的 Apple 健康匯出檔案。|اختر ملف تصدير صالحًا من Apple Health.
ZIP 中找不到 export.xml。|The ZIP does not contain export.xml.|ZIP 中找不到 export.xml。|لا يحتوي ملف ZIP على export.xml.
文件导入仍在进行中。|An import is already in progress.|檔案正在匯入中。|هناك عملية استيراد جارية بالفعل.
请先导入 Apple 健康数据。|Import Apple Health data first.|請先匯入 Apple 健康資料。|استورد بيانات Apple Health أولًا.
无法读取该健康导出文件。|Couldn't read this health export.|無法讀取這份健康匯出檔案。|تعذّرت قراءة ملف تصدير البيانات الصحية.
我的聆听人格|My listening persona|我的聆聽人格|نمط الاستماع الخاص بي
夜间听众|Night listener|夜間聽眾|مستمع ليلي
白天听众|Daytime listener|日間聽眾|مستمع نهاري
高音量常客|High-volume regular|高音量常客|مستمع بصوت مرتفع
全天候听众|All-day listener|全天候聽眾|مستمع طوال اليوم
长跑听众|Long-distance listener|長跑聽眾|مستمع على المدى الطويل
长听|Long sessions|長時聆聽|جلسات طويلة
短听|Short sessions|短時聆聽|جلسات قصيرة
规律|Consistent|規律|منتظم
随心|Flexible|隨心|مرن
轻声|Quiet|輕聲|صوت هادئ
响亮|Loud|響亮|صوت مرتفع
累计聆听时长|Total listening time|累計聆聽時長|إجمالي مدة الاستماع
每日时段分布|Listening by hour|每日時段分布|التوزيع بالساعة
PodHours-聆听人格.png|PodHours-listening-persona.png|PodHours-聆聽人格.png|PodHours-نمط-الاستماع.png
当前浏览器无法绘制海报。|This browser couldn't draw the poster.|目前的瀏覽器無法繪製海報。|تعذّر رسم الملصق في هذا المتصفح.
无法生成图片，请重新选择海报样式。|Couldn't make the image. Choose a different poster style.|無法產生圖片，請改選其他海報樣式。|تعذّر إنشاء الصورة. اختر نمطًا آخر للملصق.
系统分享暂不可用，可以下载图片。|Sharing is unavailable. Download the image to save it.|目前無法使用系統分享，可下載圖片。|المشاركة غير متاحة. يمكنك تنزيل الصورة لحفظها.
设备和数据来源|Device and data sources|裝置與資料來源|الجهاز ومصادر البيانات
系统没有向网页公开耳机聆听历史。请选择支持的 Apple 健康导出文件。|System headphone listening history is unavailable to websites. Choose a supported Apple Health export.|系統未向網頁開放耳機聆聽記錄。請選擇支援的 Apple 健康匯出檔案。|لا يتيح النظام لمواقع الويب سجل الاستماع عبر سماعات الرأس. اختر ملف تصدير مدعومًا من Apple Health.
从文件系统打开|Open from the file system|從檔案系統開啟|فتح من نظام الملفات
查询音频输出|Check audio output|查詢音訊輸出|عرض مخرج الصوت
当前设备 · {value}|Current device · {value}|目前裝置 · {value}|الجهاز الحالي · {value}
浏览器地区和时区 · {value}|Browser region and time zone · {value}|瀏覽器地區與時區 · {value}|منطقة المتصفح وتوقيته · {value}
统计口径和数据去向|How reports count and share data|統計口徑與資料去向|طريقة احتساب البيانات ومشاركتها
PodHours 支持哪些记录？|Which records does PodHours support?|PodHours 支援哪些記錄？|ما السجلات التي يدعمها PodHours؟
导入 Apple 健康的 ZIP 或 XML 后，网页从耳机音频暴露记录统计聆听时长、会话、音量和耳机使用分布。|After importing an Apple Health ZIP or XML file, PodHours uses headphone audio exposure records to report listening time, sessions, volume, and usage by device.|匯入 Apple 健康的 ZIP 或 XML 後，網頁會從耳機音訊暴露記錄統計聆聽時間、工作階段、音量與耳機使用情形。|بعد استيراد ملف ZIP أو XML من صحتي، يعرض PodHours مدة الاستماع والجلسات ومستوى الصوت والاستخدام حسب الجهاز.
同时使用多副耳机怎么计时？|How are overlapping headphone records counted?|同時使用多副耳機怎麼計時？|كيف تُحسب سجلات سماعات الرأس المتداخلة؟
全部耳机报告合并重叠的聆听区间，同一段时间只计一次。设备报告按所选耳机计算。|The all-headphones report merges overlapping listening intervals and counts each interval once. Device reports use the selected headphones.|所有耳機的報告會合併重疊的聆聽區間，同一段時間只計一次。裝置報告依照選取的耳機計算。|يدمج التقرير الشامل فترات الاستماع المتداخلة ويحسبها مرة واحدة. تقارير الأجهزة تستخدم سماعات الرأس المحددة.
参加公开榜单会分享什么？|What does joining the public leaderboard share?|參加公開排行榜會分享什麼？|ما الذي يُشارَك عند الانضمام إلى لوحة الصدارة؟
确认参榜后会公开昵称和当前周、月、年的实测聆听分钟数，周期按 UTC 划分。原始健康文件留在当前浏览器。|Joining publishes your nickname and measured listening minutes for the current UTC week, month, and year. The original health file stays in your browser.|確認參加後會公開暱稱與目前週、月、年的實測聆聽分鐘數，週期按 UTC 劃分。原始健康檔案留在目前的瀏覽器。|ينشر الانضمام اسمك المستعار ودقائق الاستماع المقاسة للأسبوع والشهر والسنة الحالية حسب UTC. يبقى ملف الصحة الأصلي في المتصفح.
已授权的音频输出 · {value}|Authorized audio output · {value}|已授權的音訊輸出 · {value}|مخرج الصوت المصرح به · {value}
无法从文件系统打开。请使用上方的文件选择器。|Couldn't open the file system picker. Use the file button above.|無法從檔案系統開啟。請使用上方的檔案選擇器。|تعذّر فتح منتقي الملفات. استخدم زر اختيار الملفات أعلاه.
浏览器未提供音频输出名称。|The browser didn't provide a name for this audio output.|瀏覽器未提供音訊輸出名稱。|لم يقدّم المتصفح اسمًا لمخرج الصوت.
浏览器未能授予音频输出访问权限。|The browser could not grant access to an audio output.|瀏覽器未能授予音訊輸出存取權限。|تعذّر على المتصفح منح إذن الوصول إلى مخرج الصوت.
Android 未公开耳机聆听历史接口。可导入 Apple 健康导出文件。|Android does not expose headphone listening history. You can import an Apple Health export.|Android 未開放耳機聆聽記錄介面。可匯入 Apple 健康匯出檔案。|لا يوفّر Android واجهة لسجل الاستماع عبر سماعات الرأس. يمكنك استيراد ملف من Apple Health.
无法保存报告。请更新 Android System WebView 或缩小文件。|Couldn't save the report. Update Android System WebView or try a smaller file.|無法儲存報告。請更新 Android System WebView 或縮小檔案。|تعذّر حفظ التقرير. حدّث Android System WebView أو جرّب ملفًا أصغر.
同步到手表|Sync to watch|同步至手錶|المزامنة مع الساعة
同步手表|Sync watch|同步手錶|مزامنة الساعة
冬日雪景|Winter snowfall|冬日雪景|تساقط الثلوج الشتوي
已有可查看的聆听报告|Listening report ready|已有可檢視的聆聽報告|تقرير الاستماع جاهز
查看报告|View report|檢視報告|عرض التقرير
更换文件|Change file|更換檔案|تغيير الملف
参与人数|Participants|參與人數|المشاركون
平均时长|Average|平均時長|المتوسط
中位数|Median|中位數|الوسيط
搜索语言|Search languages|搜尋語言|ابحث عن لغة
搜索配色|Search themes|搜尋配色|ابحث عن مظهر
搜索选项|Search options|搜尋選項|ابحث في الخيارات
产品介绍|Product overview|產品介紹|نظرة عامة على المنتج
官方资料|Official specs|官方資料|بيانات رسمية
综合整理|Curated summary|綜合整理|ملخّص مُنسّق
核心参数|Key specifications|核心參數|المواصفات الأساسية
驱动与声学|Driver & acoustics|單體與聲學|المشغّل والصوتيات
降噪与聆听|ANC & listening|降噪與聆聽|عزل الضوضاء والاستماع
连接与接口|Connectivity|連線與介面|الاتصال والمنافذ
续航与供电|Battery & power|續航與供電|البطارية والطاقة
防护与耐用|Protection|防護與耐用|الحماية والمتانة
重量与尺寸|Weight & fit|重量與尺寸|الوزن والمقاس
查看官网|Official site|前往官網|الموقع الرسمي
发布与定位|Release & tier|發表與定位|الإصدار والفئة
关闭|Close|關閉|إغلاق
未找到匹配项|No matches found|找不到相符項目|لا توجد نتائج مطابقة
圣诞夜|Christmas Eve|聖誕夜|ليلة الميلاد
元旦跨年|New Year's Eve|元旦跨年|ليلة رأس السنة
冬日星夜|Orthodox Winter|冬日星夜|شتاء النجوم
农历春节|Lunar New Year|農曆春節|السنة القمرية الجديدة
情人节 / 七夕|Valentine & Qixi|情人節 / 七夕|عيد الحب
元宵灯会|Lantern Festival|元宵燈會|مهرجان الفوانيس
圣帕特里克节|St. Patrick's Day|聖派翠克節|عيد القديس باتريك
樱花花见季|Sakura Hanami|櫻花花見季|موسم أزهار الكرز
复活节 / 地球日|Easter & Earth Day|復活節 / 地球日|الفصح ويوم الأرض
国际音乐日|World Music Day|國際音樂日|اليوم العالمي للموسيقى
端午节|Dragon Boat Festival|端午節|مهرجان قوارب التنين
中秋节|Mid-Autumn Festival|中秋節|مهرجان منتصف الخريف
万圣夜|Halloween Night|萬聖夜|ليلة الهالوين
感恩节|Thanksgiving|感恩節|عيد الشكر
开斋 · 星月夜|Eid Starry Night|開齋 · 星月夜|ليلة العيد والهلال
全球节日主题|Global Festivals|全球節日主題|المناسبات العالمية
按节日日期自动切换|Auto-switch on holiday dates|依節日日期自動切換|تبديل تلقائي في الأعياد
已开启|Enabled|已開啟|مفعّل
已关闭|Disabled|已關閉|معطّل
节日灯效|Festival lights|節日燈效|أضواء الاحتفال
极光白|Aurora White|極光白|أبيض الشفق
冰川蓝|Glacier Frost|冰川藍|أزرق جليدي
樱花雾|Sakura Mist|櫻花霧|ضباب الساكورا
薰衣草|Lavender Mist|薰衣草|ضباب اللافندر
薄荷冰|Mint Ice|薄荷冰|ثلج النعناع
石墨黑|Graphite|石墨黑|جرافيت
深海蓝|Ocean Deep|深海藍|أزرق المحيط
暮色紫|Plum Twilight|暮色紫|أرجواني الغسق
午夜靛|Midnight Indigo|午夜靛|نيلي منتصف الليل
松林绿|Pine Forest|松林綠|أخضر الصنوبر
琥珀金|Amber Gold|琥珀金|كهرماني ذهبي
玫瑰夜|Rose Night|玫瑰夜|ورد الليل
冬季特效|Winter Effects|冬季特效|تأثيرات الشتاء
雪花飘落|Snowfall|雪花飄落|تساقط الثلوج
边缘结冰|Frost Edges|邊緣結冰|صقيع الحواف
顶部积雪|Snow Caps|頂部積雪|تراكم الثلوج
全部开启|Enable all|全部開啟|تفعيل الكل
全部关闭|Disable all|全部關閉|تعطيل الكل
功能视图|Views|功能檢視|الأقسام
多端与开源|Apps & Source|多端與開源|التطبيقات والمصدر
更新日志|Release notes|更新日誌|ملاحظات الإصدار
问题反馈|Feedback|問題回報|الإبلاغ عن مشكلة
本地分析 Apple 健康耳机记录 · 覆盖 1,776 款音频设备 · 支持 11 种语言|Local Apple Health headphone analytics · 1,776 audio devices · 11 languages|本機分析 Apple 健康耳機記錄 · 涵蓋 1,776 款音訊裝置 · 支援 11 種語言|تحليل محلي لسجلات سماعات Apple Health · ١٧٧٦ جهازًا · ١١ لغة
休息一分钟|Take a one-minute break|休息一分鐘|استرح لدقيقة
暂停|Pause|暫停|إيقاف مؤقت
继续|Resume|繼續|متابعة
重置|Reset|重設|إعادة ضبط
休息结束|Break complete|休息結束|انتهت الاستراحة
再休息一分钟|One more minute|再休息一分鐘|دقيقة أخرى
`.trim().split('\n').map((row) => {
  const [source, en, hant, ar] = row.split('|');
  return [source, { 'zh-CN': source, en, 'zh-TW': hant, ar }];
}));

export function translate(source, language = locale) {
  return messages.get(source)?.[language]
    ?? funMessages.get(source)?.[language]
    ?? extraMessages[language]?.[source]
    ?? (language.startsWith('zh') ? source : funMessages.get(source)?.en ?? messages.get(source)?.en ?? source);
}

export function t(source, parts = {}) {
  return translate(source).replace(/\{(\w+)\}/gu, (match, key) => parts[key] ?? match);
}

export function localizeStatus(node, source, parts) {
  node.textContent = t(source, parts);
  statusCopy.set(node, { source, parts });
  node.dataset.localizeStatus = '';
}

// 报告、日历和海报只使用固定的数字格式，按语言与格式复用实例。
const numberFormats = new Map();

export function formatNumber(value, options, language = locale) {
  const key = JSON.stringify([language, options]);
  if (!numberFormats.has(key)) numberFormats.set(key, new Intl.NumberFormat(language, options));
  return numberFormats.get(key).format(value);
}

export function formatDuration(seconds, language = locale) {
  const minutes = Math.floor((seconds || 0) / 60);
  if (!minutes && seconds > 0) return translate('不到 1 分钟', language);
  const unit = (value, unit) => formatNumber(value, { style: 'unit', unit }, language);
  if (minutes < 60) return unit(minutes, 'minute');
  const hours = unit(Math.floor(minutes / 60), 'hour');
  return minutes % 60 ? `${hours} ${unit(minutes % 60, 'minute')}` : hours;
}

const supportedLocale = (tag) => {
  if (/^zh(?:-|$)/iu.test(tag)) {
    return /(?:hant|tw|hk|mo)/iu.test(tag) ? 'zh-TW' : 'zh-CN';
  }
  const base = tag.toLowerCase().split('-')[0];
  if (base === 'pt') return 'pt-BR';
  return Object.hasOwn(languages, base) ? base : undefined;
};

function browserLocale() {
  return (navigator.languages ?? [navigator.language]).map(supportedLocale).find(Boolean) ?? 'en';
}

export function installLanguage() {
  const picker = document.getElementById('language-picker');
  const summary = picker.querySelector('summary');
  const panel = picker.querySelector('.language-options');
  const list = document.getElementById('language-list') ?? panel;
  const searchInput = document.getElementById('language-search');
  const emptyState = document.getElementById('language-empty');
  const bindings = [];
  // 只注册初始文档内的固定文案，导入数据和目录中的型号不会进入翻译词表。
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let node = walker.nextNode(); node; node = walker.nextNode()) {
    const source = node.data.trim();
    if (messages.has(source) || funMessages.has(source)) {
      const target = node;
      const original = node.data;
      bindings.push(() => { target.data = original.replace(source, t(source)); });
    }
  }
  for (const attribute of ['content', 'aria-label', 'title', 'placeholder']) {
    for (const node of document.querySelectorAll(`[${attribute}]`)) {
      const source = node.getAttribute(attribute);
      if (messages.has(source) || funMessages.has(source)) bindings.push(() => node.setAttribute(attribute, t(source)));
    }
  }
  const title = document.title;
  for (const [code, name] of Object.entries(languages)) {
    const choice = document.createElement('button');
    choice.type = 'button';
    choice.dataset.language = code;
    choice.dataset.searchTags = `${code} ${name} ${languageSearchAliases[code] ?? ''}`;
    choice.lang = code;
    const labelSpan = document.createElement('span');
    labelSpan.textContent = name;
    choice.append(labelSpan);
    list.append(choice);
  }
  const choices = [...list.querySelectorAll('button[data-language]')];
  let selectedLanguage = '';
  try {
    const saved = localStorage.getItem(localeKey);
    if (Object.hasOwn(languages, saved)) selectedLanguage = saved;
  } catch {
    // 隐私模式下仍可切换当前页面的语言。
  }

  function filterLanguages(rawQuery) {
    const q = (rawQuery ?? '').trim().toLowerCase();
    let visibleCount = 0;
    for (const choice of choices) {
      const hay = `${choice.textContent} ${choice.dataset.searchTags ?? ''}`.toLowerCase();
      const matched = !q || hay.includes(q);
      choice.hidden = !matched;
      if (matched) visibleCount += 1;
    }
    if (emptyState) emptyState.hidden = visibleCount > 0;
  }

  function apply() {
    locale = selectedLanguage || browserLocale();
    document.documentElement.lang = locale;
    document.documentElement.dir = locale === 'ar' ? 'rtl' : 'ltr';
    for (const choice of choices) {
      choice.setAttribute('aria-pressed', String(choice.dataset.language === selectedLanguage));
    }
    document.title = t(title);
    for (const update of bindings) update();
    const label = `${t('网页语言')} · ${languages[locale]}`;
    summary.setAttribute('aria-label', label);
    summary.title = label;
    for (const node of document.querySelectorAll('[data-localize-status]')) {
      const { source, parts } = statusCopy.get(node);
      node.textContent = t(source, parts);
    }
    window.dispatchEvent(new Event(localeEvent));
  }

  searchInput?.addEventListener('input', () => filterLanguages(searchInput.value));
  picker.addEventListener('toggle', () => {
    summary.setAttribute('aria-expanded', String(picker.open));
    if (picker.open && searchInput) {
      filterLanguages(searchInput.value);
      requestAnimationFrame(() => searchInput.focus({ preventScroll: true }));
    } else if (!picker.open && searchInput && searchInput.value) {
      searchInput.value = '';
      filterLanguages('');
    }
  });

  list.addEventListener('click', (event) => {
    const choice = event.target.closest('button[data-language]');
    if (!choice) return;
    selectedLanguage = choice.dataset.language;
    try {
      localStorage.setItem(localeKey, selectedLanguage);
    } catch {
      // 隐私模式下仍可切换当前页面的语言。
    }
    apply();
    picker.open = false;
    summary.focus();
  });

  picker.addEventListener('keydown', (event) => {
    const visibleChoices = choices.filter((item) => !item.hidden);
    const inSearch = event.target === searchInput;
    if (event.key === 'Escape' && picker.open) {
      event.preventDefault();
      if (inSearch && searchInput.value) {
        searchInput.value = '';
        filterLanguages('');
        return;
      }
      picker.open = false;
      summary.focus();
      return;
    }
    if (!visibleChoices.length) return;
    const index = visibleChoices.indexOf(event.target);
    const last = visibleChoices.length - 1;
    let next;
    switch (event.key) {
      case 'ArrowDown':
        next = inSearch ? 0 : (index + 1) % visibleChoices.length;
        break;
      case 'ArrowUp':
        next = inSearch ? last : (index <= 0 ? last : index - 1);
        break;
      case 'Home': if (!inSearch && index >= 0) next = 0; break;
      case 'End': if (!inSearch && index >= 0) next = last; break;
      default: return;
    }
    if (next === undefined) return;
    event.preventDefault();
    picker.open = true;
    visibleChoices[next].focus();
  });

  function closeOutside(event) {
    if (picker.open && !picker.contains(event.target)) picker.open = false;
  }
  document.addEventListener('pointerdown', closeOutside);
  document.addEventListener('focusin', closeOutside);
  window.addEventListener('languagechange', () => {
    if (!selectedLanguage) apply();
  });
  apply();
}
