// 应用内在线版本检查与更新日志状态管理。

import SwiftUI

struct AvailableReleaseBanner: View {
    @EnvironmentObject private var history: AppReleaseHistory
    @Environment(\.openURL) private var openURL
    @AppStorage("preferences.dismissedRelease") private var dismissed = ""
    @State private var resolvingDownload = false

    var body: some View {
        if let available = history.available, available.tag != dismissed {
            HStack(alignment: .center, spacing: 8) {
                Button {
                    guard !resolvingDownload else { return }
                    resolvingDownload = true
                    Task {
                        let target = await history.resolveDownloadURL(for: available)
                        resolvingDownload = false
                        openURL(target)
                    }
                } label: {
                    HStack(spacing: 8) {
                        if resolvingDownload {
                            ProgressView().controlSize(.small)
                        }
                        Label(L10n.format("新版本 %@ 可用", available.version), systemImage: "arrow.down.circle")
                            .font(.subheadline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)
                .disabled(resolvingDownload)
                Button {
                    dismissed = available.tag
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(ListeningCircleButtonStyle(size: 32))
                .accessibilityLabel(L10n.text("关闭"))
            }
            .listeningPanel(padding: 10)
        }
    }
}

struct AppReleaseHistoryView: View {
    @EnvironmentObject private var history: AppReleaseHistory
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.openURL) private var openURL
    @State private var query = ""
    @State private var majorOnly = false
    @State private var copiedId: String?
    @State private var resolvingId: String?

    private var items: [ChangelogItem] {
        history.mergedEntries(language: preferences.resolvedLanguage, majorOnly: majorOnly, query: query)
    }

    var body: some View {
        ListeningPage(onRefresh: { await history.refresh(force: true) }, wallpaper: .profile) {
            AvailableReleaseBanner()
            summaryBanner
            filterControls

            if history.loading && history.releases.isEmpty {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(L10n.text("正在检查 GitHub 最新发行版…"))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .listeningPanel(padding: 10)
            }

            if items.isEmpty {
                ListeningEmptyState(title: L10n.text("未找到匹配的更新记录。"), symbol: "doc.text.magnifyingglass")
            } else {
                ForEach(items) { entry in
                    releaseCard(entry)
                }
            }

            footerActions
        }
        .navigationTitle(L10n.text("更新日志"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await history.refresh() }
    }

    private var summaryBanner: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.text("当前安装版本"))
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
                HStack(spacing: 8) {
                    Text("PodsStats v\(history.installedVersion)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(ListeningTheme.text)
                    Text(history.source.badgeText)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(history.source == .bundled ? ListeningTheme.secondary : ListeningTheme.mint)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            (history.source == .bundled ? ListeningTheme.secondary : ListeningTheme.mint).opacity(0.14),
                            in: Capsule()
                        )
                }
            }
            Spacer(minLength: 10)
            Button {
                Task { await history.refresh(force: true) }
            } label: {
                if history.loading {
                    ProgressView()
                } else {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .buttonStyle(ListeningCircleButtonStyle(size: 36))
            .disabled(history.loading)
            .accessibilityLabel(L10n.text("检查更新"))
        }
        .listeningPanel(padding: 14)
    }

    private var filterControls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(ListeningTheme.secondary)
                    .accessibilityHidden(true)
                TextField(L10n.text("搜索版本号或更新内容"), text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    .accessibilityLabel(L10n.text("清除"))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

            Picker(L10n.text("版本筛选"), selection: $majorOnly) {
                Text(L10n.text("全部版本")).tag(false)
                Text(L10n.text("大版本更新")).tag(true)
            }
            .listeningSegmentedPicker()
        }
    }

    private func releaseCard(_ entry: ChangelogItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                Text("v\(entry.version)")
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundStyle(ListeningTheme.text)
                    .accessibilityAddTraits(.isHeader)

                Text(L10n.text(entry.isCurrent ? "当前版本" : (entry.isMajor ? "大版本" : "维护修复")))
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .foregroundStyle(entry.isCurrent ? ListeningTheme.mint : ListeningTheme.secondary)
                    .background(
                        (entry.isCurrent ? ListeningTheme.mint : ListeningTheme.secondary).opacity(0.16),
                        in: Capsule()
                    )

                Spacer(minLength: 8)

                if let date = entry.published {
                    Text(Fmt.date(date)).font(.caption).foregroundStyle(ListeningTheme.secondary)
                } else {
                    Text(entry.stage).font(.caption.monospacedDigit()).foregroundStyle(ListeningTheme.secondary)
                }
            }

            Text(entry.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ListeningTheme.text)

            if !entry.bullets.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(entry.bullets.enumerated()), id: \.offset) { _, line in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(entry.isCurrent ? ListeningTheme.mint : ListeningTheme.accent)
                                .frame(width: 5, height: 5)
                                .padding(.top, 6)
                                .accessibilityHidden(true)
                            Text(line)
                                .font(.footnote)
                                .foregroundStyle(ListeningTheme.secondary)
                                .textSelection(.enabled)
                        }
                    }
                }
            }

            HStack(spacing: 12) {
                Button {
                    let markdown = "PodsStats v\(entry.version)\n\(entry.title)\n" + entry.bullets.map { "- \($0)" }.joined(separator: "\n")
                    FeedbackHelper.copyToClipboard(markdown)
                    copiedId = entry.id
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        if copiedId == entry.id { copiedId = nil }
                    }
                } label: {
                    Label(
                        L10n.text(copiedId == entry.id ? "已复制更新摘要" : "复制更新摘要"),
                        systemImage: copiedId == entry.id ? "checkmark" : "doc.on.doc"
                    )
                    .font(.caption.weight(.medium))
                }
                .foregroundStyle(copiedId == entry.id ? ListeningTheme.mint : ListeningTheme.secondary)

                Spacer(minLength: 8)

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
                            .font(.caption.weight(.medium))
                    }
                    .disabled(resolvingId != nil)
                }

                Link(destination: entry.page) {
                    Label(L10n.text("在 GitHub 查看版本记录"), systemImage: "arrow.up.right")
                        .font(.caption.weight(.medium))
                }
            }
            .padding(.top, 2)
        }
        .listeningPanel()
    }

    private var footerActions: some View {
        VStack(alignment: .leading, spacing: 10) {
            if history.failed {
                HStack(spacing: 8) {
                    Image(systemName: "wifi.slash")
                        .foregroundStyle(ListeningTheme.secondary)
                    Text(L10n.text("未能联网获取 GitHub 发行版，当前显示随包内置的更新日志。"))
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }
            HStack(spacing: 12) {
                Link(destination: ReleaseHistoryDefaults.releaseNotesPage) {
                    Label(L10n.text("查看完整发行说明"), systemImage: "doc.plaintext")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle()

                Link(destination: ReleaseHistoryDefaults.releasesPage) {
                    Label("GitHub Releases", systemImage: "arrow.up.right")
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle(prominent: true)
            }
        }
        .listeningPanel(padding: 14)
    }
}
