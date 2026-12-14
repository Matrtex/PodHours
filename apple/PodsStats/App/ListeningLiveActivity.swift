// 锁屏与灵动岛 Live Activity 启动、更新与结束控制。

import ActivityKit
import SwiftUI

@available(iOS 16.2, *)
@MainActor
final class ListeningLiveActivity: ObservableObject {
    static let shared = ListeningLiveActivity()
    private typealias LiveActivity = Activity<ListeningActivityAttributes>

    private struct Snapshot: Equatable {
        let day: Date
        let expires: Date
        let state: ListeningActivityAttributes.ContentState
    }

    @Published private var snapshot: Snapshot?
    @Published private(set) var isAllowed = false
    @Published private(set) var isRunning = false
    @Published private(set) var isStopping = false
    @Published private(set) var failed = false
    private var synchronizing = false
    private var observedID: String?
    private var observation: Task<Void, Never>?

    var canStart: Bool {
        isAllowed && snapshot != nil
    }

    func refreshStatus() {
        let allowed = ActivityAuthorizationInfo().areActivitiesEnabled
        if isAllowed != allowed { isAllowed = allowed }
        let current = activeActivities.first
        if isRunning != (current != nil) { isRunning = current != nil }
        guard observedID != current?.id else { return }
        observation?.cancel()
        observedID = current?.id
        guard let current else { return }

        // 用户可从锁屏直接结束活动；冷启动后也重新接管现有活动的生命周期。
        observation = Task {
            for await state in current.activityStateUpdates {
                guard !Task.isCancelled, observedID == current.id else { return }
                if state == .dismissed || state == .ended {
                    refreshStatus()
                    return
                }
            }
        }
    }

    func dismissFailure() { failed = false }

    func publish(day: Date, endOfDay: Date, seconds: Double, goalMinutes: Int, updatedAt: Date, language: String) {
        let state = ListeningActivityAttributes.ContentState(
            seconds: seconds, goalMinutes: goalMinutes, updatedAt: updatedAt, language: language)
        let expires = min(endOfDay, updatedAt.addingTimeInterval(30 * 60))
        publish(Snapshot(day: day, expires: expires, state: state))
    }

    func clear() {
        publish(nil)
    }

    func start() {
        guard let snapshot, canStart, !isStopping, activeActivities.isEmpty else { return }
        guard snapshot.expires > .now else {
            failed = true
            return
        }
        do {
            _ = try LiveActivity.request(attributes: ListeningActivityAttributes(day: snapshot.day),
                                         content: content(for: snapshot), pushType: nil)
            failed = false
        } catch {
            failed = true
        }
        refreshStatus()
    }

    func stop() async {
        guard !isStopping else { return }
        isStopping = true
        for activity in activeActivities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        isStopping = false
        refreshStatus()
    }

    private var activeActivities: [LiveActivity] {
        LiveActivity.activities.filter { $0.activityState == .active || $0.activityState == .stale }
    }

    private func content(for snapshot: Snapshot) -> ActivityContent<ListeningActivityAttributes.ContentState> {
        ActivityContent(state: snapshot.state, staleDate: snapshot.expires)
    }

    private func publish(_ updated: Snapshot?) {
        if snapshot == updated {
            refreshStatus()
            if updated != nil || !isRunning { return }
        } else {
            snapshot = updated
            if failed { failed = false }
        }
        Task { await synchronize() }
    }

    private func synchronize() async {
        guard !synchronizing else { return }
        synchronizing = true
        defer { synchronizing = false }

        // 设置、数据来源和 HealthKit 刷新可连续触发更新。串行应用最新快照。
        var applied: Snapshot?
        repeat {
            applied = snapshot
            for activity in activeActivities {
                if let applied, applied.day == activity.attributes.day {
                    await activity.update(content(for: applied))
                } else {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }
        } while applied != snapshot
        refreshStatus()
    }
}

@available(iOS 16.2, *)
struct ListeningLiveActivityButton: View {
    @ObservedObject private var activity = ListeningLiveActivity.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if activity.isRunning || activity.canStart {
                Button {
                    if activity.isRunning {
                        Task { await activity.stop() }
                    } else {
                        activity.start()
                    }
                } label: {
                    Label(L10n.text(activity.isRunning ? "结束实时活动" : "实时活动"),
                          systemImage: activity.isRunning ? "stop.circle.fill" : "waveform.circle")
                        .font(.caption.weight(.semibold))
                }
                .tint(activity.isRunning ? ListeningTheme.rose : ListeningTheme.accent)
                .listeningActionStyle(prominent: activity.isRunning)
                .buttonBorderShape(.capsule)
                .disabled(activity.isStopping)
                .accessibilityLabel(L10n.text(activity.isRunning ? "结束实时活动" : "在锁屏显示今日聆听"))
                .accessibilityHint(activity.failed ? L10n.text("请刷新今日记录后重试。") : "")
            }
        }
        .onAppear { activity.refreshStatus() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { activity.refreshStatus() }
        }
        .alert(L10n.text("实时活动"), isPresented: Binding(
            get: { activity.failed },
            set: { if !$0 { activity.dismissFailure() } }
        )) {
            Button(L10n.text("关闭"), role: .cancel) { activity.dismissFailure() }
        } message: {
            Text(L10n.text("请刷新今日记录后重试。"))
        }
    }
}
