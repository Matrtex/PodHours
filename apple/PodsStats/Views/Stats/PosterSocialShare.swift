// 海报多平台直分享组件：支持探测本机已安装社交 App、Instagram Stories 官方直传、剪贴板高清图直写与系统分享回退。

import Photos
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 支持直连分享海报的社交平台定义。
enum PosterSharePlatform: String, CaseIterable, Identifiable {
    case wechat
    case xiaohongshu
    case weibo
    case qq
    case douyin
    case instagramStories
    case x
    case telegram
    case whatsapp

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wechat: return L10n.text("微信 / 朋友圈")
        case .xiaohongshu: return L10n.text("小红书")
        case .weibo: return L10n.text("微博")
        case .qq: return L10n.text("QQ")
        case .douyin: return L10n.text("抖音")
        case .instagramStories: return "Instagram"
        case .x: return "X"
        case .telegram: return "Telegram"
        case .whatsapp: return "WhatsApp"
        }
    }

    var symbol: String {
        switch self {
        case .wechat: return "message.fill"
        case .xiaohongshu: return "book.pages.fill"
        case .weibo: return "flame.fill"
        case .qq: return "bubble.left.and.bubble.right.fill"
        case .douyin: return "music.note"
        case .instagramStories: return "camera.aperture"
        case .x: return "at"
        case .telegram: return "paperplane.fill"
        case .whatsapp: return "phone.bubble.fill"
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
        case .whatsapp: return Color(red: 0.15, green: 0.83, blue: 0.40)
        }
    }

    /// 检测本机是否安装对应 App 的 URL Scheme。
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
        case .whatsapp: return "whatsapp://"
        }
    }

    @MainActor
    var isInstalled: Bool {
        guard let url = URL(string: probeScheme) else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    /// 已安装的平台优先排在前面，方便用户一眼点到手机里常用的社交应用。
    @MainActor
    static var prioritized: [PosterSharePlatform] {
        let installed = allCases.filter(\.isInstalled)
        let others = allCases.filter { !$0.isInstalled }
        return installed + others
    }

    func appLaunchURL(caption: String) -> URL? {
        let encoded = caption.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let shareLink = "https://podhours.daipai.dev/".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        switch self {
        case .wechat: return URL(string: "weixin://")
        case .xiaohongshu: return URL(string: "xhsdiscover://")
        case .weibo: return URL(string: "sinaweibo://sendweibo?content=\(encoded)")
        case .qq: return URL(string: "mqq://")
        case .douyin: return URL(string: "snssdk1128://")
        case .instagramStories: return URL(string: "instagram-stories://share?source_application=com.erdong97.podsstats")
        case .x: return URL(string: "twitter://post?message=\(encoded)")
        case .telegram: return URL(string: "tg://msg_url?url=\(shareLink)&text=\(encoded)")
        case .whatsapp: return URL(string: "whatsapp://send?text=\(encoded)")
        }
    }

    func webFallbackURL(caption: String) -> URL? {
        let encoded = caption.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let shareLink = "https://podhours.daipai.dev/".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        switch self {
        case .weibo:
            return URL(string: "https://service.weibo.com/share/share.php?url=\(shareLink)&title=\(encoded)")
        case .x:
            return URL(string: "https://x.com/intent/tweet?text=\(encoded)&url=\(shareLink)")
        case .telegram:
            return URL(string: "https://t.me/share/url?url=\(shareLink)&text=\(encoded)")
        default:
            return nil
        }
    }
}

/// 负责将海报高清图同步写入剪贴板/相册并拉起对应社交平台或系统原生分享面板。
@MainActor
enum PosterSocialDispatcher {
    static func copyPoster(data: Data) {
        UIPasteboard.general.setData(data, forPasteboardType: UTType.png.identifier)
    }

