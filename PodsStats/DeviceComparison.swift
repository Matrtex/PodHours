import SwiftUI

struct DeviceComparisonView: View {
    let devices: [DeviceStats]
    let anchor: Date
    let revision: UUID?

    @EnvironmentObject private var preferences: Preferences
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var firstID: String
    @State private var secondID: String
    @State private var period: ReportPeriod = .month
    @State private var comparison: Comparison?

    init(devices: [DeviceStats], anchor: Date, revision: UUID?) {
        self.devices = devices
        self.anchor = anchor
        self.revision = revision
        _firstID = State(initialValue: devices.first?.id ?? "")
        _secondID = State(initialValue: devices.dropFirst().first?.id ?? "")
    }

    private struct Request: Equatable {
        let first: String
        let second: String
        let range: Range<Date>?
        let revision: UUID?
    }

    private struct Comparison {
        let request: Request
        let first: DeviceStats
        let second: DeviceStats
    }

    var body: some View {
        let first = devices.first { $0.id == firstID }
        let second = devices.first { $0.id == secondID }
        let request = Request(first: firstID, second: secondID, range: range, revision: revision)
        ListeningPage {
            VStack(alignment: .leading, spacing: 0) {
                let firstOptions = devices.filter { $0.id != secondID }
                let secondOptions = devices.filter { $0.id != firstID }
                if !firstOptions.isEmpty {
                    ListeningGlassMenuPicker(
                        title: L10n.text("耳机一"),
                        selection: $firstID,
                        options: firstOptions.map(\.id)
                    ) { id in
                        firstOptions.first { $0.id == id }.map { preferences.name(for: $0) } ?? id
                    }
                    ListeningSettingsDivider()
                }
                if !secondOptions.isEmpty {
                    ListeningGlassMenuPicker(
                        title: L10n.text("耳机二"),
                        selection: $secondID,
                        options: secondOptions.map(\.id)
                    ) { id in
                        secondOptions.first { $0.id == id }.map { preferences.name(for: $0) } ?? id
                    }
                    ListeningSettingsDivider()
                }
                ListeningGlassMenuPicker(
                    title: L10n.text("日期范围"),
                    selection: $period,
                    options: [ReportPeriod.week, .month, .quarter, .year, .all]
                ) { $0.title }
                if let range {
                    Text("\(Fmt.date(range.lowerBound)) – \(Fmt.date(range.upperBound.addingTimeInterval(-1)))")
                        .font(.caption)
                        .foregroundStyle(ListeningTheme.secondary)
                        .padding(.top, 2)
                }
            }
            .listeningPanel()
            if first == nil || second == nil || firstID == secondID {
                ListeningEmptyState(title: L10n.text("请选择两副耳机"))
            } else if let comparison, comparison.request == request {
                results(comparison)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 100)
            }
        }
        .navigationTitle(L10n.text("对比耳机"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .task(id: request) {
            guard let first, let second, firstID != secondID else { return }
            await load(first, second, request: request)
        }
        .onChange(of: devices.map(\.id)) { ids in
            let first = ids.contains(firstID) ? firstID : (ids.first { $0 != secondID } ?? "")
            firstID = first
            if secondID == first || !ids.contains(secondID) {
                secondID = ids.first { $0 != first } ?? ""
            }
        }
    }

    private var range: Range<Date>? {
        guard let days = period.days else { return nil }
        let calendar = StatsEngine().calendar
        guard let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: anchor)),
              let start = calendar.date(byAdding: .day, value: -days, to: end) else { return nil }
        return start..<end
    }

    @MainActor
    private func load(_ first: DeviceStats, _ second: DeviceStats, request: Request) async {
        guard let range = request.range else {
            comparison = Comparison(request: request, first: first, second: second)
            return
        }
        // 两副耳机复用报告引擎的同一个日期区间和本机统计口径。
        let reports = await Task.detached(priority: .userInitiated) {
            let engine = StatsEngine()
            return (engine.report(for: first, in: range), engine.report(for: second, in: range))
        }.value
        guard !Task.isCancelled else { return }
        comparison = Comparison(request: request, first: reports.0, second: reports.1)
    }

    private func results(_ comparison: Comparison) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
        return layout {
            deviceSummary(comparison.first)
            deviceSummary(comparison.second)
        }
    }

    private func deviceSummary(_ device: DeviceStats) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(preferences.name(for: device))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(Fmt.hm(device.totalSeconds))
                .font(.title2.weight(.semibold).monospacedDigit())
                .foregroundStyle(ListeningTheme.accent)
                .accessibilityLabel("\(L10n.text("佩戴时长")) \(Fmt.hm(device.totalSeconds))")
            Divider()
            metric("佩戴次数", value: device.sessionCount.formatted(.number.locale(L10n.locale)))
            metric("活跃天数", value: device.activeDayCount.formatted(.number.locale(L10n.locale)))
            metric("平均音量", value: device.measuredSeconds > 0
                   ? "\(device.avgDb.formatted(.number.precision(.fractionLength(1)).locale(L10n.locale))) dB" : "—")
            metric("高音量占比", value: device.measuredSeconds > 0
                   ? "\((device.ge80Percent / 100).formatted(.percent.precision(.fractionLength(0)).locale(L10n.locale))) ≥80 dB" : "—")
        }
        .listeningPanel()
    }

    private func metric(_ key: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(L10n.text(key)).font(.caption).foregroundStyle(ListeningTheme.secondary)
            Text(value).font(.subheadline.weight(.medium).monospacedDigit())
        }
        .accessibilityElement(children: .combine)
    }
}
