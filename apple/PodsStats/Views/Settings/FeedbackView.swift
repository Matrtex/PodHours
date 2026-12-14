// 应用内意见反馈页与预填 GitHub Issues 跳转。

import ImageIO
import PhotosUI
import SwiftUI
import UIKit

private struct FeedbackPreviewItem: Identifiable {
    let id = UUID()
    let shareable: ReportImage
    let image: UIImage
}

struct FeedbackView: View {
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.openURL) private var openURL
    @ObservedObject private var logger = DiagnosticsLogger.shared

    @State private var category: FeedbackCategory
    @State private var subject = ""
    @State private var detail = ""
    @State private var includeDiagnostics: Bool
    @State private var copiedFeedback = false
    @State private var photos: [PhotosPickerItem] = []
    @State private var previews: [FeedbackPreviewItem] = []
    @State private var photoErrors = false

    init(initialCategory: FeedbackCategory = .bug, includeDiagnosticsByDefault: Bool = false) {
        _category = State(initialValue: initialCategory)
        _includeDiagnostics = State(initialValue: includeDiagnosticsByDefault)
    }

    private var environmentText: String {
        FeedbackHelper.environmentSummary()
    }

    private var diagnosticsExcerpt: String? {
        includeDiagnostics ? logger.feedbackExcerpt(preferences: preferences) : nil
    }

    private var issueURL: URL {
        FeedbackHelper.buildIssueURL(
            category: category,
            subject: subject,
            detail: detail,
            environment: environmentText,
            diagnosticsExcerpt: diagnosticsExcerpt
        )
    }

    var body: some View {
        ListeningPage(wallpaper: .profile) {
            VStack(alignment: .leading, spacing: 0) {
                ListeningSettingsRow {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.text("当前运行环境"))
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                        Text(environmentText)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(ListeningTheme.text)
                            .textSelection(.enabled)
                    }
                }
                ListeningSettingsDivider()
                ListeningGlassMenuPicker(
                    title: L10n.text("反馈类型"),
                    selection: $category,
                    options: FeedbackCategory.allCases
                ) { $0.localizedTitle }
                ListeningSettingsDivider()
                ListeningSettingsToggle(
                    title: L10n.text("附带匿名诊断摘要"),
                    subtitle: L10n.text("仅含温控、内存、耗时与近期运行流水，不含健康隐私记录"),
                    isOn: $includeDiagnostics
                )
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.text("问题描述与建议")).listeningSectionHeading()

                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.text("问题标题"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ListeningTheme.secondary)
                    TextField(L10n.text("一句话概括遇到的问题或建议"), text: $subject)
                        .textFieldStyle(.plain)
                        .listeningFrostInput()
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.text("详细描述"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ListeningTheme.secondary)
                    TextField(
                        L10n.text("描述复现步骤、现象或想添加的耳机型号；请勿附带原始健康导出包或参榜凭据。"),
                        text: $detail,
                        axis: .vertical
                    )
                    .lineLimit(4...8)
                    .textFieldStyle(.plain)
                    .listeningFrostInput()
                }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Text(L10n.text("反馈截图（可选）")).listeningSectionHeading()
                    Spacer()
                }
                Text(L10n.text("先预览截图并遮盖个人信息，再到 GitHub 提交反馈。"))
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
                PhotosPicker(selection: $photos, maxSelectionCount: 6, matching: .images) {
                    Label(L10n.text("选择反馈截图"), systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle()

                if !previews.isEmpty {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
                        ForEach(Array(previews.enumerated()), id: \.element.id) { index, item in
                            ShareLink(item: item.shareable, preview: SharePreview(L10n.text("反馈截图"), image: Image(uiImage: item.image))) {
                                Image(uiImage: item.image).resizable().scaledToFit()
                                    .frame(height: 100)
                                    .frame(maxWidth: .infinity)
                                    .background(ListeningTheme.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .accessibilityLabel(L10n.format("反馈截图 %lld", Int64(index + 1)))
                        }
                    }
                }
                if photoErrors {
                    Text(L10n.text("部分截图无法读取。"))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.warning)
                }
            }
            .listeningPanel()

            VStack(alignment: .leading, spacing: 10) {
                Button {
                    openURL(issueURL)
                } label: {
                    Label(L10n.text("在 GitHub 提交反馈"), systemImage: "arrow.up.right")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle(prominent: true)

                HStack(spacing: 10) {
                    Button {
                        let text = FeedbackHelper.buildMarkdownCopy(
                            category: category,
                            subject: subject,
                            detail: detail,
                            environment: environmentText,
                            diagnosticsExcerpt: diagnosticsExcerpt
                        )
                        FeedbackHelper.copyToClipboard(text)
                        copiedFeedback = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedFeedback = false }
                    } label: {
                        Label(
                            L10n.text(copiedFeedback ? "已复制反馈内容" : "复制反馈模板"),
                            systemImage: copiedFeedback ? "checkmark" : "doc.on.doc"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .listeningActionStyle()

                    Button {
                        openURL(FeedbackHelper.issueBrowseURL)
                    } label: {
                        Label(L10n.text("浏览已有 Issue"), systemImage: "list.bullet")
                            .frame(maxWidth: .infinity)
                    }
                    .listeningActionStyle()
                }
            }
            .listeningPanel()
        }
        .navigationTitle(L10n.text("意见反馈"))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: photos) {
            // 将缩略图生成、PNG 编码与显示预解码移出主线程，避免选图和输入时卡顿
            var loaded: [FeedbackPreviewItem] = []
            photoErrors = false
            for photo in photos {
                do {
                    try Task.checkCancellation()
                    guard let data = try await photo.loadTransferable(type: Data.self) else {
                        photoErrors = true
                        continue
                    }
                    let decoded: (Data, UIImage)? = await Task.detached(priority: .userInitiated) {
                        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                                kCGImageSourceCreateThumbnailFromImageAlways: true,
                                kCGImageSourceCreateThumbnailWithTransform: true,
                                kCGImageSourceThumbnailMaxPixelSize: 960
                              ] as CFDictionary) else {
                            return nil
                        }
                        let uiImage = UIImage(cgImage: thumbnail)
                        guard let png = uiImage.pngData() else { return nil }
                        return (png, uiImage)
                    }.value
                    guard let (png, uiImage) = decoded else {
                        photoErrors = true
                        continue
                    }
                    let readyImage = await uiImage.byPreparingForDisplay() ?? uiImage
                    loaded.append(FeedbackPreviewItem(shareable: ReportImage(data: png), image: readyImage))
                } catch is CancellationError {
                    return
                } catch {
                    photoErrors = true
                }
            }
            if !Task.isCancelled { previews = loaded }
        }
    }
}
