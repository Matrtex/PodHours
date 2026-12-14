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
非商业协议全文|Non-Commercial License|非商業協議原文|نص الرخصة غير التجارية
PodHours · Non-Commercial Only|PodHours · Non-Commercial Only|PodHours · 僅限非商業用途|PodHours · غير تجاري فقط
反馈此问题|Report this issue|回報此問題|الإبلاغ عن هذه المشكلة
意见反馈|Feedback|意見反饋|إرسال ملاحظات
关闭意见反馈|Close feedback|關閉意見反饋|إغلاق الملاحظات
当前运行环境|Current environment|目前執行環境|البيئة الحالية
反馈类型|Category|反饋類型|نوع الملاحظة
问题报错 (Bug)|Bug report|問題回報 (Bug)|الإبلاغ عن خطأ (Bug)
功能建议|Feature request|功能建議|اقتراح ميزة
设备型号缺失 / 识别错误|Missing or misidentified device|裝置型號缺失／辨識錯誤|جهاز مفقود أو غير معرّف
界面与体验优化|UI & UX polish|介面與體驗優化|تحسين الواجهة والتجربة
问题标题|Title|問題標題|عنوان الملاحظة
一句话概括遇到的问题或建议|Brief summary of the issue or idea|以一句話簡述遇到的問題或建議|ملخّص مختصر للمشكلة أو الاقتراح
详细描述|Details|詳細描述|التفاصيل
描述复现步骤、现象或想添加的耳机型号；请勿附带原始健康导出包或参榜凭据。|Describe steps to reproduce, symptoms, or the headphone model you want added. Do not include raw Apple Health archives or leaderboard tokens.|描述重現步驟、現象或想新增的耳機型號；請勿附上原始健康匯出檔或榜單憑據。|صف خطوات إعادة إنتاج المشكلة أو الطراز الذي تود إضافته. لا تُرفق أرشيف Apple Health الأصلي أو رموز لوحة الصدارة.
附带匿名诊断摘要（不含健康记录或个人隐私）|Include anonymized diagnostic summary (no health or personal data)|附上匿名診斷摘要（不含健康紀錄或個人隱私）|إرفاق ملخّص تشخيصي مجهول الهوية (دون بيانات صحية أو شخصية)
浏览已有 Issue|Browse existing issues|瀏覽現有 Issue|تصفّح البلاغات الحالية
复制反馈模板|Copy template|複製反饋範本|نسخ النموذج
前往 GitHub 提 Issue|Open GitHub Issue|前往 GitHub 提交 Issue|فتح Issue على GitHub
已复制反馈内容|Feedback copied!|已複製反饋內容|تم نسخ الملاحظات!
复制受限，可直接点击右侧按钮前往 GitHub 填写|Clipboard blocked — click the GitHub button to prefill instead|複製受限，可直接點擊右側按鈕前往 GitHub 填寫|الحافظة مقيدة — اضغط زر GitHub لفتح النموذج معبّأً مسبقًا
在浏览器中本地分析 Apple 健康耳机聆听记录。|Analyze Apple Health headphone listening data locally in your browser.|在瀏覽器中本機分析 Apple 健康耳機聆聽紀錄。|حلّل سجلات الاستماع عبر سماعات الرأس من Apple Health محليًا في متصفحك.
PodHours 耳机聆听报告|PodHours Headphone Listening Report|PodHours 耳機聆聽報告|تقرير الاستماع عبر السماعات من PodHours
开始横评 (0/3)|Compare (0/3)|開始橫評 (0/3)|مقارنة (0/3)
打开「健康」App，轻点右上角个人头像|Open the Health app and tap your profile avatar in the top right|打開「健康」App，輕點右上角個人頭像|افتح تطبيق «صحتي» واضغط على صورتك الشخصية أعلى اليسار
在「健康数据」或底部菜单进入导出页面|Scroll down inside your profile to find the export option|在「健康資料」或底部選單進入匯出頁面|انتقل لأسفل داخل ملفك الشخصي للوصول إلى خيار التصدير
轻点「导出所有健康数据」并确认|Tap “Export All Health Data” and confirm|輕點「輸出所有健康資料」並確認|اضغط على «تصدير كافة البيانات الصحية» وأكّد العملية
iPhone 会在数十秒内把健康档案打包成压缩文件|Your iPhone packs the records into a ZIP archive within seconds|iPhone 會在數十秒內把健康檔案打包成壓縮檔|سيقوم iPhone بتجميع بياناتك في ملف ZIP خلال ثوانٍ
存到「文件」，回到这里选取或拖入|Save to Files, then return here to select or drop the archive|存到「檔案」，回到這裡選取或拖入|احفظ الملف في «الملفات»، ثم ارجع هنا لاختياره أو سحبه
建议优先保存到「我的 iPhone」本地目录，避免 iCloud 尚未下载完整|Saving locally to “On My iPhone” avoids waiting for iCloud sync|建議優先儲存到「我的 iPhone」本機目錄，避免 iCloud 尚未下載完整|يُفضّل الحفظ محليًا في «على الـ iPhone» لتجنّب انتظار مزامنة iCloud
常见问题与隐私边界|FAQ & Privacy Boundaries|常見問題與隱私邊界|الأسئلة الشائعة وحدود الخصوصية
为什么我的耳机没有出现？|Why don’t all my headphones appear?|為什麼我的耳機沒有出現？|لماذا لم تظهر جميع سماعاتي؟
「健康」只记录 iPhone 估算的耳机播放音量，AirPods、Beats 以及部分兼容苹果音频暴露测量的蓝牙/有线设备才会有记录。可在 iPhone 的「健康 → 浏览 → 听觉 → 耳机音频音量」确认是否有数据。|Apple Health only logs headphone audio levels estimated by iPhone—typically AirPods, Beats, and supported Bluetooth/wired audio devices. Check Health → Browse → Hearing → Headphone Audio Levels on your iPhone.|「健康」只會紀錄 iPhone 估算的耳機播放音量，僅支援 AirPods、Beats 與部分相容藍牙／有線裝置。可在 iPhone「健康 → 瀏覽 → 聽覺 → 耳機音量」確認是否有紀錄。|يسجّل تطبيق «صحتي» مستويات صوت السماعات المقدّرة عبر iPhone مثل AirPods وBeats وبعض السماعات المتوافقة. تحقّق من صحة → تصفّح → السمع → مستويات صوت سماعات الرأس.
导出文件很大，浏览器会卡吗？|Will a huge health export freeze my browser?|匯出檔很大，瀏覽器會卡頓嗎？|هل يسبّب ملف التصدير الكبير بطءًا في المتصفح؟
不会一次性读进内存，而是通过 Web Worker 在后台流式边解压边扫描，几百 MB 到数 GB 的导出包都能稳健解析；手机上处理特大文件约需 1～2 分钟，请保持页面留在前台即可。|Files are streamed inside a background Web Worker instead of loading fully into memory, smoothly handling archives from hundreds of MB up to several GB. Large exports on mobile take ~1–2 minutes—just keep the tab open.|不會一次全部讀進記憶體，而是透過 Web Worker 在背景串流解壓與掃描，數百 MB 至數 GB 的檔案都能穩定解析；手機處理超大檔案約需 1～2 分鐘，保持頁面於前景即可。|يُعالج الملف بالبث التدريجي عبر Web Worker في الخلفية دون تحميله كاملًا في الذاكرة، ويمكنه معالجة ملفات تصل إلى عدة غيغابايت بسلاسة.
同时使用多副耳机或切换设备怎么计时？|How are overlapping sessions across multiple headphones counted?|同時使用多副耳機或切換裝置如何計時？|كيف تُحتسب الجلسات المتداخلة بين عدة سماعات؟
全部耳机总报告会自动合并重叠的聆听区间，同一段时间只计一次；按具体设备型号筛选时，仅汇总该设备关联的会话和平均声级。|The overall report automatically merges overlapping time intervals so minutes aren’t double-counted. Filtering by a specific headphone totals only sessions and levels recorded for that device.|全部耳機總報告會自動合併重疊的聆聽區間，同一時段僅計算一次；篩選特定裝置時則僅統計該型號關聯的紀錄與平均音量。|يدمج التقرير العام الفترات المتداخلة تلقائيًا لعدم تكرار الدقائق، وعند التصفية بسماعة محددة تُحسب جلساتها ومستواها فقط.
数据安全吗？参与公开排行榜会分享什么？|Is my data safe? What gets shared on the public leaderboard?|資料安全嗎？參與公開排行榜會分享什麼？|هل بياناتي آمنة؟ وما الذي يُشارك في لوحة الصدارة؟
原始健康 ZIP / XML 仅在当前浏览器沙箱解析，文件本身绝不会发送给服务器。只有当你主动点击「加入排行榜」时，才提交自定义昵称及当前 UTC 周、月、年的实测总分钟数用于计算排名，其余健康记录与耳机名称均留在本地。|Your raw ZIP or XML archive never leaves your browser sandbox. Only when you explicitly join the leaderboard are your chosen nickname and UTC weekly/monthly/yearly totals uploaded—all health logs and headphone models stay local.|原始健康 ZIP / XML 僅於目前瀏覽器沙盒內解析，檔案絕不傳送至伺服器。僅在您主動點擊「加入排行榜」時，才會上傳自訂暱稱及當期 UTC 週、月、年總分鐘數，其餘健康紀錄與耳機名稱皆留在本機。|لا يغادر أرشيفك متصفحك أبدًا. عند تأكيد الانضمام إلى لوحة الصدارة فقط، يُرفع لقبك ومجموع الدقائق الأسبوعي والشهري والسنوي حسب توقيت UTC، بينما تبقى كل السجلات والأجهزة محليًا.
设备目录的图片和硬件参数从哪来？|Where do the device photos and specs come from?|裝置目錄的圖片與硬體規格從何而來？|من أين تأتي صور الأجهزة ومواصفاتها؟
收录 1,777 款耳机、音箱、车载及听音外设与 53 张透明参考图；产品介绍及规格优先采自原厂商公开技术页面并标注「官方资料」，其余条目结合公开行业规范「综合整理」。|The catalog covers 1,777 headphones, speakers, car audio, and listening devices with 53 transparent cutout images. Descriptions and specs prioritize official manufacturer pages (“Official specs”), with remaining entries summarized from public specs.|收錄 1,777 款耳機、喇叭、車載及音訊裝置與 53 張透明參考圖；介紹與規格優先採自原廠公開技術頁面並標註「官方資料」，其餘條目依公開規範「綜合整理」。|يغطي الدليل ١٬٧٧٧ جهازًا صوتيًا مع ٥٣ صورة شفافة؛ تعتمد المواصفات أولًا على الصفحات الرسمية («بيانات رسمية»)، ويُلخّص الباقي من المعايير العامة («ملخّص مُنسّق»).
趋势图表样式|Trend chart style|趨勢圖表樣式|نمط مخطط الاتجاه
24 小时聆听雷达分布|24-hour listening radar|24 小時聆聽雷達分佈|رادار الاستماع على مدار ٢٤ ساعة
勋章筛选|Badge filter|勳章篩選|تصفية الشارات
当前纯音频率|Current pure-tone frequency|目前純音頻率|التردد الحالي للنغمة
纯音频率|Pure-tone frequency|純音頻率|تردد النغمة النقية
360° 声场方位选择|360° soundstage azimuth selector|360° 音場方位選擇|اختيار اتجاه الصوت المكاني 360°
专注倒计时|Focus countdown timer|專注倒數計時|مؤقت التركيز
本地分析 Apple 健康耳机记录 · 覆盖 1,777 款音频设备 · 支持 11 种语言|Local Apple Health headphone analytics · 1,777 audio devices · 11 languages|本機分析 Apple 健康耳機記錄 · 涵蓋 1,777 款音訊裝置 · 支援 11 種語言|تحليل محلي لسجلات Apple Health · ١٬٧٧٧ جهازًا صوتيًا · ١١ لغة
法律声明与隐私提醒|Legal notices & privacy summary|法律聲明與隱私提醒|الإشعارات القانونية وملخص الخصوصية
PodHours 不隶属于 Apple。AirPods、Apple Watch 为 Apple Inc. 的商标，部分产品外观参考图源自原厂商公开资料。|PodHours is not affiliated with Apple. AirPods and Apple Watch are trademarks of Apple Inc.; select product reference visuals derive from public manufacturer materials.|PodHours 不隸屬於 Apple。AirPods、Apple Watch 為 Apple Inc. 的商標，部分產品外觀參考圖源自原廠公開資料。|PodHours غير تابع لشركة Apple. تعد AirPods وApple Watch علامتين تجاريتين لشركة Apple Inc.، وبعض الصور المرجعية مستمدة من مواد الشركات المصنّعة.
健康数据在本机解析，原始文件不上传；只有主动参与公开排行时，才上传昵称与周期汇总时长用来计算名次。当前站点未接入第三方跟踪统计（如 Plausible / Google Analytics 4），亦不使用追踪 Cookie。|Health data is parsed locally and raw files are never uploaded. Only when opting into public rankings are your nickname and period minutes sent. This site uses no third-party analytics (e.g., Plausible or GA4) and sets no tracking cookies.|健康資料於本機解析，原始檔案不上傳；僅在主動參與公開排行時，才會上傳暱稱與週期彙總時長用於計算名次。本站未接入第三方追蹤統計，亦不使用追蹤 Cookie。|تُعالج البيانات محليًا ولا تُرفع الملفات أبدًا. يُرسل اللقب وإجمالي الدقائق فقط عند المشاركة الطوعية في الترتيب، دون أي تحليلات طرف ثالث أو ملفات تعريف تتبع.
项目许可协议（Non-Commercial · 禁止商用）|Project License (Non-Commercial Only)|專案授權協議（Non-Commercial · 禁止任何商用）|ترخيص المشروع (غير تجاري فقط)
PodHours / PodsStats 原创重构及扩展部分受非商业使用协议约束（Copyright © 2026 Matrtex），严禁任何形式的直接或间接商业用途、收费分发、广告变现、商业 SaaS 服务或闭源整合，仅限个人学习、研究与非营利自用。本项目基于 erdong97/podhours-local 持续重构；内置或打包的第三方开源组件保留其原始版权与许可条款。|Original contributions and cross-platform extensions in PodHours / PodsStats are licensed strictly for personal, research, and non-commercial use (Copyright © 2026 Matrtex). Any form of commercial use, paid distribution, ads/IAP, commercial SaaS, or proprietary bundling is strictly prohibited. Built atop erdong97/podhours-local; bundled third-party components retain their respective licenses.|PodHours / PodsStats 原創重構與擴展部分依非商業使用協議發布（Copyright © 2026 Matrtex），嚴禁任何形式的直接或間接商業用途、付費分發、廣告變現、商業 SaaS 託管或閉源整合，僅供個人學習與非營利自用；本專案基於 erdong97/podhours-local 持續重構，內建第三方開源元件保留各自原始授權條款。|المساهمات الأصلية والتطويرات في PodHours / PodsStats مرخّصة للاستخدام الشخصي والتعليمي وغير التجاري فقط (Copyright © 2026 Matrtex). يُحظر تمامًا أي استخدام تجاري بأي شكل من الأشكال، أو التوزيع المدفوع أو الإعلانات أو SaaS التجاري؛ مع بقاء تراخيص المكوّنات مفتوحة المصدر المدمجة.
第三方开源组件许可|Third-Party Open-Source Licenses|第三方開源元件授權|تراخيص المكوّنات مفتوحة المصدر
设备商标与实物图来源说明|Device Trademarks & Product Visuals|裝置商標與實物圖來源說明|العلامات التجارية وصور الأجهزة
PodHours 不隶属于 Apple Inc.。AirPods、Apple Watch 等属于 Apple Inc. 的注册商标，部分设备外观图参照 Apple 等原厂商公开外观资料与工作室透底制作；目录收录 1,777 款产品与 53 张透明参考图，仅用于本地兼容识别，不代表官方合作或联名。具体参数请以原厂商官方页面为准。|PodHours is not affiliated with Apple Inc. Trademarks such as AirPods and Apple Watch belong to Apple Inc. Reference visuals are prepared from public manufacturer designs across 1,777 listed models and 53 cutouts solely for local device identification; consult official spec sheets for exact figures.|PodHours 不隸屬於 Apple Inc.。AirPods、Apple Watch 等屬於 Apple Inc. 註冊商標，部分外觀圖參照原廠公開資料與去背製作；目錄收錄 1,777 款產品與 53 張透明參考圖，僅供本機識別使用，確切規格請以原廠官網為準。|PodHours غير تابع لـ Apple Inc. تبقى العلامات التجارية لأصحابها وتُستخدم الصور المرجعية ضمن 1,777 طرازًا و53 صورة مقصوصة للتعرف المحلي فقط دون شراكة رسمية.
隐私边界、排行榜与非医疗声明|Privacy, Rankings & Non-Medical Notice|隱私邊界、排行榜與非醫療聲明|الخصوصية والترتيب وإخلاء المسؤولية الطبية
健康导出记录仅在本机浏览器内解析，文件绝不上传服务器；只有主动参与排行榜时，才提交昵称与聚合分钟数用于计算名次。当前站点未接入 Google Analytics 4、Plausible 等第三方访问统计，也不使用跟踪 Cookie。WHO 安全预算与声场/扫频测验仅供参考，不构成医疗诊断或临床建议。|Health exports are parsed purely inside your browser sandbox; rankings transmit only nickname and period totals upon confirmation. No analytics or tracking cookies are used. WHO budgets and hearing/spatial checks are informational only and not medical advice.|健康匯出紀錄僅於本機瀏覽器內解析，檔案絕不上傳；僅主動參榜時才送出暱稱與彙總分鐘數。本站不使用第三方統計或追蹤 Cookie。WHO 安全預算與聽力測試僅供參考，不構成醫療診斷。|تُحلل ملفات الصحة محليًا ولا تغادر المتصفح، ولا تُستخدم ملفات تتبع أو تحليلات خارجية. اختبارات الصوت وميزانية WHO إرشادية ولا تُعد استشارة طبية.
报告内容分组|Report sections|報告內容分組|أقسام التقرير
概览|Overview|概覽|نظرة عامة
习惯|Habits|習慣|العادات
趣味|Insights|趣味|إحصاءات ممتعة
设备对比|Compare|設備對比|المقارنة
正在对比分析两副耳机数据…|Comparing selected headphones…|正在對比分析兩副耳機資料…|جارٍ مقارنة السماعتين المحددتين…
关闭更新日志|Close changelog|關閉更新日誌|إغلاق سجل التحديثات
当前安装版本|Installed version|目前安裝版本|الإصدار المثبّت حاليًا
搜索版本号或更新内容|Search versions or release notes|搜尋版本號或更新內容|ابحث في الإصدارات أو الملاحظات
版本筛选|Version filter|版本篩選|تصفية الإصدارات
全部版本|All versions|全部版本|كافة الإصدارات
大版本更新|Major releases|大版本更新|الإصدارات الرئيسية
未找到匹配的更新记录。|No matching release notes found.|找不到符合的更新紀錄。|لم يُعثر على ملاحظات مطابقة.
当前版本|Current|目前版本|الإصدار الحالي
大版本|Major|大版本|إصدار رئيسي
维护修复|Patch|維護修復|تحديث صيانة
在 GitHub 查看此版本|View release on GitHub|在 GitHub 檢視此版本|عرض الإصدار على GitHub
复制更新摘要|Copy highlights|複製更新摘要|نسخ الملخّص
已复制更新摘要|Release notes copied!|已複製更新摘要|تم نسخ ملخص التحديث!
复制受限，可直接前往 GitHub 查看|Clipboard blocked — view details on GitHub|複製受限，可直接前往 GitHub 檢視|الحافظة مقيدة — اعرض التفاصيل على GitHub
查看完整发行说明|Full RELEASE_NOTES.md|檢視完整發行說明|ملف RELEASE_NOTES الكامل
前往 GitHub Releases|Open GitHub Releases|前往 GitHub Releases|فتح إصدارات GitHub
每次自动更新榜单|Auto-update leaderboard on import|每次自動更新榜單|تحديث لوحة الصدارة تلقائيًا عند كل استيراد
开启后，每次导入新的 Apple 健康记录将使用当前确认昵称自动更新名次。|When enabled, newly imported Apple Health exports automatically refresh your public rank under your confirmed nickname.|開啟後，每次匯入新的 Apple 健康紀錄將使用目前確認暱稱自動更新名次。|عند التفعيل، سيتم تحديث ترتيبك تلقائيًا باللقب المؤكّد عند كل استيراد جديد لسجلات Apple Health.
已开启自动更新：后续每次导入健康数据将自动更新榜单。|Auto-update enabled: future health imports will automatically update your ranking.|已開啟自動更新：後續每次匯入健康資料將自動更新榜單。|تم تفعيل التحديث التلقائي: سيتم تحديث ترتيبك تلقائيًا في عمليات الاستيراد القادمة.
已关闭自动更新：后续仅在手动点击发布时更新榜单。|Auto-update disabled: rankings will only update when you submit manually.|已關閉自動更新：後續僅在手動點擊發布時更新榜單。|تم إيقاف التحديث التلقائي: لن يتم تحديث الترتيب إلا عند الإرسال يدويًا.
已自动更新公开榜单。|Public leaderboard updated automatically.|已自動更新公開榜單。|تم تحديث لوحة الصدارة العامة تلقائيًا.
支持 Apple / 华为·鸿蒙 / 三星 / 小米 / OPPO / vivo / 荣耀 / Google（ZIP / XML / JSON / CSV）|Supports Apple, Huawei/HarmonyOS, Samsung, Xiaomi, OPPO, vivo, Honor & Google (ZIP / XML / JSON / CSV)|支援 Apple / 華為·鴻蒙 / 三星 / 小米 / OPPO / vivo / 榮耀 / Google（ZIP / XML / JSON / CSV）|يدعم Apple وHuawei/HarmonyOS وSamsung وXiaomi وOPPO وvivo وHonor وGoogle ‏(ZIP / XML / JSON / CSV)
无法保存报告。请更新系统 WebView 或缩小文件。|Couldn't save the report. Update system WebView or try a smaller file.|無法儲存報告。請更新系統 WebView 或縮小檔案。|تعذّر حفظ التقرير. حدّث WebView للنظام أو جرّب ملفًا أصغر.
选择健康数据来源厂商|Choose health data vendor|選擇健康資料來源廠商|اختر مزوّد البيانات الصحية
载入本机记录|Load local history|載入本機記錄|تحميل السجل المحلي
导出记录 .json|Export .json|匯出記錄 .json|تصدير .json
本机已累计记录 {count} 段耳机聆听（约 {duration}，按系统媒体音量估算）|{count} local headphone sessions saved ({duration}, volume-estimated)|本機已累計記錄 {count} 段耳機聆聽（約 {duration}，依系統媒體音量估算）|تم حفظ {count} جلسات استماع محلية ({duration}، بتقدير مستوى الصوت)
读取鸿蒙健康摘要|Read HarmonyOS Health|讀取鴻蒙健康摘要|قراءة ملخص صحة HarmonyOS
读取 Health Connect|Read Health Connect|讀取 Health Connect|قراءة Health Connect
打开 {vendor}|Open {vendor}|開啟 {vendor}|فتح {vendor}
打开厂商健康 App|Open OEM Health App|開啟廠商健康 App|فتح تطبيق الصحة للشركة المصنّعة
日均 {steps} 步|{steps} steps/day|日均 {steps} 步|{steps} خطوة/يوم
睡眠 {hours}h|Sleep {hours}h|睡眠 {hours}h|النوم {hours}س
静息心率 {hr} bpm|RHR {hr} bpm|靜息心率 {hr} bpm|نبض الراحة {hr} bpm
Apple 健康|Apple Health|Apple 健康|صحتي من Apple
原生支持耳机分贝 + 时长（ZIP / XML）|Native headphone dB + duration (ZIP / XML)|原生支援耳機分貝 + 時長（ZIP / XML）|ديسيبل السماعة والمدة أصليًا (ZIP / XML)
华为 · 鸿蒙|Huawei / HarmonyOS|華為 · 鴻蒙|Huawei / HarmonyOS
支持隐私包 JSON/ZIP + 鸿蒙原生 AudioKit / 健康服务|Privacy ZIP/JSON + HarmonyOS AudioKit & Health Service|支援隱私包 JSON/ZIP + 鴻蒙原生 AudioKit / 健康服務|أرشيف الخصوصية JSON/ZIP + خدمات HarmonyOS
从华为运动健康 / 鸿蒙导出与直读|Huawei Health & HarmonyOS NEXT|從華為運動健康 / 鴻蒙匯出與直讀|التصدير والقراءة من Huawei Health وHarmonyOS
三星健康|Samsung Health|三星健康|Samsung Health
支持导出 ZIP/CSV + Android Health Connect|Export ZIP/CSV + Android Health Connect|支援匯出 ZIP/CSV + Android Health Connect|تصدير ZIP/CSV +‏ Android Health Connect
从 Samsung Health 导出与接入|Export from Samsung Health|從 Samsung Health 匯出與接入|التصدير والربط من Samsung Health
小米 / Zepp|Xiaomi / Zepp|小米 / Zepp|Xiaomi / Zepp
支持小米隐私导出 CSV/JSON/ZIP + 本机监听|Xiaomi / Zepp CSV/JSON/ZIP + On-device tracking|支援小米隱私匯出 CSV/JSON/ZIP + 本機監聽|تصدير Xiaomi / Zepp بصيغ CSV/JSON/ZIP + التتبع المحلي
从小米运动健康 / Zepp 导出数据|Export from Mi Fitness / Zepp|從小米運動健康 / Zepp 匯出資料|التصدير من Mi Fitness / Zepp
OPPO / 一加|OPPO / OnePlus|OPPO / 一加|OPPO / OnePlus
支持欢太健康 OHealth 归档 + Health Connect|OHealth archive + Health Connect|支援歡太健康 OHealth 歸檔 + Health Connect|أرشيف OHealth +‏ Health Connect
从 OPPO 欢太健康 (OHealth) 导出与接入|OPPO OHealth / OnePlus|從 OPPO 歡太健康 (OHealth) 匯出與接入|التصدير والربط من OPPO OHealth
vivo / iQOO|vivo / iQOO|vivo / iQOO|vivo / iQOO
支持 vivo 隐私导出包 + Health Connect|vivo privacy archive + Health Connect|支援 vivo 隱私匯出包 + Health Connect|أرشيف خصوصية vivo +‏ Health Connect
从 vivo 健康导出与接入|vivo Health / iQOO|從 vivo 健康匯出與接入|التصدير والربط من vivo Health
荣耀健康|Honor Health|榮耀健康|Honor Health
支持荣耀运动健康 JSON/ZIP + 本机监听|Honor Health JSON/ZIP + On-device tracking|支援榮耀運動健康 JSON/ZIP + 本機監聽|أرشيف Honor Health بصيغ JSON/ZIP + التتبع المحلي
从荣耀运动健康导出与接入|Honor Health|從榮耀運動健康匯出與接入|التصدير والربط من Honor Health
Google / 通用|Google / Generic|Google / 通用|Google / عام
Health Connect 直读 + Takeout / CSV / JSON 通用导入|Health Connect + Takeout / CSV / JSON|Health Connect 直讀 + Takeout / CSV / JSON 通用匯入|قراءة Health Connect + استيراد Takeout / CSV / JSON
Android Health Connect 与通用 CSV / JSON|Health Connect & Generic CSV / JSON|Android Health Connect 與通用 CSV / JSON|Android Health Connect وملفات CSV / JSON
打开「华为运动健康」→ 我的 → 隐私管理 → 获取个人数据副本|Open Huawei Health → Me → Privacy → Request personal data copy|打開「華為運動健康」→ 我的 → 隱私管理 → 取得個人資料副本|افتح Huawei Health ← أنا ← الخصوصية ← طلب نسخة البيانات
华为隐私中心会打包 JSON/ZIP 健康归档（含步数、睡眠、心率与听力/噪声记录）|Huawei packages your health archive as ZIP/JSON (steps, sleep, heart rate & audio/noise if available)|華為隱私中心會打包 JSON/ZIP 健康歸檔（含步數、睡眠、心率與聽力／噪聲記錄）|يُجهّز مركز خصوصية Huawei أرشيفًا بصيغة JSON/ZIP لبياناتك الصحية
鸿蒙 HarmonyOS NEXT 用户可直接使用 PodHours 鸿蒙原生版|On HarmonyOS NEXT, use the native PodHours HarmonyOS app directly|鴻蒙 HarmonyOS NEXT 使用者可直接使用 PodHours 鴻蒙原生版|لمستخدمي HarmonyOS NEXT يمكن استخدام تطبيق PodHours الأصلي مباشرة
通过 @kit.AudioKit 识别 FreeBuds 等耳机与音量估算，并经 @kit.HealthServiceKit 读取系统健康摘要|Tracks FreeBuds & headphones via @kit.AudioKit and reads summaries via @kit.HealthServiceKit|透過 @kit.AudioKit 辨識 FreeBuds 等耳機與音量估算，並經 @kit.HealthServiceKit 讀取系統健康摘要|يتعرّف على سماعات FreeBuds عبر @kit.AudioKit ويقرأ الملخص الصحي عبر @kit.HealthServiceKit
将隐私导出包或本机导出的 JSON 直接拖入上方|Drop the privacy ZIP/JSON archive or local session JSON above|將隱私匯出包或本機匯出的 JSON 直接拖入上方|اسحب أرشيف الخصوصية ZIP/JSON أو ملف الجلسات المحلي للأعلى
所有文件均在本机浏览器/端侧解析，不经过任何云端中转|All files are parsed strictly on-device with zero cloud relay|所有檔案均在本機瀏覽器／端側解析，不經過任何雲端中轉|تُحلَّل جميع الملفات محليًا بالكامل دون أي خادم سحابي
打开「三星健康」→ 右上角菜单 → 设置 → 下载个人数据|Open Samsung Health → Menu → Settings → Download personal data|打開「三星健康」→ 右上角選單 → 設定 → 下載個人資料|افتح Samsung Health ← القائمة ← الإعدادات ← تنزيل البيانات الشخصية
三星会在本地目录生成含 com.samsung.health.* CSV/JSON 的归档包|Samsung generates a local archive containing com.samsung.health.* CSV/JSON files|三星會在本機目錄產生含 com.samsung.health.* CSV/JSON 的歸檔包|يُنشئ Samsung Health أرشيفًا محليًا بملفات com.samsung.health.* CSV/JSON
在设置中同步开启「Health Connect」权限|Enable Health Connect sync in Samsung Health settings|在設定中同步開啟「Health Connect」權限|فعّل مزامنة Health Connect داخل إعدادات Samsung Health
可在 PodHours Android App 内直接汇总近 30 天步数、睡眠与心率|PodHours Android summarizes your 30-day steps, sleep & heart rate directly|可在 PodHours Android App 內直接彙總近 30 天步數、睡眠與心率|يُلخّص تطبيق PodHours Android خطواتك ونومك ونبضك لآخر 30 يومًا مباشرة
拖入三星导出 ZIP/CSV，或开启 App 本机耳机监听|Drop the Samsung ZIP/CSV or turn on on-device headphone tracking|拖入三星匯出 ZIP/CSV，或開啟 App 本機耳機監聽|اسحب ملف Samsung ZIP/CSV أو فعّل التتبع المحلي للسماعات
因三星未开放第三方直读耳机分贝，可结合本机监听记录自动生成完整报告|Since Samsung doesn’t expose headphone dB to third-party apps, on-device tracking builds full reports|因三星未開放第三方直讀耳機分貝，可結合本機監聽記錄自動產生完整報告|لأن Samsung لا تتيح ديسيبل السماعات للتطبيقات الخارجية، يبني التتبع المحلي تقريرًا متكاملاً
登录小米隐私中心（privacy.mi.com）或小米运动健康 → 设置 → 隐私 → 导出数据|Open Mi Fitness → Settings → Privacy → Export data (or privacy.mi.com)|登入小米隱私中心（privacy.mi.com）或小米運動健康 → 設定 → 隱私 → 匯出資料|افتح Mi Fitness ← الإعدادات ← الخصوصية ← تصدير البيانات (أو privacy.mi.com)
勾选运动健康与音频相关记录，下载 ZIP/CSV（含 hlth_center_*.csv）|Select fitness & audio records and download the ZIP/CSV (including hlth_center_*.csv)|勾選運動健康與音訊相關記錄，下載 ZIP/CSV（含 hlth_center_*.csv）|حدّد سجلات الصحة والصوت ونزّل ملف ZIP/CSV ‏(يشمل hlth_center_*.csv)
在小米运动健康中打开「同步至 Health Connect」|Turn on “Sync to Health Connect” inside Mi Fitness|在小米運動健康中打開「同步至 Health Connect」|فعّل «المزامنة مع Health Connect» داخل Mi Fitness
在 PodHours Android App 内一键读取同步后的健康摘要|Read synced health summaries with one tap in PodHours Android|在 PodHours Android App 內一鍵讀取同步後的健康摘要|اقرأ الملخص الصحي المتزامن بضغطة واحدة في PodHours Android
将 ZIP / CSV / JSON 拖入上方，或用本机耳机记录生成报告|Drop ZIP / CSV / JSON above, or generate reports from local headphone tracking|將 ZIP / CSV / JSON 拖入上方，或用本機耳機記錄產生報告|اسحب ZIP / CSV / JSON للأعلى أو أنشئ التقرير من سجل السماعات المحلي
完整兼容小米嵌入式 JSON CSV 列格式与 PodHours JSON|Fully parses Xiaomi’s embedded-JSON CSV columns and PodHours JSON|完整相容小米嵌入式 JSON CSV 欄格式與 PodHours JSON|يدعم بالكامل أعمدة JSON المضمنة في CSV من Xiaomi وصيغة PodHours JSON
打开「欢太健康 / OHealth」→ 我的 → 设置 → 隐私 → 获取个人数据|Open OHealth → Profile → Settings → Privacy → Request personal data|打開「歡太健康 / OHealth」→ 我的 → 設定 → 隱私 → 取得個人資料|افتح OHealth ← الملف الشخصي ← الإعدادات ← الخصوصية ← طلب البيانات
或前往欢太隐私中心导出健康归档（ZIP / JSON / CSV）|Or download your health archive (ZIP / JSON / CSV) from the HeyTap privacy portal|或前往歡太隱私中心匯出健康歸檔（ZIP / JSON / CSV）|أو صدّر أرشيفك الصحي (ZIP / JSON / CSV) من بوابة خصوصية HeyTap
在 OHealth 设置中关联 Android Health Connect|Link OHealth with Android Health Connect in settings|在 OHealth 設定中關聯 Android Health Connect|اربط OHealth مع Android Health Connect في الإعدادات
PodHours Android 可直接读取步数、睡眠与静息心率摘要|PodHours Android reads your steps, sleep & resting heart rate summary directly|PodHours Android 可直接讀取步數、睡眠與靜息心率摘要|يقرأ PodHours Android ملخص الخطوات والنوم ونبض الراحة مباشرة
开启 PodHours 本机耳机记录自动沉淀每日佩戴时长|Enable on-device headphone tracking in PodHours to build daily listening history|開啟 PodHours 本機耳機記錄自動累積每日佩戴時長|فعّل التتبع المحلي في PodHours لتسجيل مدة الاستماع اليومية تلقائيًا
由于系统未开放耳机分贝给第三方 App，本机记录按蓝牙耳机与音量估算 dB|Because Android doesn’t expose headphone dB to third-party apps, local tracking estimates dB from volume|由於系統未開放耳機分貝給第三方 App，本機記錄依藍牙耳機與音量估算 dB|لأن النظام لا يتيح ديسيبل السماعة للتطبيقات الخارجية، يقدّر التتبع المحلي dB من مستوى الصوت
打开「vivo 健康」→ 我的 → 设置 → 隐私设置 → 导出个人数据|Open vivo Health → Me → Settings → Privacy → Export personal data|打開「vivo 健康」→ 我的 → 設定 → 隱私設定 → 匯出個人資料|افتح vivo Health ← أنا ← الإعدادات ← الخصوصية ← تصدير البيانات
系统将生成标准 JSON / CSV / ZIP 健康数据包|Generates a standard JSON / CSV / ZIP health archive|系統將產生標準 JSON / CSV / ZIP 健康資料包|يُنشئ النظام حزمة بيانات صحية قياسية بصيغة JSON / CSV / ZIP
在 OriginOS 隐私与健康中开启 Health Connect 互通（若机型支持）|Enable Health Connect sync in OriginOS privacy/health settings if supported|在 OriginOS 隱私與健康中開啟 Health Connect 互通（若機型支援）|فعّل مزامنة Health Connect في إعدادات OriginOS إذا كان الجهاز يدعمها
方便 PodHours Android 汇总近 30 天日常健康指标|Lets PodHours Android display your 30-day daily health metrics|方便 PodHours Android 彙總近 30 天日常健康指標|يتيح لـ PodHours Android تلخيص مؤشرات صحتك اليومية لآخر 30 يومًا
拖入导出包或开启本机耳机记录，一键生成完整可视化报告|Drop the archive or use on-device tracking to generate full visual reports|拖入匯出包或開啟本機耳機記錄，一鍵產生完整視覺化報告|اسحب الأرشيف أو فعّل التتبع المحلي لإنشاء تقارير مرئية كاملة
可随时导出 PodHours 通用 JSON，跨手机/电脑无缝迁移|Export portable PodHours JSON anytime to analyze across phones and desktops|可隨時匯出 PodHours 通用 JSON，跨手機／電腦無縫遷移|صدّر ملف PodHours JSON في أي وقت للانتقال بسلاسة بين الهاتف والكمبيوتر
打开「荣耀运动健康」→ 我的 → 隐私管理 → 获取个人数据副本|Open Honor Health → Me → Privacy → Request personal data copy|打開「榮耀運動健康」→ 我的 → 隱私管理 → 取得個人資料副本|افتح Honor Health ← أنا ← الخصوصية ← طلب نسخة البيانات الشخصية
下载包含健康明细的 ZIP / JSON 压缩包|Download the ZIP / JSON archive containing your health records|下載包含健康明細的 ZIP / JSON 壓縮檔|نزّل أرشيف ZIP / JSON الذي يتضمن تفاصيل بياناتك الصحية
通过 PodHours Android 版开启本机耳机监听记录|Turn on local headphone tracking inside PodHours Android|透過 PodHours Android 版開啟本機耳機監聽記錄|فعّل التتبع المحلي للسماعات داخل تطبيق PodHours Android
自动识别当前连接的蓝牙/USB 耳机并记录每日聆听时长与估算声压|Automatically detects Bluetooth/USB headphones and logs daily listening time & estimated dB|自動辨識目前連線的藍牙／USB 耳機並記錄每日聆聽時長與估算聲壓|يتعرّف تلقائيًا على سماعات Bluetooth/USB ويسجّل المدة اليومية والديسيبل التقديري
直接拖入荣耀导出包或一键载入本机记录|Drop the Honor archive or load on-device history with one tap|直接拖入榮耀匯出包或一鍵載入本機記錄|اسحب أرشيف Honor مباشرة أو حمّل السجل المحلي بضغطة واحدة
原始数据始终保存在本地，绝不上传任何第三方服务器|Raw data always stays on your device and is never uploaded to third-party servers|原始資料始終儲存在本機，絕不上傳任何第三方伺服器|تبقى البيانات الأصلية على جهازك دائمًا ولا تُرفع لأي خادم خارجي
Android 14+ 设备内置「Health Connect」，旧机可在应用商店安装|Android 14+ includes Health Connect built-in; older phones can install it from the store|Android 14+ 裝置內建「Health Connect」，舊機可在應用程式商店安裝|يتضمّن Android 14+ خدمة Health Connect مدمجة ويمكن تثبيتها على الأجهزة الأقدم
在 PodHours Android 上方点击「读取 Health Connect」即可授权读取步数/睡眠/心率|Tap “Read Health Connect” above in PodHours Android to authorize steps, sleep & heart rate|在 PodHours Android 上方點擊「讀取 Health Connect」即可授權讀取步數／睡眠／心率|اضغط «قراءة Health Connect» في PodHours Android لمنح إذن الخطوات والنوم والنبض
Android 系统目前未向第三方公开耳机分贝接口（Sound Dose）|Android does not currently expose Sound Dose headphone dB to third-party apps|Android 系統目前未向第三方公開耳機分貝介面（Sound Dose）|لا يتيح نظام Android حاليًا واجهة ديسيبل السماعة (Sound Dose) للتطبيقات الخارجية
因此 PodHours 在 Android 与鸿蒙原生端均提供「本机耳机记录」，自动沉淀耳机佩戴历史|PodHours provides on-device headphone tracking on both Android and HarmonyOS to build history|因此 PodHours 在 Android 與鴻蒙原生端均提供「本機耳機記錄」，自動累積耳機佩戴歷史|لذلك يوفّر PodHours التتبع المحلي للسماعات على Android وHarmonyOS لتجميع سجلك تلقائيًا
支持导入 Google Takeout 及任意标准 CSV / JSON 听力记录|Supports Google Takeout and any standard CSV / JSON listening log|支援匯入 Google Takeout 及任意標準 CSV / JSON 聽力記錄|يدعم استيراد Google Takeout وأي سجل استماع قياسي بصيغة CSV / JSON
列名含 start/end/duration/db/device 即可自动识别生成全套报告|Columns like start, end/duration, db, and device are detected automatically for full reports|欄位名稱含 start/end/duration/db/device 即可自動辨識產生全套報告|يتم التعرّف تلقائيًا على أعمدة start/end/duration/db/device لإنشاء التقرير الكامل
本机 AI 聆听解读|On-Device AI Listening Insights|本機 AI 聆聽解讀|تحليل الاستماع بالذكاء الاصطناعي المحلي
正在探测本机算力…|Probing local accelerators…|正在偵測本機算力…|جارٍ فحص مسرّعات الجهاز…
AI 加速设备偏好|AI accelerator preference|AI 加速裝置偏好|تفضيل مسرّع الذكاء الاصطناعي
自动择优（NPU → GPU → CPU）|Auto best (NPU → GPU → CPU)|自動擇優（NPU → GPU → CPU）|تلقائي (NPU ← GPU ← CPU)
NPU 优先|NPU first|NPU 優先|أولوية NPU
GPU 优先|GPU first|GPU 優先|أولوية GPU
CPU 省电|CPU power saver|CPU 省電|توفير طاقة CPU
导入本地模型|Import local model|匯入本機模型|استيراد نموذج محلي
生成本机 AI 解读|Generate on-device AI insight|產生本機 AI 解讀|إنشاء تحليل الذكاء الاصطناعي المحلي
复制解读|Copy insight|複製解讀|نسخ التحليل
仅在当前设备调用 NPU / GPU / CPU 本地推理（桌面端支持 Windows NPU Foundry Local、Ollama 与 GGUF），绝不上传原始健康记录。|Runs strictly on-device via NPU / GPU / CPU (Desktop supports Windows NPU Foundry Local, Ollama & GGUF); raw health data is never uploaded.|僅在目前裝置呼叫 NPU / GPU / CPU 本機推論（桌面端支援 Windows NPU Foundry Local、Ollama 與 GGUF），絕不上傳原始健康記錄。|يعمل محليًا بالكامل عبر NPU / GPU / CPU (يدعم سطح المكتب Windows NPU وFoundry Local وOllama وGGUF) دون رفع البيانات الخام أبدًا.
护耳健康指数|Hearing Health|護耳健康指數|مؤشر صحة السمع
节律稳定度|Rhythm Stability|節律穩定度|استقرار الإيقاع
聆听沉浸度|Listening Immersion|聆聽沉浸度|عمق الانغماس
正在调用本机硬件加速推理…|Running on-device hardware inference…|正在呼叫本機硬體加速推論…|جارٍ تشغيل الاستدلال المحلي…
推理后端：{engine} · 耗时 {ms} ms · 纯本机离线处理|Engine: {engine} · {ms} ms · 100% on-device offline|推論後端：{engine} · 耗時 {ms} ms · 純本機離線處理|المحرك: {engine} · {ms} مللي ثانية · محلي بالكامل
本机推理暂时不可用，请重试。|On-device inference unavailable; please try again.|本機推論暫時無法使用，請重試。|الاستدلال المحلي غير متاح مؤقتًا، حاول مجددًا.
已绑定本机模型：{model}|Local model selected: {model}|已綁定本機模型：{model}|تم اختيار النموذج المحلي: {model}
已复制 AI 解读|AI insight copied!|已複製 AI 解讀|تم نسخ التحليل!
前往主站榜单|Open live leaderboard|前往主站榜單|فتح لوحة الصدارة المباشرة
静态站点未直连榜单后端，请前往主站查看或参与榜单。|Live leaderboard backend isn’t connected from this static mirror; view or join on the main site.|靜態站點未直連榜單後端，請前往主站查看或參與榜單。|لا يتصل هذا الموقع الثابت بخادم لوحة الصدارة مباشرة؛ اعرض اللوحة أو شارك عبر الموقع الرئيسي.
全部分类|All series|全部分類|كل الفئات
里程碑|Milestones|里程碑|المحطات
全勤|Streaks|全勤|المواظبة
护耳|Hearing|護耳|حماية السمع
节律|Rhythm|節律|الإيقاع
装备|Gear|裝備|السماعات
探索|Explore|探索|الاستكشاف
香槟耀金|Champagne Gold|香檳耀金|ذهبي شمبانيا
翡翠极光|Emerald Aurora|翡翠極光|زمردي متوهج
深海钴蓝|Deep Cobalt|深海鈷藍|أزرق كوبالت
日落绯红|Sunset Crimson|日落緋紅|قرمزي الغروب
极光紫晶|Aurora Amethyst|極光紫晶|جمشت الشفق
熔岩琥珀|Molten Amber|熔岩琥珀|كهرمان مصهور
冰川钛青|Glacier Titanium|冰川鈦青|تيتانيوم جليدي
玫瑰铜金|Rose Bronze|玫瑰銅金|برونز وردي
黑曜铂金|Obsidian Platinum|黑曜鉑金|بلاتينيوم أسود
薄荷银翠|Mint Silver|薄荷銀翠|فضي نعناعي
拉丝钛钢|Brushed Titanium|拉絲鈦鋼|تيتانيوم مصقول
初声启程|First Spark|初聲啟程|الشرارة الأولى
累计有效聆听时长突破 10 小时，开启你的声音档案|Reach 10+ total listening hours to begin your sound archive|累計有效聆聽時長突破 10 小時，開啟你的聲音檔案|تجاوز ١٠ ساعات استماع لبدء أرشيفك الصوتي
五百小时大师|500-Hour Master|五百小時大師|أستاذ الـ ٥٠٠ ساعة
累计有效聆听时长突破 500 小时|Reach 500+ total listening hours|累計有效聆聽時長突破 500 小時|تجاوز ٥٠٠ ساعة استماع إجمالًا
七日律动|7-Day Rhythm|七日律動|إيقاع ٧ أيام
最长连续打卡聆听达到 7 天及以上|Reach a listening streak of 7+ consecutive days|最長連續打卡聆聽達到 7 天及以上|الوصول إلى سلسلة استماع لمدة ٧ أيام متتالية
满月长情|30-Day Devotion|滿月長情|التزام ٣٠ يومًا
最长连续打卡聆听达到 30 天及以上|Reach a listening streak of 30+ consecutive days|最長連續打卡聆聽達到 30 天及以上|الوصول إلى سلسلة استماع لمدة ٣٠ يومًا متتالية
百日相伴|100 Active Days|百日相伴|١٠٠ يوم نشط
报告中累计活跃聆听天数达到 100 天|Accumulate 100+ active listening days in your report|報告中累計活躍聆聽天數達到 100 天|تحقيق ١٠٠ يوم استماع نشط فأكثر في تقريرك
轻声禅意|Whisper Zen|輕聲禪意|سكينة الصوت الهادئ
平均音量保持在 65 dB 以下且实测累计超过 5 小时|Maintain an average volume under 65 dB across 5+ measured hours|平均音量保持在 65 dB 以下且實測累計超過 5 小時|الحفاظ على متوسط أقل من 65 dB لأكثر من ٥ ساعات مقاسة
WHO 安全模范|WHO Safe Role Model|WHO 安全模範|قدوة السلامة من WHO
基于 WHO 80 dB / 40h 模型的平均周暴露负荷低于 50%|Keep weekly sound exposure below 50% of the WHO 80 dB / 40h budget|基於 WHO 80 dB / 40h 模型的平均週暴露負荷低於 50%|إبقاء التعرض الأسبوعي أقل من ٥٠٪ من معيار WHO
通勤节奏师|Commute Groove|通勤節奏師|إيقاع التنقل
早晚通勤时段（07:00–09:00 与 17:00–19:00）累计达到 15 小时|Listen 15+ hours during morning & evening commute hours (07–09 & 17–19)|早晚通勤時段（07:00–09:00 與 17:00–19:00）累計達到 15 小時|الاستماع ١٥ ساعة فأكثر في أوقات الذروة الصباحية والمسائية
本命主力机|Signature Pair|本命主力機|السماعة المفضلة
单一主力耳机占总聆听时长 75% 以上且累计超过 10 小时|One primary headphone accounts for 75%+ of 10+ total hours|單一主力耳機佔總聆聽時長 75% 以上且累計超過 10 小時|استخدام سماعة واحدة بنسبة ٧٥٪+ لأكثر من ١٠ ساعات
耳机收藏家|Headphone Collector|耳機收藏家|جامع السماعات
报告中累计体验 5 款及以上不同的音频设备|Experience 5 or more different audio devices in your report|報告中累計體驗 5 款及以上不同的音訊裝置|تجربة ٥ أجهزة صوتية مختلفة فأكثر في تقريرك
百次佩戴|Century Sessions|百次配戴|١٠٠ جلسة استماع
累计有效佩戴次数达到 100 次及以上|Complete 100 or more valid listening sessions|累計有效配戴次數達到 100 次及以上|إكمال ١٠٠ جلسة استماع صالحة فأكثر
深潜沉浸者|Deep Diver|深潛沉浸者|غواص الانغماس العميق
单次连续佩戴突破 5 小时，或单日累计聆听突破 8 小时|Complete a 5+ hour single session or 8+ hours in a single day|單次連續配戴突破 5 小時，或單日累計聆聽突破 8 小時|جلسة متواصلة ٥ ساعات فأكثر أو ٨ ساعات في يوم واحد
点击翻转奖章查看背面刻字|Tap medal to flip and inspect back engraving|點擊翻轉獎章查看背面刻字|اضغط لقلب الشارة ومعاينة النقش الخلفي
点击左侧奖章可 3D 翻转查看背面金属刻字|Click the medal on the left to flip it in 3D and inspect the back engraving|點擊左側獎章可 3D 翻轉查看背面金屬刻字|انقر على الشارة يسارًا لقلبها ثلاثي الأبعاد ومعاينة النقش الخلفي
已点亮珍藏|Award Earned|已點亮珍藏|شارة مكتسبة
继续聆听解锁|Keep Listening|繼續聆聽解鎖|واصل الاستماع للفتح
`.trim().split('\n');

export const funMessages = new Map(
  rows.map((row) => {
    const [source, en, hant, ar] = row.split('|');
    return [source, { 'zh-CN': source, en, 'zh-TW': hant, ar }];
  }),
);
