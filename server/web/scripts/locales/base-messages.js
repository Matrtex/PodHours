// 每行依次为简体中文、英文、繁体中文和阿拉伯文。花括号中的名称对应运行时参数。
export const messages = new Map(`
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
异形屏与边距|Notch & Corner Insets|異形螢幕與邊距|حواف الشاشة والنتوء
自动|Auto|自動|تلقائي
手动|Manual|手動|يدوي
自动+微调|Auto + Tweak|自動+微調|تلقائي + تعديل
已启用系统自动安全区与 R 角避让|System safe area & corner avoidance active|已啟用系統自動安全區與圓角避讓|مناطق الأمان التلقائية وتجنّب الزوايا الدائرية مفعّلة
已关闭自动适配，仅应用手动设定的安全边距|Auto safe area off; using manual insets only|已關閉自動適配，僅套用手動設定的安全邊距|التكيّف التلقائي متوقف؛ تُطبَّق الهوامش اليدوية فقط
{source} · 已启用自适应安全区|{source} · Adaptive safe area active|{source} · 已啟用自適應安全區|{source} · منطقة الأمان التكيفية مفعّلة
{source} · 上 {top} / 下 {bottom} / 侧 {side} / R角 {corner} px|{source} · Top {top} / Bot {bottom} / Side {side} / Corner {corner} px|{source} · 上 {top} / 下 {bottom} / 側 {side} / 圓角 {corner} px|{source} · أعلى {top} / أسفل {bottom} / جانب {side} / زاوية {corner} px
自动适配刘海/挖孔/R角|Auto Notch / Cutout / Corner|自動適配劉海/挖孔/圓角|تكيّف تلقائي مع النتوء والثقب والزوايا
异形屏适配预设|Display edge presets|異形螢幕適配預設|إعدادات حواف الشاشة المسبقة
标准|Standard|標準|قياسي
挖孔加宽|Cutout Buffer|挖孔加寬|هامش الكاميرا
大 R 角 / 曲面|Deep Corners / Curved|大圓角 / 曲面|زوايا دائرية / منحنٍ
紧凑贴边|Compact Fit|緊湊貼邊|ملاءمة مضغوطة
顶部避让（刘海 / 挖孔）|Top Inset (Notch / Cutout)|頂部避讓（劉海 / 挖孔）|الهامش العلوي (النتوء / الثقب)
底部避让（手势条）|Bottom Inset (Gesture Bar)|底部避讓（手勢條）|الهامش السفلي (شريط الإيماءات)
左右避让（横屏挖孔 / 曲面）|Side Insets (Landscape / Curved)|左右避讓（橫向挖孔 / 曲面）|الهوامش الجانبية (أفقي / منحنٍ)
四角 R 角安全弧度|Corner Radius Avoidance|四角圓角安全弧度|تجنّب انحناء الزوايا الأربع
预览安全框|Preview Frame|預覽安全框|معاينة الإطار الآمن
恢复默认|Reset Default|恢復預設|إعادة الضبط
正在预览屏幕安全区边界|Previewing screen safe-area bounds|正在預覽螢幕安全區邊界|جاري معاينة حدود المنطقة الآمنة للشاشة
Android 安全区|Android Safe Area|Android 安全區|منطقة الأمان لـ Android
HarmonyOS 避让区|HarmonyOS Avoid Area|HarmonyOS 避讓區|منطقة التجنّب في HarmonyOS
macOS 全屏安全区|macOS Full-Screen Insets|macOS 全螢幕安全區|هوامش ملء الشاشة في macOS
安装轻应用|Install Lite App|安裝輕應用|تثبيت التطبيق الخفيف
请在 Safari 底部点「共享」按钮，选择「添加到主屏幕」即可像原生轻应用一样使用。|Tap Share at the bottom of Safari and choose "Add to Home Screen" to use PodHours like a native lite app.|請在 Safari 底部點「分享」按鈕，選擇「加入主畫面」即可像原生輕應用一樣使用。|اضغط على زر «مشاركة» أسفل Safari واختر «إضافة إلى الشاشة الرئيسية» لاستخدامه كتطبيق خفيف.
在线 · 服务器|Online · Server|線上 · 伺服器|متصل · الخادم
在线 · GitHub|Online · GitHub|線上 · GitHub|متصل · GitHub
离线内置|Offline bundled|離線內建|مضمّن دون اتصال
正在同步在线更新日志…|Syncing online release notes…|正在同步線上更新日誌…|جارٍ مزامنة سجل الإصدارات عبر الإنترنت…
检查更新|Check for Updates|檢查更新|التحقق من التحديثات
进入应用自动检查更新|Auto-check updates on launch|進入應用程式時自動檢查更新|التحقق التلقائي من التحديثات عند التشغيل
正在检查更新…|Checking for updates…|正在檢查更新…|جارٍ التحقق من التحديثات…
未能联网检查更新，请稍后重试。|Unable to check for updates right now. Please try again later.|未能連線檢查更新，請稍後再試。|تعذّر التحقق من التحديثات حاليًا، يرجى المحاولة لاحقًا.
发现新版本 v{latest}（当前 v{current}），可点击下方前往 GitHub Releases 下载。|Update v{latest} available (current v{current}). Open GitHub Releases below to download.|發現新版本 v{latest}（目前 v{current}），可點擊下方前往 GitHub Releases 下載。|يتوفر إصدار جديد v{latest} (الحالي v{current}). افتح GitHub Releases أدناه للتنزيل.
当前 v{current} 已是最新版本（{source}）。|You are up to date on v{current} ({source}).|目前 v{current} 已是最新版本（{source}）。|الإصدار الحالي v{current} هو الأحدث ({source}).
隐私声明|Privacy Policy|隱私聲明|سياسة الخصوصية
关闭隐私声明|Close privacy policy|關閉隱私聲明|إغلاق سياسة الخصوصية
核心承诺：原始健康数据绝不离开本机|Core Commitment: Raw Health Data Never Leaves Your Device|核心承諾：原始健康資料絕不離開本機|التزام أساسي: بيانات صحتك لا تغادر جهازك
无论是 Apple 健康还是华为/鸿蒙、三星、小米、OPPO、vivo、荣耀、Google 导出文件（ZIP / XML / JSON / CSV），全部在您当前设备的浏览器或本地沙箱内解析计算，原始健康文件与逐条佩戴记录绝不上传至任何服务器。|All exports from Apple Health, Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor, or Google (ZIP / XML / JSON / CSV) are parsed strictly inside your local browser or device sandbox—raw health files and session records are never uploaded.|無論是 Apple 健康或華為/鴻蒙、三星、小米、OPPO、vivo、榮耀、Google 匯出檔（ZIP / XML / JSON / CSV），皆於本機瀏覽器或沙箱解析計算，原始健康檔與逐筆紀錄絕不上傳伺服器。|تُحلَّل جميع ملفات الصحة المصدّرة (ZIP / XML / JSON / CSV) محليًا بالكامل داخل المتصفح أو الجهاز دون رفع أي ملفات خام أو جلسات استماع إلى أي خادم.
零账号、零广告、零追踪与端侧 AI|No Accounts, No Ads, No Trackers & On-Device AI|零帳號、零廣告、零追蹤與端側 AI|دون حسابات أو إعلانات أو تتبّع ومع ذكاء محلي
无需注册登录，未接入 Google Analytics、Plausible 或任何第三方广告/统计 SDK，也不使用跨站追踪 Cookie。端侧 AI 聆听解读仅调用您本机的 NPU / GPU / CPU 或本地模型完成推理，绝不外发统计数据。|No login required, no Google Analytics, Plausible, or third-party ad/analytics SDKs, and zero tracking cookies. On-device AI insights run locally on your NPU / GPU / CPU or local model without sending data to cloud LLMs.|無需註冊登入，未接入 Google Analytics、Plausible 或任何第三方廣告/統計 SDK，亦不使用跨站追蹤 Cookie。端側 AI 聆聽解讀僅呼叫本機 NPU / GPU / CPU 或本機模型離線推論，絕不外發資料。|لا يتطلب تسجيل دخول ولا يضم أدوات تتبّع أو إعلانات أو ملفات تعريف ارتباط للتتبّع. يعمل تحليل الذكاء الاصطناعي محليًا عبر NPU / GPU / CPU دون إرسال بياناتك للسحابة.
仅在主动触发时发生的可选联网|Optional Networking Only When Triggered|僅在主動觸發時發生的可選連線|اتصال اختياري فقط عند التفعيل اليدوي
① 公开排行榜：仅当您主动加入时上传自定义昵称、本地随机凭据与 UTC 周/月/年汇总分钟数（不含耳机型号与明细），可随时一键退出删除；② 更新日志与检查更新：仅只读拉取公开 GitHub Releases 版本信息（桌面/App 端可在更新窗口关闭启动自动检查）；③ 意见反馈：仅在您手动提交 GitHub Issue 时附带脱敏运行环境。|1) Leaderboard: opt-in only—submits nickname, local token, and aggregated UTC week/month/year minutes (no device names or logs); leave anytime to delete. 2) Changelog & Updates: read-only fetch of public GitHub Releases (desktop/app shells allow toggling auto-check on launch). 3) Feedback: sanitized runtime summary is included only when you manually submit a GitHub Issue.|① 公開排行榜：僅於主動加入時上傳自訂暱稱、本機隨機憑證與 UTC 週/月/年彙總分鐘數（不含耳機型號與明細），隨時可一鍵退出刪除；② 更新日誌與檢查更新：僅唯讀拉取公開 GitHub Releases 版本資訊（桌面/App 端可於更新視窗關閉啟動自動檢查）；③ 意見回饋：僅在手動提交 GitHub Issue 時附帶脫敏執行環境。|1) لوحة الصدارة: اختيارية تمامًا وترسل اللقب ومجموع الدقائق فقط ويمكن حذفها في أي وقت. 2) سجل الإصدارات والتحديثات: قراءة فقط لإصدارات GitHub العامة (يمكن إيقاف الفحص التلقائي في تطبيقات سطح المكتب/الهاتف). 3) الملاحظات: تُرسل فقط عند تقديم Issue يدويًا على GitHub.
系统权限与数据控制权|Permissions & Your Data Control|系統權限與資料控制權|الأذونات والتحكم في بياناتك
蓝牙/音频输出检测仅在前台识别设备与电量；应用锁 PIN 加盐哈希仅存于本机存储；您可随时点击「清除本次导入」或清空站点存储彻底删除全部本机数据。各项听力测验与 WHO 参考仅作日常护耳提示，不构成医疗诊断。|Bluetooth/audio output detection runs only in foreground; salted App Lock PIN hashes stay in local storage; click "Clear import" or clear site storage anytime to erase all local data. Listening checks and WHO budgets are for everyday ear-care reference only and not medical advice.|藍牙/音訊輸出偵測僅於前景辨識裝置與電量；應用程式鎖 PIN 加鹽雜湊僅存於本機儲存；隨時可點選「清除本次匯入」或清空網站資料徹底刪除。聽力測驗與 WHO 參考僅作護耳提醒，不構成醫療診斷。|فحص البلوتوث ومخرجات الصوت يعمل في الواجهة فقط، ورمز القفل يُحفظ محليًا. يمكنك مسح جميع البيانات المحلية في أي وقت. اختبارات السمع وميزانية WHO للإرشاد فقط وليست نصيحة طبية.
查看完整隐私声明|Read Full Privacy Policy|查看完整隱私聲明|قراءة سياسة الخصوصية الكاملة
AI 智能与对话式分析|AI Insights & Conversational Analysis|AI 智慧與對話式分析|التحليل الذكي والمحادثة بالذكاء الاصطناعي
自定义终结点：未启用|Custom endpoint: Off|自訂端點：未啟用|نقطة النهاية المخصّصة: متوقفة
云端已就绪 · {model}|Cloud ready · {model}|雲端已就緒 · {model}|السحابة جاهزة · {model}
本机自动择优（NPU → GPU → CPU）|On-device auto (NPU → GPU → CPU)|本機自動擇優（NPU → GPU → CPU）|تلقائي محلي (NPU → GPU → CPU)
云端自定义 AI 终结点|Custom Cloud AI Endpoint|雲端自訂 AI 端點|نقطة نهاية ذكاء اصطناعي مخصّصة
本机 NPU 优先|On-device NPU first|本機 NPU 優先|أولوية NPU المحلي
本机 GPU 优先|On-device GPU first|本機 GPU 優先|أولوية GPU المحلي
本机 CPU 省电|On-device CPU saver|本機 CPU 省電|وضع توفير CPU المحلي
自定义云端 AI|Custom Cloud AI|自訂雲端 AI|ذكاء سحابي مخصّص
生成 AI 解读|Generate AI Insights|產生 AI 解讀|توليد تحليل الذكاء الاصطناعي
默认仅在本机调用 NPU / GPU / CPU 离线推理。主动启用自定义云端 AI 终结点后，仅发送当前报告脱敏统计摘要至你指定的接口，绝不上传原始健康记录。|Runs offline on your local NPU / GPU / CPU by default. When you enable a custom cloud AI endpoint, only anonymized summary metrics are sent to your chosen endpoint—never raw health records.|預設僅在本機呼叫 NPU / GPU / CPU 離線推論。主動啟用自訂雲端 AI 端點後，僅傳送目前報告脫敏統計摘要至指定介面，絕不上傳原始健康紀錄。|يعمل محليًا عبر NPU / GPU / CPU افتراضيًا. عند تفعيل نقطة نهاية مخصّصة، تُرسل الملخصات المجهولة فقط دون أي سجلات صحية خام.
启用自定义云端 AI 终结点|Enable Custom Cloud AI Endpoint|啟用自訂雲端 AI 端點|تفعيل نقطة النهاية السحابية المخصّصة
API Key 仅保存在当前浏览器本机存储，可随时清除|API key is stored only in local browser storage and can be cleared anytime|API Key 僅儲存在目前瀏覽器本機儲存，可隨時清除|يُحفظ مفتاح API محليًا في المتصفح ويمكن مسحه في أي وقت
快捷预设常见终结点（也可点选「完全自定义」手动填写）|Quick endpoint presets (or click "Custom" to enter manually)|快捷預設常見端點（亦可點選「完全自訂」手動填寫）|إعدادات مسبقة سريعة (أو اختر «مخصّص بالكامل»)
完全自定义|Custom|完全自訂|مخصّص بالكامل
AI 接口协议|AI API Protocol|AI 介面協定|بروتوكول واجهة AI
模型名称 / 部署名|Model / Deployment Name|模型名稱 / 部署名|اسم النموذج / النشر
自定义终结点 URL（支持 Base URL 或完整接口路径）|Custom Endpoint URL (Base URL or full path)|自訂端點 URL（支援 Base URL 或完整路徑）|عنوان نقطة النهاية المخصّصة (Base URL أو المسار الكامل)
API Key（本地 Ollama / 无鉴权网关可留空）|API Key (optional for local Ollama or open gateways)|API Key（本機 Ollama / 無驗證閘道可留空）|مفتاح API (اختياري لبوابات Ollama المحلية)
保存终结点配置|Save Endpoint|儲存端點設定|حفظ الإعدادات
测试连接|Test Connection|測試連線|اختبار الاتصال
清除配置与密钥|Clear Config & Key|清除設定與金鑰|مسح الإعدادات والمفتاح
对话式聆听分析|Conversational Listening Analysis|對話式聆聽分析|تحليل استماع تفاعلي بالمحادثة
云端 AI（需先配置终结点）|Cloud AI (configure endpoint first)|雲端 AI（需先設定端點）|ذكاء سحابي (أعدّ نقطة النهاية أولًا)
云端 AI（{model}）|Cloud AI ({model})|雲端 AI（{model}）|ذكاء سحابي ({model})
本机离线问答|On-Device Offline Q&A|本機離線問答|أسئلة وأجوبة محلية دون إنترنت
清空对话|Clear Chat|清空對話|مسح المحادثة
停止|Stop|停止|إيقاف
发送|Send|傳送|إرسال
复制|Copy|複製|نسخ
已复制|Copied|已複製|تم النسخ
围绕这份聆听报告继续提问，例如：我的听力安全吗？给我一份护耳计划…|Ask anything about this listening report, e.g. Is my hearing safe? Give me an ear-care plan…|圍繞這份聆聽報告繼續提問，例如：我的聽力安全嗎？給我一份護耳計畫…|اسأل أي شيء حول تقرير الاستماع، مثل: هل سمعي آمن؟
我的听力负荷安全吗？|Is my hearing load safe?|我的聽力負荷安全嗎？|هل حمل السمع لديّ آمن؟
如何改善夜间听歌习惯？|How can I improve late-night listening?|如何改善夜間聽歌習慣？|كيف أحسّن عادات الاستماع الليلي؟
主力耳机佩戴是否过久？|Am I wearing my main headphones too long?|主力耳機佩戴是否過久？|هل أرتدي سماعاتي الرئيسية لفترة طويلة؟
给我一份护耳行动建议|Give me an actionable ear-care plan|給我一份護耳行動建議|أعطني خطة عملية للعناية بالسمع
正在连接自定义云端 AI 终结点分析…|Connecting to custom cloud AI endpoint…|正在連線自訂雲端 AI 端點分析…|جارٍ الاتصال بنقطة النهاية السحابية…
推理后端：{engine} · 耗时 {ms} ms · 自定义云端终结点（仅发送汇总统计）|Engine: {engine} · {ms} ms · Custom cloud endpoint (summary metrics only)|推論後端：{engine} · 耗時 {ms} ms · 自訂雲端端點（僅傳送彙總統計）|المحرك: {engine} · {ms} مللي ثانية · نقطة نهاية مخصّصة (ملخصات فقط)
云端 AI · {model} · {ms} ms|Cloud AI · {model} · {ms} ms|雲端 AI · {model} · {ms} ms|ذكاء سحابي · {model} · {ms} مللي ثانية
已填入 {name} 预设，请补充 API Key 后保存或测试连接。|Loaded {name} preset. Enter your API key, then save or test.|已填入 {name} 預設，請補充 API Key 後儲存或測試連線。|تم تطبيق إعداد {name}. أدخل مفتاح API ثم احفظ أو اختبر.
已切换为自定义模式：请自选协议并输入任意自定义终结点地址与模型名称。|Switched to custom mode: choose any protocol and enter your endpoint URL and model.|已切換為自訂模式：請自選協定並輸入任意自訂端點位址與模型名稱。|تم التبديل للوضع المخصّص: اختر البروتوكول وأدخل العنوان والنموذج.
已保存自定义终结点，现在可使用云端智能分析与对话式分析。|Custom endpoint saved. Cloud insights and chat are now ready.|已儲存自訂端點，現在可使用雲端智慧分析與對話式分析。|تم حفظ نقطة النهاية المخصّصة وجاهزة الآن للتحليل والمحادثة.
配置已保存（需勾选启用并填写有效 URL 与模型名后生效）。|Saved (enable and provide a valid URL & model to activate).|設定已儲存（需勾選啟用並填寫有效 URL 與模型名後生效）。|تم الحفظ (فعّل الخيار وأدخل عنوانًا ونموذجًا صالحين).
正在测试自定义终结点连接…|Testing custom endpoint connection…|正在測試自訂端點連線…|جارٍ اختبار الاتصال بنقطة النهاية…
连接成功 · {model} · 耗时 {ms} ms|Connected · {model} · {ms} ms|連線成功 · {model} · 耗時 {ms} ms|تم الاتصال · {model} · {ms} مللي ثانية
连接测试失败|Connection test failed|連線測試失敗|فشل اختبار الاتصال
已清除自定义终结点与 API Key。|Cleared custom endpoint and API key.|已清除自訂端點與 API Key。|تم مسح نقطة النهاية ومفتاح API.
正在思考…|Thinking…|正在思考…|جارٍ التفكير…
已停止生成|Generation stopped|已停止產生|تم إيقاف التوليد
对话请求失败，请检查云端终结点配置。|Chat request failed. Check your endpoint configuration.|對話請求失敗，請檢查雲端端點設定。|فشل طلب المحادثة. تحقّق من إعدادات نقطة النهاية.
请输入有效的 HTTPS 终结点地址（或本机 http://127.0.0.1 地址）。|Enter a valid HTTPS endpoint URL (or local http://127.0.0.1).|請輸入有效的 HTTPS 端點位址（或本機 http://127.0.0.1 位址）。|أدخل عنوان HTTPS صالحًا (أو http://127.0.0.1 محلي).
请先填写云端 AI 模型名称。|Please enter a cloud AI model name first.|請先填寫雲端 AI 模型名稱。|يرجى إدخال اسم النموذج أولًا.
云端 AI 请求失败，请检查终结点与网络。|Cloud AI request failed. Check your endpoint and network.|雲端 AI 請求失敗，請檢查端點與網路。|فشل طلب الذكاء السحابي. تحقّق من الاتصال ونقطة النهاية.
云端 AI 返回了空内容，请检查模型名称与接口协议。|Cloud AI returned an empty response. Check your model and protocol.|雲端 AI 回傳了空內容，請檢查模型名稱與介面協定。|أعاد الذكاء السحابي ردًا فارغًا. تحقّق من النموذج والبروتوكول.
无法连接自定义终结点（请检查地址、网络或目标服务是否允许浏览器 CORS 跨域）。|Unable to reach custom endpoint (check URL, network, or browser CORS policy).|無法連線自訂端點（請檢查位址、網路或目標服務是否允許瀏覽器 CORS 跨域）。|تعذّر الوصول لنقطة النهاية (تحقّق من العنوان أو الشبكة أو سياسة CORS).
终结点返回了非 JSON 响应，请检查 URL 是否正确。|Endpoint returned non-JSON data. Please check the URL.|端點回傳了非 JSON 回應，請檢查 URL 是否正確。|أعادت نقطة النهاية استجابة غير صالحة (ليست JSON).
通义千问|Qwen (DashScope)|通義千問|Qwen (DashScope)
智谱 GLM|Zhipu GLM|智譜 GLM|Zhipu GLM
硅基流动|SiliconFlow|矽基流動|SiliconFlow
火山方舟 · 豆包|Volcengine Ark (Doubao)|火山方舟 · 豆包|Volcengine Doubao
腾讯混元|Tencent Hunyuan|騰訊混元|Tencent Hunyuan
Ollama (原生)|Ollama (Native)|Ollama (原生)|Ollama (أصلي)
LM Studio (本机)|LM Studio (Local)|LM Studio (本機)|LM Studio (محلي)
液态玻璃通透度|Liquid Glass Opacity|液態玻璃通透度|شفافية الزجاج السائل
液态玻璃通透预设|Liquid glass opacity presets|液態玻璃通透預設|إعدادات مسبقة لشفافية الزجاج السائل
凝实|Frosted|凝實|كثيف
均衡|Balanced|均衡|متوازن
通透|Crystal|通透|شفاف
通透程度|Opacity level|通透程度|مستوى الشفافية
向左凝实护眼 · 向右晶莹通透|Left: solid & eye-friendly · Right: crystal clear|向左凝實護眼 · 向右晶瑩通透|يسار: أكثر صلابة · يمين: أكثر شفافية
下载安装包|Download Installer|下載安裝檔|تنزيل حزمة التثبيت
下载新版本|Download Update|下載新版本|تنزيل التحديث
正在探测 GitHub 直连…|Checking direct GitHub download…|正在偵測 GitHub 直連…|جارٍ فحص التنزيل المباشر من GitHub…
已开始直连 GitHub 下载安装包|Started direct GitHub installer download|已開始直連 GitHub 下載安裝檔|بدأ التنزيل المباشر لحزمة التثبيت من GitHub
未能直连 GitHub 下载，已跳转 Release 页面|Direct GitHub download unavailable, opened Release page|未能直連 GitHub 下載，已跳轉 Release 頁面|تعذّر التنزيل المباشر، تم فتح صفحة الإصدارات
发现新版本 v{latest}（当前 v{current}），可点击上方「下载新版本」自动直连下载或前往 Release。|New version v{latest} available (current v{current}). Click "Download Update" above for direct download or Release page.|發現新版本 v{latest}（目前 v{current}），可點擊上方「下載新版本」自動直連下載或前往 Release。|يتوفر إصدار جديد v{latest} (الحالي v{current}). انقر على «تنزيل التحديث» أعلاه للتنزيل المباشر أو فتح صفحة الإصدارات.
下载|Downloads|下載|التنزيلات
下载中心|Download Center|下載中心|مركز التنزيلات
PodHours / PodsStats 下载中心|PodHours / PodsStats Download Center|PodHours / PodsStats 下載中心|مركز تنزيلات PodHours / PodsStats
全端原生开源免费（仅限非商用），原始健康数据绝不离开本机。优先探测 GitHub 直连下载，不可达时自动跳转 Release 页面。|Free & open-source native apps across platforms (non-commercial only). Health data never leaves your device. Probes direct GitHub downloads first with automatic Release fallback.|全端原生開源免費（僅限非商用），原始健康資料絕不離開本機。優先偵測 GitHub 直連下載，無法直連時自動跳轉 Release 頁面。|تطبيقات أصلية ومجانية ومفتوحة المصدر عبر المنصات (للاستخدام غير التجاري فقط). لا تغادر بياناتك الصحية جهازك مطلقًا.
更多更新日志 ›|More Changelog ›|更多更新日誌 ›|المزيد من سجل التحديثات ›
全部 Releases|All Releases|全部 Releases|كافة الإصدارات
下载 Android 版（原生 64 位 & 32 位）|Download Android (Native 64-bit & 32-bit)|下載 Android 版（原生 64 位元 & 32 位元）|تنزيل Android (دعم أصلي 64 و32 بت)
下载 64 位安装包 (arm64-v8a)|Download 64-bit APK (arm64-v8a)|下載 64 位元安裝檔 (arm64-v8a)|تنزيل حزمة 64 بت (arm64-v8a)
下载 32 位安装包 (armeabi-v7a)|Download 32-bit APK (armeabi-v7a)|下載 32 位元安裝檔 (armeabi-v7a)|تنزيل حزمة 32 بت (armeabi-v7a)
下载 64 位安装包|Download 64-bit APK|下載 64 位元安裝檔|تنزيل حزمة 64 بت
下载 32 位安装包|Download 32-bit APK|下載 32 位元安裝檔|تنزيل حزمة 32 بت
下载通用全架构版|Download Universal APK|下載通用全架構版|تنزيل النسخة الشاملة
下载通用全架构版 (32 / 64 位)|Download Universal APK (32 / 64-bit)|下載通用全架構版 (32 / 64 位元)|تنزيل النسخة الشاملة (32 / 64 بت)
下载 Lite 轻应用版|Download Lite App APK|下載 Lite 輕應用版|تنزيل نسخة Lite الخفيفة
GitHub 开源仓库|GitHub Source Repository|GitHub 開源倉庫|مستودع GitHub المصدري
GitHub Releases 发行版|GitHub Releases|GitHub Releases 發行版|إصدارات GitHub Releases
GitHub Wiki 使用手册|GitHub Wiki Guide|GitHub Wiki 使用手冊|دليل GitHub Wiki
问题反馈与讨论|Issues & Feedback|問題回饋與討論|المشكلات والملاحظات
前往 GitHub ↗|Open on GitHub ↗|前往 GitHub ↗|افتح على GitHub ↗
扫描二维码下载|Scan QR to Download|掃描 QR Code 下載|امسح الرمز للتنزيل
当前设备|Current Device|目前裝置|الجهاز الحالي
已自动匹配当前设备|Matched Your Device|已自動配對目前裝置|تمت مطابقة جهازك الحالي
下载当前平台客户端|Download App for Your Device|下載對應平台用戶端|تنزيل التطبيق لجهازك
全部平台与 GitHub ›|All Platforms & GitHub ›|全部平台與 GitHub ›|كافة المنصات و GitHub ›
查看全平台客户端|View All Clients|檢視全平台用戶端|عرض كافة الإصدارات
Windows 64 位|Windows 64-bit|Windows 64 位元|Windows 64 بت
Windows 32 位|Windows 32-bit|Windows 32 位元|Windows 32 بت
Android 64 位|Android 64-bit|Android 64 位元|Android 64 بت
Android 32 位|Android 32-bit|Android 32 位元|Android 32 بت
PodHours Windows 桌面版（支持 64 位 & 32 位）|PodHours Desktop for Windows (64-bit & 32-bit)|PodHours Windows 桌面版（支援 64 位元 & 32 位元）|PodHours لنظام Windows (64 و32 بت)
下载 64 位安装包 (x64 .exe)|Download 64-bit Installer (.exe)|下載 64 位元安裝檔 (x64 .exe)|تنزيل مثبّت 64 بت (.exe)
下载 64 位便携版 (x64 .exe)|Download 64-bit Portable (.exe)|下載 64 位元免安裝版 (x64 .exe)|تنزيل النسخة المحمولة 64 بت (.exe)
下载 32 位安装包 (x86 .exe)|Download 32-bit Installer (.exe)|下載 32 位元安裝檔 (x86 .exe)|تنزيل مثبّت 32 بت (.exe)
下载 32 位便携版 (x86 .exe)|Download 32-bit Portable (.exe)|下載 32 位元免安裝版 (x86 .exe)|تنزيل النسخة المحمولة 32 بت (.exe)
榜单后端服务暂未就绪（请确认 API 域名反代已指向 PodHours 服务）。|Leaderboard backend unavailable (ensure your API subdomain proxies to PodHours server).|榜單後端服務尚未就緒（請確認 API 網域反向代理已指向 PodHours 服務）。|خادم لوحة الصدارة غير متصل حاليًا (تأكّد من توجيه نطاق API إلى خادم PodHours).
复制海报|Copy Poster|複製海報|نسخ الملصق
直接分享到平台|Share Directly to Platforms|直接分享到平台|مشاركة مباشرة إلى المنصات
复制配文|Copy Caption|複製配文|نسخ النص
分享海报到社交平台|Share poster to social platforms|分享海報到社群平台|مشاركة الملصق على المنصات الاجتماعية
微信 / 朋友圈|WeChat / Moments|微信 / 朋友圈|WeChat / Moments
小红书|RedNote (Xiaohongshu)|小紅書|RedNote
微博|Weibo|微博|Weibo
QQ / 空间|QQ / QZone|QQ / 空間|QQ / QZone
抖音|Douyin / TikTok|抖音|Douyin
高清海报已复制到剪贴板，可直接粘贴到任意应用。|HD poster copied to clipboard — paste it in any app.|高清海報已複製到剪貼簿，可直接貼上至任意應用。|تم نسخ الملصق عالي الدقة إلى الحافظة، يمكنك لصقه في أي تطبيق.
当前浏览器不支持复制图片，请点击下载图片。|Image clipboard is unavailable here. Please download the image.|目前瀏覽器不支援複製圖片，請改為下載圖片。|نسخ الصور غير مدعوم في هذا المتصفح، يرجى تنزيل الصورة.
分享配文已复制到剪贴板。|Caption copied to clipboard.|分享配文已複製到剪貼簿。|تم نسخ نص المشاركة إلى الحافظة.
复制配文失败，请手动分享。|Failed to copy caption.|複製配文失敗，請手動分享。|تعذّر نسخ النص.
已呼起系统分享，请选择对应平台发送高清海报。|System share sheet opened — choose your target app.|已開啟系統分享，請選擇目標平台發送高清海報。|تم فتح نافذة مشاركة النظام، اختر المنصة المطلوبة.
系统分享暂不可用，可以下载图片或直接选择下方平台。|System share is unavailable. Download or choose a platform below.|系統分享暫不可用，請下載圖片或選擇下方平台。|مشاركة النظام غير متاحة، نزّل الصورة أو اختر منصة أدناه.
iPod touch (iOS 15+)|iPod touch (iOS 15+)|iPod touch (iOS 15+)|iPod touch (iOS 15+)
PodsStats iOS / iPadOS / iPod touch 原生版|PodsStats for iOS, iPadOS & iPod touch|PodsStats iOS / iPadOS / iPod touch 原生版|PodsStats لنظام iOS و iPadOS و iPod touch
基于 SwiftUI 与 HealthKit 构建的 Apple 生态原生客户端，支持 iPhone / iPhone Duo / iPad 全屏自适应，另提供 iPod touch（iOS 15+ · 4 英寸小屏与 3.5mm 有线耳机）独立轻量安装包。|Native SwiftUI & HealthKit app for iPhone, iPhone Duo, and fullscreen iPad, plus a dedicated lightweight iOS 15+ build for iPod touch (4-inch display & 3.5mm headphone jack).|基於 SwiftUI 與 HealthKit 打造的 Apple 原生用戶端，完整支援 iPhone / iPhone Duo / iPad 全螢幕自適應，並提供 iPod touch（iOS 15+）獨立輕量安裝包。|تطبيق SwiftUI أصلي لأجهزة iPhone و iPhone Duo و iPad بملء الشاشة، بالإضافة إلى إصدار خفيف مخصّص لـ iPod touch (iOS 15+).
适用系统：iOS / iPadOS 16.0+ · iPod touch 专版支持 iOS 15.0+|Requires iOS / iPadOS 16.0+ · iPod touch edition supports iOS 15.0+|適用系統：iOS / iPadOS 16.0+ · iPod touch 專版支援 iOS 15.0+|يتطلب iOS / iPadOS 16.0+ · نسخة iPod touch تدعم iOS 15.0+
下载 iOS / iPadOS IPA (arm64)|Download iOS / iPadOS IPA (arm64)|下載 iOS / iPadOS IPA (arm64)|تنزيل حزمة iOS / iPadOS (arm64)
AdHoc 安装包 · 支持 iPhone / iPhone Duo / iPad|Ad-hoc IPA · iPhone / iPhone Duo / iPad|AdHoc 安裝包 · 支援 iPhone / iPhone Duo / iPad|حزمة AdHoc لأجهزة iPhone و iPhone Duo و iPad
下载 iPod touch 专版 (iOS 15+ .ipa)|Download iPod touch Edition (iOS 15+ .ipa)|下載 iPod touch 專版 (iOS 15+ .ipa)|تنزيل إصدار iPod touch (iOS 15+)
适配 iPod touch 第 7 代 4 英寸小屏与 3.5mm 有线耳机|Optimized for 4-inch iPod touch (7th gen) & 3.5mm wired headphones|適配 iPod touch 第 7 代 4 吋小螢幕與 3.5mm 有線耳機|مخصّص لشاشة iPod touch مقاس 4 بوصات ومنفذ 3.5mm
PodHours Android 原生版（支持 64 位 & 32 位）|PodHours Native for Android (64-bit & 32-bit)|PodHours Android 原生版（支援 64 位元 & 32 位元）|PodHours الأصلي لنظام Android (64 و32 بت)
适合主流智能手机设备 · 体积更精简|Recommended for modern smartphones · Compact APK|適合主流智慧型手機裝置 · 體積更精簡|موصى به للهواتف الحديثة · حجم أخف
适合较早面世的 32 位 Android 设备|Compatible with legacy 32-bit Android devices|適合較早推出的 32 位元 Android 裝置|متوافق مع أجهزة Android الأقدم (32 بت)
包含 arm64-v8a / armeabi-v7a / x86 / x86_64 全指令集|Includes arm64-v8a, armeabi-v7a, x86 & x86_64 ABIs|包含 arm64-v8a / armeabi-v7a / x86 / x86_64 全指令集|يشمل كافة المعماريات (arm64-v8a / armeabi-v7a / x86 / x86_64)
Android Lite 极简纯原生版|Android Lite Minimal Native Edition|Android Lite 極簡純原生版|إصدار Android Lite الخفيف الأصلي
Lite 64 位版 (arm64-v8a)|Lite 64-bit (arm64-v8a)|Lite 64 位元版 (arm64-v8a)|إصدار Lite 64 بت (arm64-v8a)
Lite 32 位版 (armeabi-v7a)|Lite 32-bit (armeabi-v7a)|Lite 32 位元版 (armeabi-v7a)|إصدار Lite 32 بت (armeabi-v7a)
轻量化纯原生 · 零三方库|Ultra-lightweight pure native · Zero third-party SDKs|輕量化純原生 · 零第三方程式庫|أصلي فائق الخفة · بدون مكتبات خارجية
适配 32 位旧设备|Optimized for older 32-bit devices|適配 32 位元舊裝置|مخصّص لأجهزة 32 بت الأقدم
更多包体（AAB / 校验码）|More Packages (AAB / Checksums)|更多安裝檔（AAB / 校驗碼）|المزيد من الحزم (AAB / التحقق)
Google Play App Bundle 完整双架构分发|Dual-ABI Google Play App Bundle on Releases|Google Play App Bundle 完整雙架構分發|حزمة Google Play App Bundle ثنائية المعمارية
校验文件完整性|Verify package checksums|校驗檔案完整性|التحقق من سلامة الملفات
`.trim().split('\n').map((row) => {
  const [source, en, hant, ar] = row.split('|');
  return [source, { 'zh-CN': source, en, 'zh-TW': hant, ar }];
}));
