# PodsStats 耳机聆听统计

使用 SwiftUI 构建的 iOS App，直接通过 HealthKit 读取「耳机音频暴露」记录。数据在设备上处理，无需导出文件。

- 「今天」显示当日时长、近七天趋势和心情记录。「统计」支持按周期查看聆听日历、每日明细和音量分布。「设备」按耳机显示累计时长、占比和使用记录。
- GitHub Actions（macOS）云端编译，产出**未签名** IPA 并发布到本仓库 Release `v1`。
- 安装：下载 IPA 后用自己的 Apple ID 自签（全能签 / Sideloadly / iLoader 等），
  免费 ID 签名有效期 7 天，到期重签即可。

工程由 XcodeGen（project.yml）生成，图标由 tools/make_icon.py 在 CI 里生成。
