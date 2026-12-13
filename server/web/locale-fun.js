// 新增功能模块的统一多语言词表（含 简体中文 / English / 繁體中文 / العربية；其他语言未命中时自动优雅回退至英文）
const rows = `
没有健康包？试试示例报告|No health file yet? Try sample report|沒有健康檔案？試試範例報告|لا تملك ملفًا؟ جرّب تقريرًا تجريبيًا
正在载入示例报告…|Loading sample listening report…|正在載入範例報告…|جارٍ تحميل التقرير التجريبي…
当前正在浏览内置示例报告（模拟 180 天记录，不参与公开榜单）。|Viewing built-in sample report (simulated 180 days; excluded from public rankings).|目前正在瀏覽內建範例報告（模擬 180 天記錄，不參與公開榜單）。|أنت تستعرض الآن تقريرًا تجريبيًا مدمجًا (محاكاة ١٨٠ يومًا، غير مشمول بلوحة الصدارة).
示例数据|Sample data|範例資料|بيانات تجريبية
聆听时光机|Listening time machine|聆聽時光機|آلة زمن الاستماع
将累计聆听分钟数换算成直观的生活刻度|Convert total listening minutes into relatable milestones|將累計聆聽分鐘數換算為直觀的生活尺度|حوّل دقائق الاستماع إلى محطات ممتعة من الواقع
张完整黑胶专辑|full vinyl albums|張完整黑膠專輯|ألبوم فينيل كامل
按每张 45 分钟换算|Based on 45 min per album|依每張 45 分鐘換算|بحساب ٤٥ دقيقة لكل ألبوم
趟北京飞纽约航程|Beijing–New York flights|趟北京飛紐約航程|رحلة طيران من بكين إلى نيويورك
按单程 14 小时飞行估算|Based on a 14h flight|依單程 14 小時飛行估算|بحساب رحلة تستغرق ١٤ ساعة
遍《指环王》三部曲|LOTR trilogy marathons|遍《魔戒》三部曲|مرّة من ثلاثية سيد الخواتم
按加长版 11.4 小时计|Based on 11.4h extended cut|依加長版 11.4 小時計算|بحساب ١١.٤ ساعة للنسخة الموسّعة
轮 AirPods 满电续航|AirPods full charge cycles|輪 AirPods 滿電續航|دورة شحن كاملة لـ AirPods
约合耗电 {value} 度|Approx. {value} kWh used|約合耗電 {value} 度|نحو {value} ك.و.س من الكهرباء
场现场音乐会|live concerts|場現場音樂會|حفل موسيقي حي
按标准 90 分钟一场计|Based on 90 min per concert|依標準 90 分鐘一場計算|بحساب ٩٠ دقيقة لكل حفل
昼夜不眠连播天数|non-stop listening days|晝夜不眠連播天數|أيام استماع متواصلة
全天候沉浸折算|Continuous 24h equivalent|全天候沉浸折算|المكافئ للتشغيل ٢٤ ساعة يوميًا
累计听了 {albums} 张专辑，相当于绕飞跨洋航线 {flights} 趟|Played {albums} albums — equal to {flights} transoceanic flights|累計聽了 {albums} 張專輯，相當於繞飛跨洋航線 {flights} 趟|استمعت إلى {albums} ألبومًا — ما يعادل {flights} رحلة عابرة للمحيط
已循环约 {albums} 张黑胶专辑 · 解锁 {count} 枚聆听勋章|~{albums} vinyl albums spun · {count} listening badges unlocked|已循環約 {albums} 張黑膠專輯 · 解鎖 {count} 枚聆聽勳章|نحو {albums} ألبوم فينيل · فُتحت {count} شارة استماع
聆听成就勋章|Listening badges|聆聽成就勳章|شارات الاستماع
已解锁 {unlocked} / {total} 枚|{unlocked} / {total} unlocked|已解鎖 {unlocked} / {total} 枚|مفتوح {unlocked} من {total}
全部徽章|All|全部徽章|الكل
已解锁|Unlocked|已解鎖|مفتوحة
待解锁|Locked|待解鎖|غير مفتوحة
当前筛选下没有徽章。|No badges match this filter.|目前篩選下沒有徽章。|لا توجد شارات تطابق عامل التصفية.
已达成|Achieved|已達成|تم الإنجاز
差一点|Almost there|差一點|على وشك
已完成|Done|已完成|مكتمل
待体验|To try|待體驗|للتجربة
氛围满格|Winter active|氛圍滿格|الأجواء مفعّلة
去配色开启|Enable in theme|去配色開啟|فعّلها من المظهر
深夜电台主|Night radio host|深夜電台主|مضيف الإذاعة الليلية
在 22:00 至凌晨 05:00 累计聆听达到 10 小时|Listen for 10+ hours between 22:00 and 05:00|在 22:00 至凌晨 05:00 累計聆聽達到 10 小時|الاستماع ١٠ ساعات فأكثر بين ٢٢:٠٠ و٠٥:٠٠
护耳卫士|Hearing guardian|護耳衛士|حامي السمع
平均音量低于 72 dB 且 ≥80 dB 高音量占比不到 5%|Keep average volume below 72 dB with <5% high-volume exposure|平均音量低於 72 dB 且 ≥80 dB 高音量佔比不到 5%|متوسط أقل من 72 dB ونسبة ≥80 dB أقل من 5%
多修玩家|Multi-rig listener|多修玩家|متعدد السماعات
报告中至少累计使用 3 款不同的耳机或音频设备|Use at least 3 different audio devices in your report|報告中至少累計使用 3 款不同的耳機或音訊裝置|استخدام ٣ أجهزة صوتية مختلفة على الأقل في تقريرك
全勤听友|Streak champion|全勤聽友|بطل المواظبة
最长连续打卡聆听达到 14 天及以上|Reach a listening streak of 14+ days|最長連續打卡聆聽達到 14 天及以上|الوصول إلى سلسلة استماع لمدة ١٤ يومًا فأكثر
百小时俱乐部|100-hour club|百小時俱樂部|نادي الـ ١٠٠ ساعة
累计有效聆听时长突破 100 小时|Reach 100+ total listening hours|累計有效聆聽時長突破 100 小時|تجاوز ١٠٠ ساعة استماع إجمالًا
千小时殿堂|1,000-hour hall|千小時殿堂|قاعة الألف ساعة
累计有效聆听时长突破 1,000 小时|Reach 1,000+ total listening hours|累計有效聆聽時長突破 1,000 小時|تجاوز ١٠٠٠ ساعة استماع إجمالًا
马拉松听众|Marathon listener|馬拉松聽眾|مستمع الماراثون
单次连续佩戴聆听最长达到 3 小时|Complete a single session lasting 3+ hours|單次連續配戴聆聽最長達到 3 小時|إكمال جلسة متواصلة لمدة ٣ ساعات فأكثر
周末发烧友|Weekend audiophile|週末發燒友|عاشق عطلة نهاية الأسبوع
周末日均聆听时长比工作日高出 15% 以上|Weekend daily average is 15%+ higher than weekdays|週末日均聆聽時長比工作日高出 15% 以上|متوسط عطلة نهاية الأسبوع أعلى بنسبة ١٥٪+ من أيام العمل
清晨醒耳派|Morning riser|清晨醒耳派|مستمع الصباح الباكر
在早间 06:00 至 09:00 累计聆听达到 5 小时|Listen for 5+ hours between 06:00 and 09:00|在早間 06:00 至 09:00 累計聆聽達到 5 小時|الاستماع ٥ ساعات فأكثر بين ٠٦:٠٠ و٠٩:٠٠
澎湃声浪|High energy|澎湃聲浪|طاقة صوتية عالية
累计 ≥80 dB 高音量播放达到 5 小时（记得适时降音量哦）|5+ hours at ≥80 dB (remember to take quiet breaks)|累計 ≥80 dB 高音量播放達到 5 小時（記得適時降音量喔）|٥ ساعات فأكثر عند ≥80 dB (تذكّر خفض الصوت أحيانًا)
设备管家|Gear caretaker|裝置管家|راعي السماعات
在耳机工具完成一次除尘护理打卡或听音实验|Complete a cleaning log or listening lab session|在耳機工具完成一次除塵保養打卡或聽音實驗|إكمال سجل تنظيف أو تجربة في مختبر الصوت
冬夜暖耳|Winter warmer|冬夜暖耳|دفء ليالي الشتاء
开启任意冬日氛围特效并细读你的聆听报告|View your listening report with winter effects turned on|開啟任意冬日氛圍特效並細讀你的聆聽報告|استعراض التقرير مع تفعيل تأثيرات الشتاء
双耳机对决台|Headphone PK arena|雙耳機對決台|حلبة مقارنة السماعات
对调两副耳机|Swap headphones|對調兩副耳機|تبديل السماعتين
对比耳机一|Headphone A|對比耳機一|السماعة الأولى
对比耳机二|Headphone B|對比耳機二|السماعة الثانية
累计时长|Total time|累計時長|المدة الإجمالية
单次最长|Longest session|單次最長|أطول جلسة
深夜偏好|Late-night share|深夜偏好|نسبة الليل المتأخر
主力担当：{main} · 护耳优等生：{safe}|Workhorse: {main} · Ear-friendly winner: {safe}|主力擔當：{main} · 護耳優等生：{safe}|الأساسية: {main} · الألطف للأذن: {safe}
综合主力优胜：{main}|Overall winner: {main}|綜合主力優勝：{main}|الفائزة إجمالًا: {main}
这两副耳机在当前时间范围内均无记录。|No records for either device in this date range.|這兩副耳機在目前時間範圍內均無記錄。|لا توجد سجلات لأي من السماعتين في هذا النطاق.
至少需要 2 副耳机才有对比数据|At least 2 devices needed|至少需要 2 副耳機才有對比資料|يلزم جهازان على الأقل للمقارنة
当前报告仅有单副耳机记录，试着用「体验示例报告」对比多副耳机吧！|Only one device appears in this report. Try the sample report to compare multiple headphones!|目前報告僅有單副耳機記錄，試著用「體驗範例報告」對比多副耳機吧！|يحتوي هذا التقرير على جهاز واحد فقط. جرّب التقرير التجريبي لمقارنة عدة سماعات!
冬日霜雪|Winter Frost|冬日霜雪|صقيع الشتاء
点阵霓虹|Dot Matrix Neon|點陣霓虹|نيون نقطي
苹果液态玻璃|Liquid Glass|蘋果液態玻璃|الزجاج السائل
黑胶唱片机|Vinyl Record|黑膠唱片機|أسطوانة فينيل
附带勋章与时光机金句|Include badge & milestone quote|附帶勳章與時光機金句|تضمين الشارة واقتباس آلة الزمن
听力极限|Hearing span|聽力極限|مدى الترددات
空间声场|360° spatial|空間音場|المجال المكاني
冬日音景|Soundscapes|冬日音景|أصوات الشتاء
高频听力极限与听觉年龄测验|High-frequency limit & hearing age test|高頻聽力極限與聽覺年齡測驗|اختبار حد الترددات العالية والعمر السمعي
纯音频率覆盖 6 kHz 至 20 kHz，请在安静环境中调低设备音量后测试。结果仅供日常参考，非医疗诊断。|Covers 6 kHz–20 kHz in a gentle pure tone. Keep volume low; for casual reference only, not medical advice.|純音頻率涵蓋 6 kHz 至 20 kHz，請在安靜環境調低音量測試。結果僅供日常參考，非醫療診斷。|يغطي ٦ إلى ٢٠ كيلوهرتز بنغمة خفيفة. اخفض الصوت؛ للمرجعية الترفيهية فقط وليس تشخيصًا طبيًا.
我已佩戴耳机并将系统音量调至舒适低档|I’ve put on headphones at a comfortable low volume|我已戴上耳機並將系統音量調至舒適低檔|ارتديت السماعات وخفضت مستوى الصوت لمستوى مريح
开始自动扫频|Start auto sweep|開始自動掃頻|بدء المسح التلقائي
我听不到了 · 定格频率|Can’t hear it · Lock|聽不到了 · 定格頻率|لم أعد أسمع · تثبيت
正在播放参考纯音…|Playing reference tone…|正在播放參考純音…|جارٍ تشغيل نغمة مرجعية…
高频缓步爬升中，刚听不见时点「定格频率」…|Sweeping upward — tap Lock the moment it fades out…|高頻緩步爬升中，剛聽不見時點「定格頻率」…|يرتفع التردد تدريجيًا — اضغط تثبيت فور اختفائه…
本次定格极限：{freq} Hz · {tier}|Locked limit: {freq} Hz · {tier}|本次定格極限：{freq} Hz · {tier}|الحد المثبّت: {freq} هرتز · {tier}
约 18–24 岁敏捷听觉（高频保留极佳）|Around age 18–24 range (very sharp upper treble)|約 18–24 歲敏捷聽覺（高頻保留極佳）|نحو الفئة ١٨–٢٤ عامًا (حساسية عالية للترددات)
约 25–34 岁均衡听觉（日常频段充沛）|Around age 25–34 range (balanced hearing)|約 25–34 歲均衡聽覺（日常頻段充沛）|نحو الفئة ٢٥–٣٤ عامًا (سمع متوازن)
约 35–49 岁沉稳听觉（高频温和衰减）|Around age 35–49 range (gentle upper roll-off)|約 35–49 歲沉穩聽覺（高頻溫和衰減）|نحو الفئة ٣٥–٤٩ عامًا (انخفاض طبيعي خفيف)
约 50+ 岁或受耳机频响上限影响（可换用有线/高解析耳机复测）|50+ range or driver roll-off (try wired studio headphones too)|約 50+ 歲或受耳機頻響上限影響（可換用有線/高解析耳機複測）|٥٠+ أو متأثر بمدى استجابة السماعة
360° 空间声场盲测雷达|360° spatial blind test|360° 空間音場盲測雷達|اختبار الصوت المكاني ٣٦٠°
通过双耳 HRTF 空间化在 8 个方位敲响轻铃，测试你的立体声声场与左右定位准确度。|Uses binaural HRTF cues across 8 directions to test stereo imaging and left/right orientation.|透過雙耳 HRTF 空間化在 8 個方位敲響輕鈴，測試立體聲聲場與左右定位準確度。|يستخدم HRTF عبر ٨ اتجاهات لاختبار التموضع المكاني والتوازن بين الأذنين.
开始盲测|Start blind test|開始盲測|بدء الاختبار
重听当前方位|Replay cue|重聽目前方位|إعادة تشغيل الإشارة
重新开始|Restart|重新開始|إعادة البدء
再来一局|Play again|再來一局|العب مجددًا
第 {round}/{total} 轮：请聆听铃声并点击圆盘方位|Round {round}/{total}: listen and tap the matching direction|第 {round}/{total} 輪：請聆聽鈴聲並點選圓盤方位|الجولة {round}/{total}: استمع واختر الاتجاه على القرص
精准命中：{dir}！|Direct hit: {dir}!|精準命中：{dir}！|إصابة دقيقة: {dir}!
实际方向是：{dir}|Actual direction: {dir}|實際方向是：{dir}|الاتجاه الفعلي: {dir}
5 轮定位完成：命中 {hits}/{total}（准确率 {pct}%）|Completed 5 rounds: {hits}/{total} accurate ({pct}%)|5 輪定位完成：命中 {hits}/{total}（準確率 {pct}%）|اكتملت ٥ جولات: {hits}/{total} دقة ({pct}%)
空间声场定位表现优异！|Sharp spatial imaging!|空間音場定位表現優異！|أداء ممتاز في تحديد الاتجاه المكاني!
提示：若总是左右不分，请检查是否开启了单声道音频或戴反耳塞。|Tip: if left/right felt flipped, check mono audio settings or ear orientation.|提示：若總是左右不分，請檢查是否開啟了單聲道音訊或戴反耳塞。|تلميح: إذا تداخل اليمين واليسار، تحقّق من إعدادات الصوت الأحادي أو جهة السماعتين.
正前|Front|正前|الأمام
右前|Front-R|右前|أمام-يمين
正右|Right|正右|يمين
右后|Back-R|右後|خلف-يمين
正后|Back|正後|الخلف
左后|Back-L|左後|خلف-يسار
正左|Left|正左|يسار
左前|Front-L|左前|أمام-يسار
专注白噪音 & 冬日音景混音台|Focus soundscapes & winter mixer|專注白噪音 & 冬日音景混音台|مازج الضوضاء البيضاء وأصوات الشتاء
纯浏览器 Web Audio 实时物理合成，无需下载大型音频；适合配戴耳机专注或助眠。|Synthesized live via Web Audio with zero audio downloads — great for focus or winding down.|純瀏覽器 Web Audio 即時物理合成，無需下載大型音訊；適合配戴耳機專注或助眠。|يُركّب حيًا عبر Web Audio دون تحميل أي ملفات — مثالي للتركيز أو الاسترخاء.
冬夜寒风|Winter wind|冬夜寒風|رياح الشتاء
玻璃窗雨滴|Window rain|玻璃窗雨滴|مطر النافذة
壁炉木柴|Hearth fire|壁爐木柴|نار المدفأة
夜间列车|Night train|夜間列車|قطار ليلي
舒缓粉噪|Pink noise|舒緩粉噪|ضوضاء وردية
冬夜壁炉|Winter hearth|冬夜壁爐|مدفأة الشتاء
雨窗专注|Rainy focus|雨窗專注|تركيز المطر
不限时|Continuous|不限時|مستمر
15 分钟专注|15 min focus|15 分鐘專注|١٥ دقيقة تركيز
25 分钟番茄|25 min Pomodoro|25 分鐘番茄鐘|٢٥ دقيقة بومودورو
45 分钟深度|45 min deep work|45 分鐘深度|٤٥ دقيقة عميق
播放冬日音景|Play soundscape|播放冬日音景|تشغيل الأجواء
停止音景播放|Stop soundscape|停止音景播放|إيقاف الأجواء
纯本地 Web Audio 实时合成中，不消耗网络流量。|Synthesized locally via Web Audio — zero network traffic.|純本機 Web Audio 即時合成中，不消耗網路流量。|يُركّب محليًا عبر Web Audio دون استهلاك للبيانات.
音景已暂停。|Soundscape stopped.|音景已暫停。|توقّفت الأجواء الصوتية.
专注倒计时结束，音景已柔和淡出。|Focus timer finished — soundscape faded out smoothly.|專注倒數結束，音景已柔和淡出。|انتهى مؤقت التركيز وتلاشت الأصوات بسلاسة.
WHO 每日安全聆听预算|WHO daily safe listening budget|WHO 每日安全聆聽預算|ميزانية الاستماع الآمن اليومية (WHO)
日常估算音量|Estimated listening level|日常估算音量|مستوى الصوت المقدّر
今日建议上限|Daily safe limit|今日建議上限|الحد اليومي الموصى به
每周上限|Weekly limit|每週上限|الحد الأسبوعي
全天（24 小时内无风险）|All day (low risk)|全天（24 小時內無風險）|طوال اليوم (خطر منخفض)
基本无上限|Virtually unlimited|基本無上限|غير محدود عمليًا
{value} 小时|{value} h|{value} 小時|{value} ساعة
{value} 分钟|{value} min|{value} 分鐘|{value} دقيقة
{value} 小时/周|{value} h/wk|{value} 小時/週|{value} ساعة/أسبوع
温柔舒缓的护耳响度，长期听也很轻松。|Gentle ear-friendly level for comfortable long sessions.|溫柔舒緩的護耳響度，長期聽也很輕鬆。|مستوى لطيف ومريح للأذن لجلسات طويلة.
日常适中音量，配合降噪耳机可在嘈杂环境把音量进一步降回 70 dB 以下。|Moderate level. With ANC in noisy places, you can nudge volume below 70 dB.|日常適中音量，配合降噪耳機可在嘈雜環境將音量進一步降回 70 dB 以下。|مستوى معتدل. يساعد عزل الضوضاء على خفضه لما دون 70 dB في الأماكن الصاخبة.
接近或达到 WHO 警戒线（类似喧闹地铁），记得控制累计时长。|Near WHO caution threshold (like a noisy subway); keep an eye on total duration.|接近或達到 WHO 警戒線（類似喧鬧地鐵），記得控制累計時長。|قريب من حد التحذير لدى WHO (مثل مترو صاخب)؛ راقب مدة الاستماع.
高强度声压预警！建议立即调小音量并缩短佩戴时长。|High sound pressure warning — turn down volume and shorten session time.|高強度聲壓預警！建議立即調小音量並縮短配戴時長。|تحذير ضغط صوتي مرتفع! يُنصح بخفض الصوت وتقليل المدة فورًا.
只看耳机柜|My cabinet|只看耳機櫃|خزانتي فقط
🎲 今天戴哪副|🎲 Pick for me|🎲 今天戴哪副|🎲 اختر لي اليوم
耳机柜还没有归档设备，点开任意型号即可设置|Your cabinet is empty — open any device to tag or add notes|耳機櫃還沒有歸檔裝置，點開任意型號即可設定|خزانتك فارغة — افتح أي جهاز لتصنيفه أو إضافة ملاحظة
我的耳机柜|My headphone cabinet|我的耳機櫃|خزانة سماعاتي
私人听感手记（仅存当前浏览器）|Personal notes (saved in this browser only)|私人聽感手記（僅存目前瀏覽器）|ملاحظات شخصية (تحفظ في هذا المتصفح فقط)
未归档|Unfiled|未歸檔|غير مصنّف
正在服役|In rotation|正在服役|قيد الاستخدام
吃灰收藏|Shelf / Archive|吃灰收藏|في الحفظ
梦想清单|Wishlist|夢想清單|قائمة الأمنيات
＋ 加入对比|＋ Compare|＋ 加入對比|＋ قارن
已加入对比|In comparison|已加入對比|في المقارنة
加入对比|Add to comparison|加入對比|أضف للمقارنة
移出对比|Remove from comparison|移出對比|إزالة من المقارنة
开始横评 ({count}/3)|Compare ({count}/3)|開始橫評 ({count}/3)|مقارنة ({count}/3)
清空|Clear|清空|مسح
多设备参数横评|Side-by-side spec comparison|多裝置參數橫評|مقارنة المواصفات جنبًا إلى جنب
关闭对比|Close comparison|關閉對比|إغلاق المقارنة
今天戴哪副 · 抽签机|What to wear today · Roulette|今天戴哪副 · 抽籤機|ماذا أرتدي اليوم · القرعة
关闭抽签机|Close roulette|關閉抽籤機|إغلاق القرعة
挑选范围|Pool|挑選範圍|نطاق الاختيار
全图库设备|All catalog models|全圖庫裝置|كل الأجهزة
仅收藏与耳机柜|Favorites & cabinet|僅收藏與耳機櫃|المفضلة والخزانة
使用场景|Scene|使用場景|السيناريو
全部场景|Any scene|全部場景|أي سيناريو
通勤降噪|Commute & ANC|通勤降噪|التنقل والعزل
专注办公|Deep focus|專注辦公|التركيز والعمل
运动健身|Workout & outdoor|運動健身|الرياضة والخارج
睡前轻听|Bedtime chill|睡前輕聽|قبل النوم
客厅 Hi-Fi|Living room Hi-Fi|客廳 Hi-Fi|هاي فاي المنزل
准备就绪|Ready to roll|準備就緒|جاهز للقرعة
选好范围与场景，转动抽签选一副今日佩戴的设备|Pick a pool and scene, then spin to choose today’s pair|選好範圍與場景，轉動抽籤選一副今日配戴的裝置|اختر النطاق والسيناريو ثم أدر القرعة لاختيار سماعة اليوم
开始抽签|Spin now|開始抽籤|أدر القرعة
查看详情|View details|檢視詳情|عرض التفاصيل
极简省电（停动效）|Minimal / Power saver|極簡省電（停動效）|وضع توفير الطاقة
波浪曲线|Wave|波浪曲線|منحنى موجي
柱图|Bars|柱圖|أعمدة
WHO 暴露负荷|WHO exposure load|WHO 暴露負荷|حمل التعرض (WHO)
本周或当前周期暴露负荷偏高，建议适度降低音量。|Exposure load is elevated this period — consider nudging the volume down.|本週或目前週期暴露負荷偏高，建議適度降低音量。|حمل التعرض مرتفع في هذه الفترة — يُنصح بخفض مستوى الصوت قليلًا.
基于 WHO 模型的平均声暴露负荷处于安全范围。|Estimated acoustic exposure is within WHO safe listening range.|基於 WHO 模型的平均聲暴露負荷處於安全範圍。|التعرض الصوتي المقدّر ضمن النطاق الآمن وفق نموذج WHO.
黄金时段：{start}–{end}（占比 {share}%）|Peak hour: {start}–{end} ({share}%)|黃金時段：{start}–{end}（佔比 {share}%）|ساعة الذروة: {start}–{end} ({share}%)
系统诊断与性能日志|System diagnostics & logs|系統診斷與效能日誌|تشخيص النظام والسجلات
诊断日志|Diagnostics|診斷日誌|سجل التشخيص
关闭诊断|Close diagnostics|關閉診斷|إغلاق التشخيص
运行模式|Render mode|執行模式|وضع العرض
省电极简模式|Minimal power saver|省電極簡模式|توفير الطاقة
液态玻璃标准|Liquid Glass standard|液態玻璃標準|الزجاج السائل القياسي
最近分析耗时|Last analysis time|最近分析耗時|وقت آخر تحليل
LocalStorage 占用|LocalStorage usage|LocalStorage 佔用|استخدام LocalStorage
日志条数|Log entries|日誌條數|عدد السجلات
暂无诊断日志。|No diagnostic logs yet.|暫無診斷日誌。|لا توجد سجلات تشخيص بعد.
复制诊断日志|Copy logs|複製診斷日誌|نسخ السجل
已复制诊断文本|Copied!|已複製診斷文字|تم النسخ!
复制受限，请直接导出 .log|Clipboard blocked — export .log instead|複製受限，請直接匯出 .log|الحافظة محظورة — صدّر ملف .log
导出 .log|Export .log|匯出 .log|تصدير .log
清空日志|Clear logs|清空日誌|مسح السجل
许可与声明|Licenses & Notices|許可與聲明|التراخيص والإشعارات
开源许可与免责声明|Open-Source Licenses & Disclaimers|開源許可與免責聲明|التراخيص وإخلاء المسؤولية
关闭许可声明|Close licenses|關閉許可聲明|إغلاق التراخيص
查看完整许可证全文|View full license notices|檢視完整許可證全文|عرض نص التراخيص الكامل
MIT 协议原文|MIT License|MIT 協議原文|نص رخصة MIT
`.trim().split('\n');

export const funMessages = new Map(
  rows.map((row) => {
    const [source, en, hant, ar] = row.split('|');
    return [source, { 'zh-CN': source, en, 'zh-TW': hant, ar }];
  }),
);
