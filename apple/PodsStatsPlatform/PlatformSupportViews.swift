import SwiftUI

struct PlatformFeedbackView: View {
    @Environment(\.openURL) private var openURL
    @State private var category: FeedbackCategory = .bug
    @State private var subject = ""
    @State private var detail = ""
    @State private var copiedFeedback = false

    private var environmentText: String {
        FeedbackHelper.environmentSummary()
    }

    private var issueURL: URL {
        FeedbackHelper.buildIssueURL(
            category: category,
            subject: subject,
            detail: detail,
            environment: environmentText
        )
    }

    var body: some View {
        Form {
            Section(L10n.text("当前运行环境")) {
                Text(environmentText)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            Section(L10n.text("问题描述与建议")) {
                Picker(L10n.text("反馈类型"), selection: $category) {
                    ForEach(FeedbackCategory.allCases) { item in
                        Text(item.localizedTitle).tag(item)
                    }
                }
                TextField(L10n.text("一句话概括遇到的问题或建议"), text: $subject)
                TextField(
                    L10n.text("描述复现步骤、现象或想添加的耳机型号；请勿附带原始健康导出包或参榜凭据。"),
                    text: $detail,
                    axis: .vertical
                )
                .lineLimit(4...8)
            }
            Section {
                HStack(spacing: 10) {
                    Button {
                        openURL(FeedbackHelper.issueBrowseURL)
                    } label: {
                        Label(L10n.text("浏览已有 Issue"), systemImage: "list.bullet")
                    }
                    Spacer()
                    Button {
                        let text = FeedbackHelper.buildMarkdownCopy(
                            category: category,
                            subject: subject,
                            detail: detail,
                            environment: environmentText
                        )
                        FeedbackHelper.copyToClipboard(text)
                        copiedFeedback = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copiedFeedback = false }
                    } label: {
                        Label(
                            L10n.text(copiedFeedback ? "已复制反馈内容" : "复制反馈模板"),
                            systemImage: copiedFeedback ? "checkmark" : "doc.on.doc"
                        )
                    }
                    Button {
                        openURL(issueURL)
                    } label: {
                        Label(L10n.text("在 GitHub 提交反馈"), systemImage: "arrow.up.right")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct PlatformReleaseHistoryView: View {
    @EnvironmentObject private var history: AppReleaseHistory
    @Environment(\.openURL) private var openURL
    @AppStorage(ReleaseHistoryDefaults.autoCheckUpdatesKey) private var autoCheckUpdates = true
    let language: String

    @State private var query = ""
    @State private var majorOnly = false
    @State private var copiedId: String?
    @State private var resolvingId: String?

    private var entries: [ChangelogItem] {
        history.mergedEntries(language: language, majorOnly: majorOnly, query: query)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.text("当前安装版本"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        HStack(spacing: 8) {
                            Text("PodsStats v\(history.installedVersion)")
                                .font(.headline.monospacedDigit())
                            Text(history.source.badgeText)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(history.source == .bundled ? Color.secondary : Color.accentColor)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background((history.source == .bundled ? Color.secondary : Color.accentColor).opacity(0.14), in: Capsule())
                        }
                    }
                    Spacer()
                    if let available = history.available {
                        Button {
                            guard resolvingId == nil else { return }
                            resolvingId = available.id
                            Task {
                                let target = await history.resolveDownloadURL(for: available)
                                resolvingId = nil
                                openURL(target)
                            }
                        } label: {
                            Label(L10n.format("新版本 %@ 可用", available.version), systemImage: "arrow.down.circle")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                        .disabled(resolvingId != nil)
                    }
                    Button {
                        Task { await history.refresh(force: true) }
                    } label: {
                        if history.loading {
                            ProgressView().controlSize(.small)
                        } else {
                            Label(L10n.text("检查更新"), systemImage: "arrow.clockwise")
                        }
                    }
                    .disabled(history.loading)
                }
                Toggle(L10n.text("进入 App 自动检查更新"), isOn: $autoCheckUpdates)
                    .font(.caption)
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField(L10n.text("搜索版本号或更新内容"), text: $query)
                        .textFieldStyle(.plain)
                        .autocorrectionDisabled()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))

                Picker(L10n.text("版本筛选"), selection: $majorOnly) {
                    Text(L10n.text("全部版本")).tag(false)
                    Text(L10n.text("大版本更新")).tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 210)
            }

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if entries.isEmpty {
                        Text(L10n.text("未找到匹配的更新记录。"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 32)
                    } else {
                        ForEach(entries) { entry in
                            releaseCard(entry)
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            HStack {
                if history.failed {
                    Label(L10n.text("未能联网获取 GitHub 发行版，当前显示随包内置的更新日志。"), systemImage: "wifi.slash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    openURL(ReleaseHistoryDefaults.releaseNotesPage)
                } label: {
                    Label(L10n.text("查看完整发行说明"), systemImage: "doc.plaintext")
                }
                Button {
                    openURL(ReleaseHistoryDefaults.releasesPage)
                } label: {
                    Label("GitHub Releases", systemImage: "arrow.up.right")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(16)
        .task { await history.refresh() }
    }

    private func releaseCard(_ entry: ChangelogItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("v\(entry.version)")
                    .font(.headline.monospacedDigit())
                Text(L10n.text(entry.isCurrent ? "当前版本" : (entry.isMajor ? "大版本" : "维护修复")))
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .foregroundStyle(entry.isCurrent ? Color.accentColor : Color.secondary)
                    .background((entry.isCurrent ? Color.accentColor : Color.secondary).opacity(0.15), in: Capsule())
                Spacer()
                if let date = entry.published {
                    Text(date.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text(entry.stage)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            Text(entry.title)
                .font(.subheadline.weight(.semibold))
            ForEach(Array(entry.bullets.enumerated()), id: \.offset) { _, line in
                HStack(alignment: .top, spacing: 8) {
                    Text("•").foregroundStyle(Color.accentColor)
                    Text(line)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
            HStack {
                Button {
                    let text = "PodsStats v\(entry.version)\n\(entry.title)\n" + entry.bullets.map { "- \($0)" }.joined(separator: "\n")
                    FeedbackHelper.copyToClipboard(text)
                    copiedId = entry.id
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        if copiedId == entry.id { copiedId = nil }
                    }
                } label: {
                    Label(L10n.text(copiedId == entry.id ? "已复制更新摘要" : "复制更新摘要"),
                          systemImage: copiedId == entry.id ? "checkmark" : "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                Spacer()
                if let assetURL = entry.assetURL {
                    Button {
                        guard resolvingId == nil else { return }
                        resolvingId = entry.id
                        Task {
                            let target = await history.resolveDownloadURL(assetURL: assetURL, fallbackPage: entry.page)
                            resolvingId = nil
                            openURL(target)
                        }
                    } label: {
                        Label(L10n.text("前往下载"), systemImage: "arrow.down.circle")
                            .font(.caption)
                    }
                    .disabled(resolvingId != nil)
                }
                Link(destination: entry.page) {
                    Label(L10n.text("在 GitHub 查看版本记录"), systemImage: "arrow.up.right")
                        .font(.caption)
                }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(entry.isCurrent ? Color.accentColor.opacity(0.45) : Color.secondary.opacity(0.16), lineWidth: 1)
        )
    }
}
