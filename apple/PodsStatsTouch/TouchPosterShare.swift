// iPod touch (iOS 15.0+) 原生高清海报绘制器与多平台直分享工具。

import Photos
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// iPod touch 支持直分享的社交平台清单。
enum TouchSharePlatform: String, CaseIterable, Identifiable {
    case wechat, xiaohongshu, weibo, qq, douyin, instagramStories, x, telegram

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wechat: return "微信"
        case .xiaohongshu: return "小红书"
        case .weibo: return "微博"
        case .qq: return "QQ"
        case .douyin: return "抖音"
        case .instagramStories: return "Instagram"
        case .x: return "X"
        case .telegram: return "Telegram"
        }
    }

    var tint: Color {
        switch self {
        case .wechat: return Color(red: 0.03, green: 0.76, blue: 0.38)
        case .xiaohongshu: return Color(red: 1.00, green: 0.14, blue: 0.26)
        case .weibo: return Color(red: 0.90, green: 0.09, blue: 0.18)
        case .qq: return Color(red: 0.07, green: 0.72, blue: 0.96)
        case .douyin: return Color(red: 1.00, green: 0.17, blue: 0.33)
        case .instagramStories: return Color(red: 0.88, green: 0.19, blue: 0.42)
        case .x: return Color(red: 0.11, green: 0.61, blue: 0.94)
        case .telegram: return Color(red: 0.13, green: 0.62, blue: 0.85)
        }
    }

    var probeScheme: String {
        switch self {
        case .wechat: return "weixin://"
        case .xiaohongshu: return "xhsdiscover://"
        case .weibo: return "sinaweibo://"
        case .qq: return "mqq://"
        case .douyin: return "snssdk1128://"
        case .instagramStories: return "instagram-stories://share"
        case .x: return "twitter://"
        case .telegram: return "tg://"
        }
    }

    @MainActor
    var isInstalled: Bool {
        guard let url = URL(string: probeScheme) else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    func launchURL(caption: String) -> URL? {
        let enc = caption.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let link = "https://podhours.daipai.dev/".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        switch self {
        case .wechat: return URL(string: "weixin://")
        case .xiaohongshu: return URL(string: "xhsdiscover://")
        case .weibo: return URL(string: "sinaweibo://sendweibo?content=\(enc)")
        case .qq: return URL(string: "mqq://")
        case .douyin: return URL(string: "snssdk1128://")
        case .instagramStories: return URL(string: "instagram-stories://share?source_application=com.erdong97.podsstats.touch")
        case .x: return URL(string: "twitter://post?message=\(enc)")
        case .telegram: return URL(string: "tg://msg_url?url=\(link)&text=\(enc)")
        }
    }

    func webURL(caption: String) -> URL? {
        let enc = caption.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let link = "https://podhours.daipai.dev/".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        switch self {
        case .weibo: return URL(string: "https://service.weibo.com/share/share.php?url=\(link)&title=\(enc)")
        case .x: return URL(string: "https://x.com/intent/tweet?text=\(enc)&url=\(link)")
        case .telegram: return URL(string: "https://t.me/share/url?url=\(link)&text=\(enc)")
        default: return nil
        }
    }
}

