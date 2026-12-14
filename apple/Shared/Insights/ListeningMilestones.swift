// 跨端共享聆听里程碑、连续天数与护耳评级计算。

import Foundation

struct ListeningMilestones {
    enum Kind: Hashable {
        case firstDay
        case listeningHours(Int)
        case activeDays(Int)
    }

    struct Achievement: Identifiable {
        let kind: Kind
        let day: String
        var id: Kind { kind }
    }

    struct Progress: Identifiable {
        let kind: Kind
        let fraction: Double
        var id: Kind { kind }
    }

    let achievements: [Achievement]
    let upcoming: [Progress]

    init(dailyTotals: [String: Double]) {
        let days = dailyTotals.filter { $0.value.isFinite && $0.value > 0 }.sorted { $0.key < $1.key }
        guard let first = days.first else {
            achievements = []
            upcoming = []
            return
        }

        var unlocked = [Achievement(kind: .firstDay, day: first.key)]
        var hourTargets: ArraySlice<Int> = [1, 10, 50, 100, 250, 500, 1_000]
        var dayTargets: ArraySlice<Int> = [7, 30, 100, 365]
        var runningSeconds = 0.0
        // 逐日累加当前报告的数据，同一天内可以达成多个节点。
        for (index, day) in days.enumerated() {
            runningSeconds += day.value
            while let target = hourTargets.first, runningSeconds >= Double(target) * 3_600 {
                unlocked.append(Achievement(kind: .listeningHours(target), day: day.key))
                hourTargets = hourTargets.dropFirst()
            }
            if let target = dayTargets.first, index + 1 == target {
                unlocked.append(Achievement(kind: .activeDays(target), day: day.key))
                dayTargets = dayTargets.dropFirst()
            }
        }
        achievements = Array(unlocked.reversed())

        var next: [Progress] = []
        if let target = hourTargets.first {
            let ratio = runningSeconds / (Double(target) * 3_600)
            next.append(Progress(kind: .listeningHours(target), fraction: ratio))
        }
        if let target = dayTargets.first {
            next.append(Progress(kind: .activeDays(target), fraction: Double(days.count) / Double(target)))
        }
        upcoming = next
    }
}
