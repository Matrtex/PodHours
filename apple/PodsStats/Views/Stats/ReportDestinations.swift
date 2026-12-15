import SwiftUI

/// 这里的入口以整份聆听记录为准。筛选后的分析与分享放在本期摘要内。
struct ReportDestinations: View {
    let combined: DeviceStats?
    var leaderboardCombined: DeviceStats? = nil
    let devices: [DeviceStats]
    let revision: UUID?

    var body: some View {
        ListeningActionGrid {
            if let combined {
                NavigationLink {
                    AnnualReportView(combined: combined, devices: devices, revision: revision)
                } label: {
                    ListeningActionLabel(title: L10n.text("年度报告"), symbol: "calendar.badge.clock", tint: ListeningTheme.rose)
                }
                NavigationLink {
                    ListeningPage { PersonalRecords(stats: combined) }
                        .navigationTitle(L10n.text("个人纪录"))
                        .toolbar(.visible, for: .navigationBar)
                } label: {
                    ListeningActionLabel(title: L10n.text("个人纪录"), symbol: "medal", tint: ListeningTheme.blue)
                }
            }
            NavigationLink {
                HealthCorrelationView(listening: combined)
            } label: {
                ListeningActionLabel(title: L10n.text("健康关联分析"), symbol: "heart.text.square", tint: ListeningTheme.mint)
            }
            NavigationLink {
                LeaderboardView(combined: leaderboardCombined)
            } label: {
                ListeningActionLabel(title: L10n.text("排行榜"), symbol: "trophy", tint: ListeningTheme.amber)
            }
            if devices.count >= 2 {
                NavigationLink {
                    DeviceComparisonView(devices: devices, anchor: Date(), revision: revision)
                } label: {
                    ListeningActionLabel(title: L10n.text("双耳机 PK 对决"), symbol: "arrow.left.arrow.right", tint: ListeningTheme.accent)
                }
            }
            NavigationLink {
                HeadphoneChecksView()
            } label: {
                ListeningActionLabel(title: L10n.text("听音实验室"), symbol: "waveform.path.ecg", tint: ListeningTheme.rose)
            }
        }
    }
}

private struct PersonalRecords: View {
    let stats: DeviceStats

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let day = stats.library.longestDay {
                ListeningRecord(title: L10n.text("单日最长"), value: Fmt.hm(day.seconds), detail: Fmt.prettyDay(day.day))
            }
            if let session = stats.library.longestSession {
                ListeningRecord(title: L10n.text("最长一次"), value: Fmt.hm(session.duration), detail: Fmt.date(session.start))
            }
            if let streak = stats.library.longestStreak {
                ListeningRecord(title: L10n.text("最长连续使用"),
                                value: L10n.format("%lld 天", Int64(streak.days)),
                                detail: "\(Fmt.prettyDay(streak.from)) – \(Fmt.prettyDay(streak.to))")
            }
            if let month = stats.library.bestMonth {
                ListeningRecord(title: L10n.text("单月最高"), value: Fmt.hm(month.seconds),
                                detail: Fmt.prettyMonth(month.month))
            }
        }
        .listeningPanel()
    }
}
