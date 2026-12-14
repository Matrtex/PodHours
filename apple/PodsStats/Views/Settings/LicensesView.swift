import SwiftUI

/// 应用内开源许可、系统权限边界、商标与非医疗免责声明页
struct LicensesView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        ListeningPage(wallpaper: .profile) {
            ListeningHeading(title: L10n.text("开源许可与声明"))

            VStack(alignment: .leading, spacing: 12) {
                sectionHeader("PodsStats / PodHours 许可范围", symbol: "checkmark.seal", tint: ListeningTheme.mint)
                Text(L10n.text("本项目原创重构与新增代码基于非商业使用协议（Non-Commercial License）发布（Copyright © 2026 Matrtex），严禁任何形式的商业用途，仅限个人学习、研究与非营利自用。基于 erdong97/podhours-local 持续重构扩展；内置第三方开源组件沿用各自原始许可协议。"))
                    .font(.subheadline)
                    .foregroundStyle(ListeningTheme.secondary)
                if let url = URL(string: "https://github.com/Matrtex/PodHours/blob/main/LICENSE") {
                    Button {
                        openURL(url)
                    } label: {
                        Label(L10n.text("查看完整许可证全文"), systemImage: "arrow.up.right.square")
                    }
                    .listeningActionStyle()
                }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 12) {
                sectionHeader("系统权限与本地隐私边界", symbol: "hand.raised", tint: ListeningTheme.blue)
                permissionItem("Apple 健康（只读）", detail: "仅读取您勾选授权的「耳机音频暴露」与关联健康指标并在本机计算，绝不写入或上传健康明细。")
                Divider()
                permissionItem("蓝牙（仅前台使用）", detail: "仅在打开设备页面时检测支持标准蓝牙 GATT 电池协议 (0x180F) 的外设电量，不在后台扫描定位。")
                Divider()
                permissionItem("动作与健身 / 照片", detail: "仅用于开启雪球倾斜特效或耳机头部动作检测，及您主动保存海报与自定义本地设备照片时使用。")
                Divider()
                permissionItem("系统识别与应用锁", detail: "Face ID / Touch ID 与四位数字 PIN 仅存放于本机 Keychain，不离开您的设备。")
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 12) {
                sectionHeader("第三方开源组件", symbol: "shippingbox", tint: ListeningTheme.amber)
                licenseRow("ZIPFoundation", license: "MIT License", desc: "用于在本地安全解压您主动导入的 Apple 健康 export.zip。")
                Divider()
                licenseRow("llama.cpp (ggml-org)", license: "MIT License", desc: "支持在受支持设备本机离线加载 GGUF 模型生成文字总结，无任何外部推理接口。")
                Divider()
                licenseRow("@zip.js/zip.js · saxes · xmlchars · Lucide", license: "BSD-3 / ISC / MIT", desc: "网页端及桌面端本地解析与图标库支持，所有健康解析均在本地浏览器沙箱完成。")
                Divider()
                licenseRow("Site Christmas Tree (eliohead)", license: "MIT License", desc: "圣诞夜主题中全端共享的开源圣诞树插画素材（slim-elegant 样式）。")
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 12) {
                sectionHeader("商标归属与免责声明", symbol: "exclamationmark.triangle", tint: ListeningTheme.rose)
                Text(L10n.text("• 商标声明：PodHours / PodsStats 不隶属于 Apple Inc.。AirPods、Apple Watch 为 Apple Inc. 的商标；设备目录中收录的 1,777 款品牌系列型号（如 Apple、Sony、Bose、Huawei、Marshall、Sennheiser 等）商标及外观均归原厂商所有，仅作本地识别辅助，不存在官方联名或背书。"))
                    .font(.footnote)
                    .foregroundStyle(ListeningTheme.secondary)
                Text(L10n.text("• 隐私与非医疗声明：所有健康数据均在本机解析，绝不上传原文件（仅主动参与公开排行时提交昵称与汇总时长），亦不使用第三方追踪统计或 Cookie。WHO 安全参考模型与声场/扫频测验仅作日常护耳参考，不构成医疗诊断。"))
                    .font(.footnote)
                    .foregroundStyle(ListeningTheme.secondary)
            }
            .listeningPanel()
        }
        .navigationTitle(L10n.text("开源许可与声明"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sectionHeader(_ title: String, symbol: String, tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            Text(L10n.text(title))
                .listeningSectionHeading()
        }
    }

    private func permissionItem(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L10n.text(title)).font(.subheadline.weight(.semibold))
            Text(L10n.text(detail)).font(.caption).foregroundStyle(ListeningTheme.secondary)
        }
    }

    private func licenseRow(_ name: String, license: String, desc: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name).font(.subheadline.weight(.semibold))
                Spacer()
                Text(license)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(ListeningTheme.accent.opacity(0.14), in: Capsule())
                    .foregroundStyle(ListeningTheme.accent)
            }
            Text(L10n.text(desc)).font(.caption).foregroundStyle(ListeningTheme.secondary)
        }
    }
}