    static func share(
        to platform: PosterSharePlatform,
        data: Data,
        preview: UIImage,
        caption: String
    ) async -> String? {
        // 1. Instagram Stories 官方剪贴板直传协议（免 SDK 一键直进故事编辑页）
        if platform == .instagramStories, platform.isInstalled, let url = platform.appLaunchURL(caption: caption) {
            let item: [String: Any] = ["com.instagram.sharedSticker.backgroundImage": data]
            UIPasteboard.general.setItems(
                [item],
                options: [.expirationDate: Date().addingTimeInterval(300)]
            )
            _ = await UIApplication.shared.open(url)
            return nil
        }

        // 2. 始终先把高清 PNG 写入剪贴板；若已授相册写入权限，对微信/小红书/抖音/QQ 顺手存一份方便选图
        copyPoster(data: data)
        var savedToPhotos = false
        if [.wechat, .xiaohongshu, .douyin, .qq].contains(platform) {
            let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
            if status == .authorized || status == .limited {
                savedToPhotos = await saveQuietlyToPhotos(data: data)
            }
        }

        // 3. 已安装对应 App 时优先直跳目标平台
        if platform.isInstalled, let url = platform.appLaunchURL(caption: caption) {
            _ = await UIApplication.shared.open(url)
            return savedToPhotos
                ? L10n.format("高清海报已复制到剪贴板并存入相册，正在打开 %@。", platform.title)
                : L10n.format("高清海报已复制到剪贴板，正在打开 %@，可直接粘贴发送。", platform.title)
        }

        // 4. 支持网页发帖的平台（微博 / X / Telegram）回退到网页发布页
        if let webURL = platform.webFallbackURL(caption: caption) {
            _ = await UIApplication.shared.open(webURL)
            return L10n.format("高清海报已复制到剪贴板，已在浏览器打开 %@。", platform.title)
        }

        // 5. 未安装目标 App 且无网页入口时，直接呼起系统原生分享面板（支持 AirDrop 及全部系统分享扩展）
        presentSystemShareSheet(preview: preview, caption: caption)
        return nil
    }

    static func presentSystemShareSheet(preview: UIImage, caption: String) {
        let items: [Any] = caption.isEmpty ? [preview] : [preview, caption]
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        guard let top = topViewController() else { return }
        if let popover = vc.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.maxY - 64, width: 1, height: 1)
        }
        top.present(vc, animated: true)
    }

    private static func saveQuietlyToPhotos(data: Data) async -> Bool {
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let req = PHAssetCreationRequest.forAsset()
                req.addResource(with: .photo, data: data, options: nil)
            }
            return true
        } catch {
            return false
        }
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let root = scenes.first(where: { $0.activationState == .foregroundActive })?.windows.first(where: \.isKeyWindow)?.rootViewController
            ?? scenes.first?.windows.first?.rootViewController
        var current = root
        while let presented = current?.presentedViewController {
            current = presented
        }
        return current
    }
}

/// 嵌入海报操作区的横向多平台直分享条。
struct PosterSocialShareStrip: View {
    let imageData: Data
    let preview: UIImage
    let caption: String
    let onNotice: (String) -> Void

    var body: some View {
        let platforms = PosterSharePlatform.prioritized
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.text("直接分享到平台"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ListeningTheme.secondary)
                Spacer()
                Button {
                    PosterSocialDispatcher.copyPoster(data: imageData)
                    onNotice(L10n.text("高清海报已复制到剪贴板，可直接粘贴到任意应用。"))
                } label: {
                    Label(L10n.text("复制海报"), systemImage: "doc.on.doc")
                        .font(.caption2.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(ListeningTheme.accent)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(platforms) { platform in
                        Button {
                            Task {
                                if let msg = await PosterSocialDispatcher.share(
                                    to: platform,
                                    data: imageData,
                                    preview: preview,
                                    caption: caption
                                ) {
                                    onNotice(msg)
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: platform.symbol)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(platform.tint)
                                Text(platform.title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(ListeningTheme.text)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .listeningGlassControl(tint: platform.tint, selected: platform.isInstalled, interactive: true)
                        }
                        .buttonStyle(ListeningPressStyle())
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}

/// 供年度报告等单页海报复用的独立多平台直分享弹窗。
struct PosterQuickShareSheet: View {
    let imageData: Data
    let preview: UIImage
    let title: String
    let caption: String
    @Environment(\.dismiss) private var dismiss
    @State private var notice: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(uiImage: preview)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: .black.opacity(0.28), radius: 14, y: 6)

                PosterSocialShareStrip(imageData: imageData, preview: preview, caption: caption) { msg in
                    notice = msg
                }

                if let notice {
                    Text(notice)
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                ShareLink(item: ReportImage(data: imageData), preview: SharePreview(title, image: Image(uiImage: preview))) {
                    Label(L10n.text("更多系统分享"), systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle(prominent: true)
            }
            .padding(20)
            .navigationTitle(L10n.text("分享海报"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                }
            }
        }
    }
}
