import SwiftUI

private let releasesPage = URL(string: "https://github.com/Matrtex/PodHours/releases")!

struct AppRelease: Decodable, Identifiable {
    let tag: String
    let name: String?
    let notes: String?
    let published: Date?
    let draft: Bool
    let prerelease: Bool

    var id: String { tag }
    var version: String { tag.hasPrefix("v") ? String(tag.dropFirst()) : tag }
    var page: URL { releasesPage.appendingPathComponent("tag").appendingPathComponent(tag) }

    enum CodingKeys: String, CodingKey {
        case tag = "tag_name"
        case name
        case notes = "body"
        case published = "published_at"
        case draft, prerelease
    }
}

@MainActor
final class AppReleaseHistory: ObservableObject {
    @Published private(set) var releases: [AppRelease] = []
    @Published private(set) var loading = false
    @Published private(set) var failed = false
    private var lastChecked: Date?

    var available: AppRelease? {
        guard let installed = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            return nil
        }
        return releases.first { candidate in
            candidate.version.compare(installed, options: .numeric) == .orderedDescending
        }
    }

    func refresh(force: Bool = false) async {
        guard !loading else { return }
        if !force, let lastChecked, Date().timeIntervalSince(lastChecked) < 3600 { return }
        loading = true
        failed = false
        defer { loading = false }
        do {
            // 版本检查只读取公开发布记录，不附带 App 内的账号或健康数据。
            let endpoint = URL(string: "https://api.github.com/repos/Matrtex/PodHours/releases?per_page=20")!
            var request = URLRequest(url: endpoint)
            request.timeoutInterval = 12
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let records = try decoder.decode([AppRelease].self, from: data)
            releases = records.filter { !$0.draft && !$0.prerelease }
                .sorted { ($0.published ?? .distantPast) > ($1.published ?? .distantPast) }
            lastChecked = Date()
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }
}

struct AvailableReleaseBanner: View {
    @EnvironmentObject private var history: AppReleaseHistory
    @AppStorage("preferences.dismissedRelease") private var dismissed = ""

    var body: some View {
        if let available = history.available, available.tag != dismissed {
            HStack(alignment: .center, spacing: 8) {
                Link(destination: available.page) {
                    Label(L10n.format("新版本 %@ 可用", available.version), systemImage: "arrow.down.circle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                Button {
                    dismissed = available.tag
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(ListeningTheme.secondary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L10n.text("关闭"))
            }
            .listeningPanel(padding: 10)
        }
    }
}

struct AppReleaseHistoryView: View {
    @EnvironmentObject private var history: AppReleaseHistory

    var body: some View {
        ListeningPage(onRefresh: { await history.refresh(force: true) }) {
            AvailableReleaseBanner()
            if history.loading && history.releases.isEmpty {
                ProgressView().frame(maxWidth: .infinity, minHeight: 96)
            }
            if history.failed {
                ListeningEmptyState(title: L10n.text("无法读取版本记录"), symbol: "exclamationmark.circle")
                Button(L10n.text("重试")) { Task { await history.refresh(force: true) } }
                    .listeningActionStyle()
            }
            ForEach(history.releases) { release in
                releaseCard(release)
            }
            Link(destination: releasesPage) {
                Label(L10n.text("在 GitHub 查看版本记录"), systemImage: "arrow.up.right")
            }
        }
        .navigationTitle(L10n.text("版本记录"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await history.refresh() }
    }

    private func releaseCard(_ release: AppRelease) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(release.name ?? release.tag)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 10)
                if let date = release.published {
                    Text(Fmt.date(date)).font(.caption).foregroundStyle(ListeningTheme.secondary)
                }
            }
            if let notes = release.notes {
                let lines = notes.split(whereSeparator: \.isNewline)
                    .filter { !$0.hasPrefix("## ") }
                Text(lines.joined(separator: "\n"))
                    .font(.subheadline)
                    .foregroundStyle(ListeningTheme.secondary)
                    .textSelection(.enabled)
            }
            Link(destination: release.page) { Image(systemName: "arrow.up.right.square") }
                .accessibilityLabel(L10n.text("在 GitHub 查看版本记录"))
        }
        .listeningPanel()
    }
}
