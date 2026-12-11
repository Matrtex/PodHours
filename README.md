# PodsStats 耳机聆听统计

PodsStats 是一款 iOS 耳机聆听报告应用。它在设备上处理 Apple 健康的耳机音频暴露记录，按耳机和日期展示聆听时长、使用习惯与音量。

[下载最新 IPA](https://github.com/Matrtex/PodHours/releases/latest)

## 使用方式

- **Apple 健康直读**。首次授权「耳机音频暴露」后，打开 App 或下拉刷新即可更新。
- **导入健康文件**。在「健康」的个人资料页导出全部健康数据，再到 PodsStats「设置」导入 `export.zip` 或 `export.xml`。两个数据源可独立切换。App 只保留耳机音频暴露记录，可在设置中移除。
- **查看报告**。「统计」支持全部耳机、单副耳机、近 7／30／90／365 天、全部历史和自定义日期。点击趋势或日历可查询数值和单日会话。
- **分享**。可导出方形、竖版图片或每日汇总 CSV。分享卡默认隐藏设备名称。数据经系统分享面板选择后才会离开设备。
- **个人目标**。可在设置中自定每日聆听时长目标，并在「今天」查看进度。

## 指标口径

- 单设备按时间顺序去重，全部耳机使用合并时间轴计算真实覆盖时长。设备占比以各设备时长之和为分母。
- 计算周期报表前先裁剪到选定日期范围。间隔不超过 3 分钟的记录合并成一次，实际有音频的时长达到 1 分钟才计次。周期内仅有短会话时保留这些记录。
- 平均分贝按时长进行能量加权，`≥80 dB` 占比按实际听到该音量的时间计算。日均包含所选范围内无记录的日期，活跃日均以实际有记录的天数为分母。
- 音量和聆听画像是对个人记录的描述。

## 安装与构建

支持 iOS 16 及以上。Release IPA 包含 HealthKit entitlement，安装前需重签。用于 HealthKit 直读的签名配置必须保留并获准使用该 entitlement。ZIP/XML 导入可独立使用。

本地构建需要 macOS、Xcode 和 XcodeGen。在根目录执行 `python3 tools/make_icon.py PodsStats/Assets.xcassets/AppIcon.appiconset/icon-1024.png` 和 `xcodegen generate` 后打开 `PodsStats.xcodeproj`。GitHub Actions 的 **Build IPA** 可只构建，也可从 `main` 指定与 App 版本对应的发布标签。

## TODO

- 全球排行榜。确定服务部署、数据最小化、明确加入和退出删除机制后再设计。当前版没有排行榜网络请求。
