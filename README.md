<p align="center">
  <img src="./docs/images/podsstats-icon.png" width="84" height="84" alt="PodsStats 应用图标">
</p>

<h1 align="center">PodsStats</h1>
<p align="center">把 Apple 健康里的耳机记录，变成看得懂的聆听报告。</p>
<p align="center">
  <a href="https://github.com/Matrtex/PodHours/releases/latest"><strong>下载 iOS IPA</strong></a>
  · <a href="https://podhours.daipai.dev/"><strong>打开网页版</strong></a>
  · <a href="#快速开始">快速开始</a>
</p>

## 界面预览

<p align="center">
  <a href="./docs/images/web-desktop.png">
    <img src="./docs/images/web-desktop.png" width="880" alt="PodHours 网页版桌面界面，上方是 Apple 健康文件导入区，下方是周、月、年聆听排行榜">
  </a>
</p>

<p align="center">PodHours 网页版 · 健康数据导入与公开排行榜</p>

<details>
  <summary>查看手机浏览器界面</summary>
  <p align="center">
    <a href="./docs/images/web-mobile.png">
      <img src="./docs/images/web-mobile.png" width="340" alt="PodHours 网页版在手机上的单列导入区与排行榜">
    </a>
  </p>
</details>

## 快速开始

| 使用场景 | 怎么开始 |
| --- | --- |
| iPhone 直接读取 | 重签 IPA 后安装到 iOS 16 或更新版本，打开 App 并授权「耳机音频暴露」。 |
| 导入已有记录 | 在 Apple 健康的个人资料页导出全部健康数据。将 `export.zip` 或 `export.xml` 导入 PodsStats「个人」或网页版。 |
| 查看公开榜 | 在 App 的「个人 → 排行榜」或网页版切换周、月、年榜。 |

原始健康记录在设备或浏览器内分析。参榜需确认公开昵称和各周期的汇总分钟数。

## 主要功能

- **Apple 健康直读**。首次授权「耳机音频暴露」后，打开 App 或下拉刷新即可更新。
- **导入健康文件**。在「健康」的个人资料页导出全部健康数据，再到 PodsStats「个人」导入 `export.zip` 或 `export.xml`。两个数据源可独立切换。App 只保留耳机音频暴露记录，可在个人页移除。
- **查看报告**。「统计」支持全部耳机、单副耳机、近 7／30／90／365 天、全部历史和自定义日期。点击日历可查询单日会话、来源设备和各时段时长。今日概览可排序、隐藏模块并记住时段图样式。
- **设备整理**。支持改名、校正型号、选择配色、分组、合并、撤销合并和隐藏后恢复。内置超过 100 个型号，并提供产品资料和本地照片。合并时重叠时间只计一次，隐藏仅影响设备列表及其筛选项。
- **年度报告与分享**。「个人」可查看最长连续使用、单月最高和按年汇总。耳机档案、年度报告和日常报告可生成 1:1、3:4 或 9:16 图片，也可导出每日汇总 CSV。
- **个人目标**。可在设置中自定每日聆听时长目标，并在「今天」查看进度。
- **耳机对比**。在「设备」里选两副耳机，用同一个日期范围对比时长、次数、活跃天数和音量。
- **聆听提醒与快捷指令**。可在「个人」开启每日提醒并设置时间。Siri 或「快捷指令」中的「今日聆听」和「近七天聆听」使用 App 上次刷新保存的本机汇总。跨日后先打开 App 刷新。
- **iCloud 云盘设置备份**。在「个人 → 设置备份 → 导出设置备份」里选 iCloud 云盘。换机后可在同一页面导入该文件，确认后恢复主题、布局、显示语言、目标、统计偏好和耳机个性化设置。健康记录、照片、心情和榜单凭据留在原设备。
- **外观**。支持系统、浅色、深色、暮紫、极光和可关闭的冬日雪景，四个主页面可以分别启用本机背景照片，并可在 133 款原创配色图标之间切换。iOS 26 及以上使用原生液态玻璃。
- **小组件**。iPhone 桌面和锁屏支持今日、近七天、累计与时段图。主 App 刷新后更新 App Group 中的本地汇总。
- **Apple Watch**。配对后可查看今日、近七天和选定耳机的汇总，并添加今日或近七天表盘组件。数据由配对的 iPhone 同步。
- **排行榜**。在「个人 → 排行榜」查看 UTC 周、月、年前 100 名和个人名次。确认加入后公开昵称与各周期实测汇总分钟数。可另外开启自动同步，或在原设备退出并删除各周期条目。榜单由参与者自报。

## 指标口径

- 单设备按时间顺序去重，全部耳机使用合并时间轴计算真实覆盖时长。设备占比以各设备时长之和为分母。
- 计算周期报表前先裁剪到选定日期范围。间隔不超过 3 分钟的记录合并成一次，实际有音频的时长达到 1 分钟才计次。周期内仅有短会话时保留这些记录。
- 默认将同一耳机不超过 60 秒的空档计入聆听时长，可在个人页调整或关闭。估算时间不进入实测音量、来源统计或排行榜。
- 平均分贝按时长进行能量加权，`≥80 dB` 占比按实际听到该音量的时间计算。日均包含所选范围内无记录的日期，活跃日均以实际有记录的天数为分母。
- 音量和聆听画像是对个人记录的描述。

## 安装与构建

支持 iOS 16 及以上。Release IPA 使用 ad-hoc 签名，安装前需重签。HealthKit 直读需要主 App 的 HealthKit entitlement。使用小组件时，主 App 和 `com.erdong97.podsstats.widgets` 扩展都需要签名，并使用同一个开发者团队注册的 App Group。如果重签时更换 App Group，也应同步更新 `Shared/ListeningSnapshot.swift`。

Apple Watch 伴侣需要 watchOS 10 或更新版本。主 App、伴侣 App 和两个平台的组件都应使用合法签名。伴侣 App 与表盘组件共用 Watch 端 App Group。

本地构建需要 macOS、Xcode 26.3 或更新版本和 Python 3。在仓库根目录运行 `bash tools/prepare_project.sh`，再打开 `PodsStats.xcodeproj`。脚本会校验 XcodeGen 安装包并生成图标。GitHub Actions 的 **Build IPA** 可只构建，也可从 `main` 指定与 App 版本对应的发布标签。

## 排行榜服务

原始健康记录在设备上分析。参与公开榜时，App 通过 HTTPS 发送昵称、UTC 周期和汇总分钟数。更新或删除使用保存在本机 Keychain 的随机凭据，服务端只存凭据哈希，每个凭据在周、月、年各保留一个当前条目。自动同步只在启用后通过完整的 Apple 健康历史刷新触发。

公开页面为 [PodHours 网页版](https://podhours.daipai.dev/)。网页可以导入健康 ZIP 或 XML，在浏览器内查看聆听趋势、设备分布、日历、会话和音量，按日期或耳机筛选并导出 CSV 或报告图片。网页参榜需要逐次确认，使用同一浏览器可以更新或删除公开排名。关闭或刷新网页会释放本次导入的数据。

> 网页及在线排行榜当前受云服务器域名接入限制，处理情况见 [TODO.md](TODO.md)。

网页和排行榜由 `server/` 中的 Gunicorn 应用托管，SQLite 保存榜单数据。部署时将 `server/web/` 放在 `leaderboard.py` 同级目录。旧域 `/podhours` 跳转至新站，`/podhours/api/` 保留原地址供已安装的 App 使用。

需要项目外部账号或运营资料的事项见 [TODO.md](TODO.md)。
