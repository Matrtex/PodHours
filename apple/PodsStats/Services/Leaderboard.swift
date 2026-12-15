// iOS 公开排行榜客户端（匿名凭据、周期提交与自动同步）。

import Security
import SwiftUI

private struct LeaderboardEntry: Decodable {
    let rank: Int
    let nickname: String
    let minutes: Int
}

private struct LeaderboardBoard: Decodable {
    let period: String
    let entries: [LeaderboardEntry]
}

struct CloudListeningInsights: Decodable {
    struct Period: Decodable {
        let period: String
        let participants: Int
        let averageMinutes: Double?
        let medianMinutes: Double?
        let p90Minutes: Int?
    }

    let periods: [String: Period]

    static func fetch() async throws -> Self {
        try await LeaderboardAPI.insights()
    }

    func localSeconds(for key: String, in stats: DeviceStats, now: Date = .now) -> Double? {
        guard let scope = LeaderboardScope(rawValue: key) else { return nil }
        let engine = StatsEngine(timeZone: TimeZone(secondsFromGMT: 0)!)
        let (period, start) = scope.period(now: now, engine: engine)
        guard periods[key]?.period == period, now > start, let last = stats.last, last > start else { return nil }
        return engine.seconds(for: stats, in: start..<now, includeGaps: false, includeManual: false)
    }
}

private struct LeaderboardMembership: Decodable {
    let period: String
    let entry: LeaderboardEntry?
}

private struct LeaderboardResult: Encodable, Equatable {
    let period: String
    let minutes: Int
}

private struct LeaderboardSubmission: Encodable, Equatable {
    let nickname: String
    let results: [String: LeaderboardResult]

    init(nickname: String, stats: DeviceStats, now: Date = Date()) {
        self.nickname = nickname
        let engine = StatsEngine(timeZone: TimeZone(secondsFromGMT: 0)!)
        results = Dictionary(uniqueKeysWithValues: LeaderboardScope.allCases.map { scope in
            let (period, start) = scope.period(now: now, engine: engine)
            let seconds = engine.seconds(for: stats, in: start..<now, includeGaps: false, includeManual: false)
            return (scope.rawValue, LeaderboardResult(period: period, minutes: Int(seconds / 60)))
        })
    }
}

private enum LeaderboardScope: String, CaseIterable, Identifiable {
    case week, month, year
    var id: Self { self }

    var title: String {
        switch self {
        case .week: return L10n.text("周榜")
        case .month: return L10n.text("月榜")
        case .year: return L10n.text("年榜")
        }
    }

    func period(now: Date, engine: StatsEngine) -> (String, Date) {
        switch self {
        case .week:
            var calendar = Calendar(identifier: .iso8601)
            calendar.timeZone = engine.calendar.timeZone
            let parts = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
            return (String(format: "%04d-W%02d", parts.yearForWeekOfYear!, parts.weekOfYear!),
                    calendar.dateInterval(of: .weekOfYear, for: now)!.start)
        case .month:
            let start = engine.calendar.dateInterval(of: .month, for: now)!.start
            return (String(engine.dayKey(start).prefix(7)), start)
        case .year:
            let start = engine.calendar.dateInterval(of: .year, for: now)!.start
            return (String(engine.dayKey(start).prefix(4)), start)
        }
    }
}

private enum LeaderboardError: LocalizedError {
    case unavailable, invalidSubmission, periodChanged, credential

    var errorDescription: String? {
        switch self {
        case .unavailable: return L10n.text("暂时无法连接排行榜，请稍后重试。")
        case .invalidSubmission: return L10n.text("请检查昵称和当月聆听时长。")
        case .periodChanged: return L10n.text("榜单月份已切换，请刷新后重试。")
        case .credential: return L10n.text("无法访问本机参榜凭据。")
        }
    }
}