/// 纯 iOS 15 兼容的高清 9:16 聆听海报渲染与社交分发器（使用 UIGraphicsImageRenderer，零 iOS 16 API 依赖）。
@MainActor
enum TouchPosterRenderer {
    static func renderPoster(combined: DeviceStats, topDevice: String, accent: UIColor) -> UIImage {
        let size = CGSize(width: 900, height: 1600)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            let bgColors = [
                UIColor(red: 0.06, green: 0.11, blue: 0.18, alpha: 1).cgColor,
                UIColor(red: 0.04, green: 0.06, blue: 0.10, alpha: 1).cgColor,
            ] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0, 1]) {
                cg.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }

            let titleAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 34, weight: .semibold),
                .foregroundColor: accent,
            ]
            NSString(string: "PodsStats · iPod touch").draw(at: CGPoint(x: 72, y: 92), withAttributes: titleAttr)

            let hours = Int(combined.totalSeconds) / 3600
            let mins = (Int(combined.totalSeconds) % 3600) / 60
            let heroText = "\(hours)h \(mins)m"
            let heroAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 122, weight: .heavy),
                .foregroundColor: UIColor.white,
            ]
            NSString(string: heroText).draw(at: CGPoint(x: 72, y: 200), withAttributes: heroAttr)

            let subAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 34, weight: .medium),
                .foregroundColor: UIColor(white: 0.84, alpha: 1),
            ]
            let lines = [
                "活跃天数：\(combined.activeDayCount) 天 · 聆听 \(combined.sessionCount) 次",
                String(format: "平均音量：%.1f dB(A) · 高音量占比 %.0f%%", combined.avgDb, combined.ge80Percent),
                "主力耳机：\(topDevice.isEmpty ? "有线 / 蓝牙耳机" : topDevice)",
            ]
            for (idx, line) in lines.enumerated() {
                NSString(string: line).draw(at: CGPoint(x: 72, y: 400 + CGFloat(idx) * 62), withAttributes: subAttr)
            }

            // 绘制 24 小时音量时段条形图
            let chartRect = CGRect(x: 72, y: 690, width: size.width - 144, height: 340)
            let maxHour = max(1.0, (0..<24).map { combined.library.hourlyTotals[$0, default: 0] }.max() ?? 1)
            let step = chartRect.width / 24.0
            for h in 0..<24 {
                let sec = combined.library.hourlyTotals[h, default: 0]
                let barH = max(12.0, chartRect.height * CGFloat(sec / maxHour))
                let barRect = CGRect(x: chartRect.minX + CGFloat(h) * step + 4, y: chartRect.maxY - barH, width: step - 8, height: barH)
                accent.withAlphaComponent(sec > 0 ? 0.9 : 0.2).setFill()
                UIBezierPath(roundedRect: barRect, cornerRadius: 6).fill()
            }

            let footAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 28, weight: .medium),
                .foregroundColor: UIColor(white: 0.62, alpha: 1),
            ]
            NSString(string: "podhours.daipai.dev · 原始健康数据仅在本机解析").draw(at: CGPoint(x: 72, y: 1470), withAttributes: footAttr)
        }
    }

    static func share(image: UIImage, to platform: TouchSharePlatform, caption: String) async -> String? {
        guard let data = image.pngData() else { return "无法生成海报图片。" }
        if platform == .instagramStories, platform.isInstalled, let url = platform.launchURL(caption: caption) {
            UIPasteboard.general.setItems([["com.instagram.sharedSticker.backgroundImage": data]],
                                          options: [.expirationDate: Date().addingTimeInterval(300)])
            _ = await UIApplication.shared.open(url)
            return nil
        }
        UIPasteboard.general.setData(data, forPasteboardType: UTType.png.identifier)
        if platform.isInstalled, let url = platform.launchURL(caption: caption) {
            _ = await UIApplication.shared.open(url)
            return "高清海报已复制到剪贴板，正在打开 \(platform.title)。"
        }
        if let web = platform.webURL(caption: caption) {
            _ = await UIApplication.shared.open(web)
            return "高清海报已复制到剪贴板，已打开 \(platform.title) 发布页。"
        }
        presentSystemShare(image: image, caption: caption)
        return nil
    }

    static func presentSystemShare(image: UIImage, caption: String) {
        let vc = UIActivityViewController(activityItems: [image, caption], applicationActivities: nil)
        guard let top = topController() else { return }
        top.present(vc, animated: true)
    }

    private static func topController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var cur = scenes.first?.windows.first(where: \.isKeyWindow)?.rootViewController ?? scenes.first?.windows.first?.rootViewController
        while let next = cur?.presentedViewController { cur = next }
        return cur
    }
}

/// iPod touch 海报预览与多平台直分享面板。
struct TouchPosterSheet: View {
    let combined: DeviceStats
    let topDevice: String
    let theme: TouchTheme
    @Environment(\.presentationMode) private var presentation
    @State private var notice: String?

    var body: some View {
        let poster = TouchPosterRenderer.renderPoster(combined: combined, topDevice: topDevice, accent: theme.uiAccent)
        let caption = "🎧 我的 PodsStats (iPod touch) 累计聆听 \(formatTouchHM(combined.totalSeconds)) · 活跃 \(combined.activeDayCount) 天 #PodHours"
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    Image(uiImage: poster)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 280)
                        .cornerRadius(14)

                    Text("直接分享到平台")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(TouchSharePlatform.allCases) { platform in
                            Button {
                                Task {
                                    notice = await TouchPosterRenderer.share(image: poster, to: platform, caption: caption)
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Circle().fill(platform.tint).frame(width: 8, height: 8)
                                    Text(platform.title).font(.caption.weight(.semibold)).foregroundColor(theme.text)
                                    Spacer()
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(theme.card)
                                .cornerRadius(10)
                            }
                        }
                    }

                    if let notice {
                        Text(notice).font(.caption2).foregroundColor(theme.muted).frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        TouchPosterRenderer.presentSystemShare(image: poster, caption: caption)
                    } label: {
                        Label("更多系统分享", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .background(theme.accent)
                    .foregroundColor(theme.isLight ? .white : .black)
                    .cornerRadius(12)
                }
                .padding(14)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("分享海报")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { presentation.wrappedValue.dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
