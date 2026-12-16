import SwiftUI

/// 全 Apple 端共享隐私声明数据结构，供 iOS / iPadOS / macOS / visionOS / watchOS 统一展示。
enum PrivacyPolicyCatalog {
    struct SectionItem: Identifiable {
        let id: String
        let symbol: String
        let titleKey: String
        let bodyKey: String
    }

    static let webURL = URL(string: "https://github.com/Matrtex/PodHours/blob/main/PRIVACY.md")!

    static let sections: [SectionItem] = [
        SectionItem(
            id: "local-first",
            symbol: "lock.shield",
            titleKey: "原始健康数据绝不离开本机",
            bodyKey: "无论是通过 Apple 健康读取还是导入健康压缩包（ZIP / XML / JSON / CSV），全部原始健康文件与逐条佩戴记录仅在本机内存与本地沙箱内解析计算，绝不上传至任何服务器。"
        ),
        SectionItem(
            id: "zero-tracking",
            symbol: "cpu",
            titleKey: "零账号、零广告、零追踪与端侧 AI",
            bodyKey: "本应用无需注册登录，未接入第三方统计或广告 SDK，也不使用追踪 Cookie。本机 AI 聆听解读仅调用 Apple Foundation Models 或本地模型离线运行，不向云端发送任何个人统计。"
        ),
        SectionItem(
            id: "optional-network",
            symbol: "network",
            titleKey: "仅在主动触发时发生的可选联网",
            bodyKey: "① 公开排行榜：仅当您主动加入时上传昵称、随机本地凭据与 UTC 周/月/年汇总分钟数（不含耳机型号与明细），随时可一键退出删除；② 更新日志与检查更新：只读获取公开版本信息，可在设置中关闭自动检查；③ 意见反馈：仅由您主动在 GitHub 审阅后提交；④ iCloud 备份：仅在手动开启时同步偏好至您个人 iCloud；⑤ 自定义云端 AI：默认关闭，仅当您自行配置终结点并主动发起分析或对话时，向指定终结点发送脱敏后的统计摘要、提问内容及当前服务商的近期对话历史，绝不上传原始健康明细，API Key 仅存于本机钥匙串。"
        ),
        SectionItem(
            id: "permissions",
            symbol: "hand.raised",
            titleKey: "系统权限使用边界",
            bodyKey: "Apple 健康仅申请只读权限且绝不修改健康库；蓝牙仅在前台查看设备时读取标准电量协议 (0x180F)；Face ID / Touch ID 与四位 PIN 加盐哈希仅存于本机 Keychain；动作与照片权限仅在开启雪球特效、保存海报或导入设备图时按需使用。"
        ),
        SectionItem(
            id: "control-medical",
            symbol: "checkmark.seal",
            titleKey: "数据控制权与非医疗声明",
            bodyKey: "您可随时清除本地导入记录、退出排行榜或卸载应用以彻底删除本机数据。WHO 暴露预算、高频听力测验、空间声场与健康关联分析仅供日常护耳参考，不构成医疗诊断。"
        ),
    ]
}

#if !os(watchOS)
/// iOS / iPadOS / macOS / visionOS 共用原生隐私声明页面。
struct PrivacyPolicyView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Label(L10n.text("本地优先 · 数据归您所有"), systemImage: "checkmark.shield.fill")
                        .font(.headline)
                        .foregroundStyle(Color.accentColor)
                    Text(L10n.text("PodHours / PodsStats 透明披露全平台数据读取、本地存储、可选联网与系统权限边界。"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                ForEach(PrivacyPolicyCatalog.sections) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: item.symbol)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.accentColor)
                            Text(L10n.text(item.titleKey))
                                .font(.headline)
                        }
                        Text(L10n.text(item.bodyKey))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                Button {
                    openURL(PrivacyPolicyCatalog.webURL)
                } label: {
                    Label(L10n.text("查看完整隐私声明"), systemImage: "arrow.up.right.square")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(16)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle(L10n.text("隐私声明"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
#else
/// watchOS 精简适配版隐私声明视图。
struct WatchPrivacyPolicyView: View {
    let language: String

    private func t(_ key: String) -> String { L10n.text(key, language: language) }

    var body: some View {
        List {
            ForEach(PrivacyPolicyCatalog.sections) { item in
                Section {
                    Text(t(item.bodyKey))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } header: {
                    Label(t(item.titleKey), systemImage: item.symbol)
                }
            }
        }
        .lineLimit(nil)
        .navigationTitle(t("隐私声明"))
    }
}
#endif