private enum LeaderboardKeychain {
    private static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.erdong97.podsstats.leaderboard",
        kSecAttrAccount as String: "monthly-entry"
    ]

    static func token() throws -> String? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let bytes = result as? Data,
              let token = String(data: bytes, encoding: .utf8) else { throw LeaderboardError.credential }
        return token
    }

    static func tokenForSubmission() throws -> String {
        if let token = try token() { return token }
        let token = UUID().uuidString + UUID().uuidString
        var item = query
        item[kSecValueData as String] = Data(token.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(item as CFDictionary, nil)
        if status == errSecDuplicateItem, let existing = try self.token() { return existing }
        guard status == errSecSuccess else { throw LeaderboardError.credential }
        return token
    }

    static func clear() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw LeaderboardError.credential }
    }
}

private enum LeaderboardAPI {
    private static let base = URL(string: "https://podhours.daipai.dev/api/v2/")!
    private struct Response: Decodable { let status: String }
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 18
        return URLSession(configuration: config)
    }()

    static func board(_ scope: LeaderboardScope) async throws -> LeaderboardBoard {
        try await request("board/\(scope.rawValue)")
    }

    static func insights() async throws -> CloudListeningInsights {
        try await request("insights")
    }

    static func membership(_ scope: LeaderboardScope, token: String) async throws -> LeaderboardMembership {
        try await request("entry/\(scope.rawValue)", token: token)
    }

    static func submit(_ submission: LeaderboardSubmission, token: String) async throws {
        let _: Response = try await request("entry", method: "PUT", token: token, body: JSONEncoder().encode(submission))
    }

    static func leave(token: String) async throws {
        let _: Response = try await request("entry", method: "DELETE", token: token)
    }

    private static func request<Response: Decodable>(_ endpoint: String, method: String = "GET",
                                                      token: String? = nil, body: Data? = nil) async throws -> Response {
        let url = endpoint.split(separator: "/").reduce(base) { $0.appendingPathComponent(String($1)) }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse, response.url == url else { throw LeaderboardError.unavailable }
        switch response.statusCode {
        case 200:
            return try JSONDecoder().decode(Response.self, from: data)
        case 400: throw LeaderboardError.invalidSubmission
        case 409: throw LeaderboardError.periodChanged
        default: throw LeaderboardError.unavailable
        }
    }
}

@MainActor
enum LeaderboardSync {
    nonisolated static let enabledKey = "leaderboard.automaticallySync"
    private static let nicknameKey = "leaderboard.confirmedNickname"
    private static var pending: Task<Void, Never>?
    private static var previous: LeaderboardSubmission?
    private static var manualUpdate = false

    static var hasConsent: Bool { UserDefaults.standard.string(forKey: nicknameKey) != nil }

    static func rememberConsent(nickname: String) {
        guard !nickname.isEmpty, !hasConsent else { return }
        UserDefaults.standard.set(nickname, forKey: nicknameKey)
    }

    static func publish(_ stats: DeviceStats) {
        guard !manualUpdate, pending == nil, UserDefaults.standard.bool(forKey: enabledKey),
              let nickname = UserDefaults.standard.string(forKey: nicknameKey) else { return }
        let submission = LeaderboardSubmission(nickname: nickname, stats: stats)
        guard submission != previous, submission.results.values.contains(where: { $0.minutes > 0 }) else { return }
        pending = Task {
            defer { pending = nil }
            do {
                guard let token = try LeaderboardKeychain.token() else { return }
                try await LeaderboardAPI.submit(submission, token: token)
                previous = submission
            } catch {
                // 自动同步失败保留上次结果，下次完整健康刷新时重试。
                print("Leaderboard sync: \(error.localizedDescription)")
            }
        }
    }

    fileprivate static func submit(_ submission: LeaderboardSubmission, token: String) async throws {
        manualUpdate = true
        defer { manualUpdate = false }
        await pending?.value
        try await LeaderboardAPI.submit(submission, token: token)
        UserDefaults.standard.set(submission.nickname, forKey: nicknameKey)
        previous = submission
    }

    fileprivate static func stop() async {
        UserDefaults.standard.set(false, forKey: enabledKey)
        await pending?.value
    }

    fileprivate static func clearConsent() {
        UserDefaults.standard.removeObject(forKey: nicknameKey)
        previous = nil
    }

