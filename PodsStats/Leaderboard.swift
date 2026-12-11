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

private struct LeaderboardMembership: Decodable {
    let period: String
    let entry: LeaderboardEntry?
}

private struct LeaderboardSubmission: Encodable {
    let period: String
    let nickname: String
    let minutes: Int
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
    private static let base = URL(string: "https://baidu.daipai.dev/podhours/api/v1/")!
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 18
        return URLSession(configuration: config)
    }()

    static func board() async throws -> LeaderboardBoard {
        try await request("board")
    }

    static func membership(token: String) async throws -> LeaderboardMembership {
        try await request("entry", token: token)
    }

    static func submit(_ submission: LeaderboardSubmission, token: String) async throws -> LeaderboardMembership {
        try await request("entry", method: "PUT", token: token, body: JSONEncoder().encode(submission))
    }

    static func leave(token: String) async throws -> LeaderboardMembership {
        try await request("entry", method: "DELETE", token: token)
    }

    private static func request<Response: Decodable>(_ endpoint: String, method: String = "GET",
                                                      token: String? = nil, body: Data? = nil) async throws -> Response {
        let url = base.appendingPathComponent(endpoint)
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

struct LeaderboardView: View {
    let combined: DeviceStats?
    @State private var board: LeaderboardBoard?
    @State private var entry: LeaderboardEntry?
    @State private var hasToken = false
    @State private var nickname = UserDefaults.standard.string(forKey: "preferences.nickname") ?? ""
    @State private var working = false
    @State private var error: String?
    @State private var notice: String?
    @State private var submission: LeaderboardSubmission?
    @State private var confirmShare = false
    @State private var confirmLeave = false
    @State private var rankPoster: ReportImage?

    private var trimmedNickname: String { nickname.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var currentSubmission: LeaderboardSubmission? {
        guard let board, let combined else { return nil }
        let utc = StatsEngine(timeZone: TimeZone(secondsFromGMT: 0)!)
        let now = Date()
        guard let interval = utc.calendar.dateInterval(of: .month, for: now) else { return nil }
        // 客户端按 UTC 裁剪去重后的时间轴，与服务端月份一致。
        let period = String(utc.dayKey(interval.start).prefix(7))
        guard board.period == period else { return nil }
        let minutes = Int(utc.seconds(for: combined, in: interval.start..<now, includeGaps: false) / 60)
        return LeaderboardSubmission(period: period, nickname: trimmedNickname, minutes: minutes)
    }

    var body: some View {
        ListeningPage(onRefresh: refresh) {
            if let board {
                ListeningHeading(title: L10n.text("月度排行榜"), subtitle: "\(board.period) · UTC")
                if let entry {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(L10n.text("我的排名")).font(.headline)
                        entryRow(entry)
                        if let rankPoster {
                            ShareLink(item: rankPoster, preview: SharePreview(L10n.text("我的排名"))) {
                                Label(L10n.text("分享排名"), systemImage: "square.and.arrow.up")
                            }
                            .listeningActionStyle()
                        }
                    }
                    .listeningPanel()
                    .task(id: "\(board.period)|\(entry.rank)|\(entry.minutes)|\(entry.nickname)") {
                        rankPoster = makeRankPoster(entry, period: board.period)
                    }
                }
                enrollment
                if board.entries.isEmpty {
                    ListeningEmptyState(title: L10n.text("本月暂无参榜记录"), symbol: "trophy")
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
        .listeningBarBackground(for: .navigationBar)
        .task { await refresh() }
        .confirmationDialog(L10n.text("公开本月聆听时长？"), isPresented: $confirmShare, titleVisibility: .visible) {
            Button(L10n.text("确认公开")) {
                if let submission { Task { await submit(submission) } }
            }
        } message: {
            if let submission {
                Text(L10n.format("将公开昵称「%@」和 %@ 的汇总时长 %@。", submission.nickname, submission.period,
                                 Fmt.hm(Double(submission.minutes) * 60)))
            }
        }
        .confirmationDialog(L10n.text("从排行榜删除条目？"), isPresented: $confirmLeave, titleVisibility: .visible) {
            Button(L10n.text("退出并删除"), role: .destructive) { Task { await leave() } }
        }
    }

    private var enrollment: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.text(entry == nil ? "加入榜单" : "更新我的条目")).font(.headline)
            if let currentSubmission, currentSubmission.minutes > 0 {
                TextField(L10n.text("公开昵称"), text: $nickname)
                    .textFieldStyle(.roundedBorder)
                    .disabled(working)
                Text(Fmt.hm(Double(currentSubmission.minutes) * 60))
                    .monospacedDigit().foregroundStyle(ListeningTheme.secondary)
                Button {
                    submission = currentSubmission
                    confirmShare = true
                } label: {
                    Label(L10n.text(entry == nil ? "加入榜单" : "更新我的条目"), systemImage: "person.badge.plus")
                }
                .listeningActionStyle(prominent: true)
                .disabled(trimmedNickname.isEmpty || trimmedNickname.unicodeScalars.count > 24 || working)
                Text(L10n.text("仅公开昵称和当月汇总分钟数。"))
                    .font(.footnote).foregroundStyle(ListeningTheme.secondary)
            } else {
                Text(L10n.text("当前数据源本月暂无可提交的聆听时长。"))
                    .font(.footnote).foregroundStyle(ListeningTheme.secondary)
            }
            if hasToken {
                Button(L10n.text("退出并删除"), role: .destructive) { confirmLeave = true }
                    .disabled(working)
            }
        }
        .listeningPanel()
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
    private func makeRankPoster(_ value: LeaderboardEntry, period: String) -> ReportImage? {
        let card = VStack(alignment: .leading, spacing: 12) {
            Label("PodsStats", systemImage: "headphones").font(.headline)
            Spacer()
            Text(L10n.text("月度排行榜")).font(.title2)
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
        return renderer.uiImage?.pngData().map(ReportImage.init(data:))
    }

    private func refresh() async {
        await perform {
            let token = try LeaderboardKeychain.token()
            hasToken = token != nil
            let updatedBoard = try await LeaderboardAPI.board()
            if board?.period != updatedBoard.period || token == nil { entry = nil }
            board = updatedBoard
            guard let token else { return }
            let membership = try await LeaderboardAPI.membership(token: token)
            guard membership.period == updatedBoard.period else { throw LeaderboardError.periodChanged }
            entry = membership.entry
            if let entry, nickname.isEmpty || nickname == UserDefaults.standard.string(forKey: "preferences.nickname") {
                nickname = entry.nickname
            }
        }
    }

    private func submit(_ submission: LeaderboardSubmission) async {
        await perform {
            let token = try LeaderboardKeychain.tokenForSubmission()
            hasToken = true
            entry = try await LeaderboardAPI.submit(submission, token: token).entry
            notice = L10n.text("榜单条目已保存。")
            let updatedBoard = try await LeaderboardAPI.board()
            if board?.period != updatedBoard.period { entry = nil }
            board = updatedBoard
        }
    }

    private func leave() async {
        await perform {
            if let token = try LeaderboardKeychain.token() {
                _ = try await LeaderboardAPI.leave(token: token)
                try LeaderboardKeychain.clear()
            }
            entry = nil
            hasToken = false
            nickname = ""
            notice = L10n.text("榜单条目已删除。")
            board = try await LeaderboardAPI.board()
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