    static func annualRank(year: Int) async throws -> Int? {
        let now = Date()
        let engine = StatsEngine(timeZone: TimeZone(secondsFromGMT: 0)!)
        guard engine.calendar.component(.year, from: now) == year,
              let token = try LeaderboardKeychain.token() else { return nil }
        return try await LeaderboardAPI.membership(.year, token: token).entry?.rank
    }
}

struct LeaderboardView: View {
    let combined: DeviceStats?
    @AppStorage(LeaderboardSync.enabledKey) private var automaticallySync = false
    @State private var scope = LeaderboardScope.month
    @State private var board: LeaderboardBoard?
    @State private var insights: CloudListeningInsights?
    @State private var entry: LeaderboardEntry?
    @State private var hasToken = false
    @State private var nickname = UserDefaults.standard.string(forKey: "preferences.nickname") ?? ""
    @State private var working = false
    @State private var error: String?
    @State private var notice: String?
    @State private var submission: LeaderboardSubmission?
    @State private var confirmShare = false
    @State private var confirmLeave = false
    @State private var confirmSync = false
    @State private var rankPoster: RankPoster?

    private struct RankPoster: Identifiable {
        let id = UUID()
        let image: ReportImage
        let preview: UIImage
    }

    private var trimmedNickname: String { nickname.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var currentSubmission: LeaderboardSubmission? {
        guard let combined else { return nil }
        return LeaderboardSubmission(nickname: trimmedNickname, stats: combined)
    }

    var body: some View {
        ListeningPage(onRefresh: refresh) {
            Picker(L10n.text("榜单周期"), selection: $scope) {
                ForEach(LeaderboardScope.allCases) { value in Text(value.title).tag(value) }
            }
            .listeningSegmentedPicker()
            .disabled(working)
            if let board {
                ListeningHeading(title: scope.title, subtitle: "\(board.period) · UTC")
                if let summary = insights?.periods[scope.rawValue] {
                    cloudSummaryCard(summary)
                }
                if let entry {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(L10n.text("我的排名")).font(.headline)
                        entryRow(entry)
                        Button {
                            rankPoster = makeRankPoster(entry, period: board.period)
                        } label: {
                            Label(L10n.text("分享排名"), systemImage: "square.and.arrow.up")
                        }
                        .listeningActionStyle()
                        .disabled(working)
                    }
                    .listeningPanel()
                }
                enrollment
                if board.entries.isEmpty {
                    ListeningEmptyState(title: L10n.text("暂无参榜记录"), symbol: "trophy")
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(board.entries.enumerated()), id: \.offset) { index, value in
                            if index > 0 { Divider() }
                            entryRow(value)
                        }
                    }
                    .listeningPanel()
                }
                Text(L10n.text("榜单由参与者自报。")).font(.footnote).foregroundStyle(ListeningTheme.secondary)
            }
            if working && board == nil { ProgressView(L10n.text("正在读取排行榜…")) }
            if let notice {
                Label(notice, systemImage: "checkmark.circle")
                    .font(.subheadline).foregroundStyle(ListeningTheme.accent)
            }
            if let error {
                ListeningEmptyState(title: error, symbol: "exclamationmark.circle")
                Button(L10n.text("重试")) { Task { await refresh() } }.listeningActionStyle()
            }
        }
        .navigationTitle(L10n.text("排行榜"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .listeningBarBackground(for: .navigationBar)
        .task(id: scope) {
            board = nil
            entry = nil
            rankPoster = nil
            await refresh()
        }
        .sheet(item: $rankPoster) { poster in
            NavigationStack {
                ListeningPage {
                    Image(uiImage: poster.preview).resizable().scaledToFit()
                        .frame(maxWidth: 340).frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .accessibilityLabel(L10n.text("分享卡预览"))
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    ReportPosterActions(image: poster.image, title: L10n.text("我的排名"), preview: poster.preview)
                }
                .navigationTitle(L10n.text("分享排名"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button { rankPoster = nil } label: { Image(systemName: "xmark") }
                            .buttonStyle(ListeningCircleButtonStyle(size: 32))
                            .accessibilityLabel(L10n.text("关闭"))
                    }
                }
            }
        }
        .confirmationDialog(L10n.text("公开聆听时长？"), isPresented: $confirmShare, titleVisibility: .visible) {
            Button(L10n.text("确认公开")) {
                if let submission { Task { await submit(submission) } }
            }
        } message: {
            if let submission {
                Text(L10n.format("将公开昵称「%@」和周、月、年实测聆听汇总。", submission.nickname))
            }
        }
        .confirmationDialog(L10n.text("从排行榜删除条目？"), isPresented: $confirmLeave, titleVisibility: .visible) {
            Button(L10n.text("退出并删除"), role: .destructive) { Task { await leave() } }
        }
        .confirmationDialog(L10n.text("开启自动同步？"), isPresented: $confirmSync, titleVisibility: .visible) {
            Button(L10n.text("开启自动同步")) { automaticallySync = true }
        } message: {
            Text(L10n.text("每次完成全部 Apple 健康记录刷新后，自动更新公开榜单。"))
        }
    }

    private var enrollment: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.text(entry == nil ? "加入榜单" : "更新我的条目")).font(.headline)
            if let currentSubmission, currentSubmission.results.values.contains(where: { $0.minutes > 0 }) {
                TextField(L10n.text("公开昵称"), text: $nickname)
                    .listeningFrostInput(cornerRadius: 12)
                    .disabled(working)
                ListeningMetrics(values: LeaderboardScope.allCases.compactMap { period in
                    currentSubmission.results[period.rawValue].map { (period.title, Fmt.hm(Double($0.minutes) * 60)) }
                })
                Button {
                    submission = currentSubmission
                    confirmShare = true
                } label: {
                    Label(L10n.text(entry == nil ? "加入榜单" : "更新我的条目"), systemImage: "person.badge.plus")
                }
                .listeningActionStyle(prominent: true)
                .disabled(trimmedNickname.isEmpty || trimmedNickname.unicodeScalars.count > 24 || working)
                Text(L10n.text("公开昵称和当前各周期的实测汇总分钟数。"))
                    .font(.footnote).foregroundStyle(ListeningTheme.secondary)
            } else {
                Text(L10n.text("当前数据源暂无可提交的聆听时长。"))
                    .font(.footnote).foregroundStyle(ListeningTheme.secondary)
            }
            if hasToken {
                if LeaderboardSync.hasConsent || entry != nil {
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle(L10n.text("每次自动更新榜单"), isOn: Binding(
                            get: { automaticallySync },
                            set: { if $0 { confirmSync = true } else { automaticallySync = false } }
                        ))
                        .disabled(working)
                        Text(L10n.text("每次完成全部 Apple 健康记录刷新后，自动更新公开榜单。"))
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    .padding(.vertical, 2)
                }
                Button(role: .destructive) {
                    confirmLeave = true
                } label: {
                    Label(L10n.text("退出并删除"), systemImage: "trash")
                        .foregroundStyle(ListeningTheme.rose)
                        .frame(maxWidth: .infinity)
                }
                .listeningActionStyle()
                .disabled(working)
            }
        }
        .listeningPanel()
    }

    @ViewBuilder
    private func cloudSummaryCard(_ value: CloudListeningInsights.Period) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.text("云端公开汇总"))
                .font(.headline)
            ListeningMetrics(values: summaryValues(for: value))
            if value.averageMinutes == nil {
                Text(L10n.text("有至少 10 人参榜时显示群体统计。"))
                    .font(.caption)
                    .foregroundStyle(ListeningTheme.secondary)
            }
        }
        .listeningPanel()
    }

    private func summaryValues(for value: CloudListeningInsights.Period) -> [(label: String, value: String)] {
        var rows: [(String, String)] = [
            (L10n.text("参与人数"), value.participants.formatted(.number.locale(L10n.locale)))
        ]
        if let average = value.averageMinutes {
            rows.append((L10n.text("平均聆听"), Fmt.hm(average * 60)))
        }
        if let median = value.medianMinutes {
            rows.append((L10n.text("中位数"), Fmt.hm(median * 60)))
        }
        if let p90 = value.p90Minutes {
            rows.append((L10n.text("第 90 百分位"), Fmt.hm(Double(p90) * 60)))
        }
        return rows
    }

    private func entryRow(_ value: LeaderboardEntry) -> some View {
        HStack(spacing: 12) {
            Text("#\(value.rank)").font(.subheadline.weight(.semibold)).monospacedDigit()
                .foregroundStyle(ListeningTheme.accent)
            Text(value.nickname).frame(maxWidth: .infinity, alignment: .leading)
            Text(Fmt.hm(Double(value.minutes) * 60)).font(.subheadline).monospacedDigit()
                .foregroundStyle(ListeningTheme.secondary)
        }
        .padding(.vertical, 11)
        .accessibilityElement(children: .combine)
    }

    @MainActor
    private func makeRankPoster(_ value: LeaderboardEntry, period: String) -> RankPoster? {
        let card = VStack(alignment: .leading, spacing: 12) {
            Label("PodsStats", systemImage: "headphones").font(.headline)
            Spacer()
            Text(scope.title).font(.title2)
            Text("#\(value.rank)").font(.system(size: 78, weight: .bold, design: .rounded)).monospacedDigit()
            Text(value.nickname).font(.title3).lineLimit(2)
            Text(Fmt.hm(Double(value.minutes) * 60)).font(.title2.monospacedDigit())
            Spacer()
            Text("\(period) · UTC").font(.footnote)
            Text(L10n.text("榜单由参与者自报。")).font(.caption)
        }
        .foregroundStyle(.white)
        .padding(30)
        .frame(width: 360, height: 640, alignment: .leading)
        .background(LinearGradient(colors: [Color(red: 0.12, green: 0.35, blue: 0.28),
                                            Color(red: 0.05, green: 0.11, blue: 0.12)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        let renderer = ImageRenderer(content: card.environment(\.dynamicTypeSize, .large))
        renderer.scale = 3
        guard let preview = renderer.uiImage, let data = preview.pngData() else { return nil }
        return RankPoster(image: ReportImage(data: data), preview: preview)
    }

    private func refresh() async {
        await perform {
            let token = try LeaderboardKeychain.token()
            hasToken = token != nil
            let updatedBoard = try await LeaderboardAPI.board(scope)
            if board?.period != updatedBoard.period || token == nil { entry = nil }
            board = updatedBoard
            if let fetchedInsights = try? await CloudListeningInsights.fetch() {
                insights = fetchedInsights
            }
            guard let token else { return }
            let membership = try await LeaderboardAPI.membership(scope, token: token)
            guard membership.period == updatedBoard.period else { throw LeaderboardError.periodChanged }
            entry = membership.entry
            if let entry {
                LeaderboardSync.rememberConsent(nickname: entry.nickname)
                if nickname.isEmpty || nickname == UserDefaults.standard.string(forKey: "preferences.nickname") {
                    nickname = entry.nickname
                }
            }
        }
    }

    private func submit(_ submission: LeaderboardSubmission) async {
        await perform {
            let token = try LeaderboardKeychain.tokenForSubmission()
            hasToken = true
            try await LeaderboardSync.submit(submission, token: token)
            let membership = try await LeaderboardAPI.membership(scope, token: token)
            entry = membership.entry
            notice = L10n.text("榜单条目已保存。")
            let updatedBoard = try await LeaderboardAPI.board(scope)
            if membership.period != updatedBoard.period { entry = nil }
            board = updatedBoard
        }
    }

    private func leave() async {
        await perform {
            await LeaderboardSync.stop()
            if let token = try LeaderboardKeychain.token() {
                try await LeaderboardAPI.leave(token: token)
                try LeaderboardKeychain.clear()
            }
            LeaderboardSync.clearConsent()
            entry = nil
            hasToken = false
            nickname = ""
            notice = L10n.text("榜单条目已删除。")
            board = try await LeaderboardAPI.board(scope)
        }
    }

    private func perform(_ action: () async throws -> Void) async {
        guard !working else { return }
        working = true
        error = nil
        notice = nil
        defer { working = false }
        do {
            try await action()
        } catch let failure as LeaderboardError {
            error = failure.localizedDescription
        } catch is CancellationError {
            return
        } catch let failure as URLError where failure.code == .cancelled {
            return
        } catch {
            self.error = LeaderboardError.unavailable.localizedDescription
        }
    }
}
