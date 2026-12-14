// 个人纪录与里程碑成就卡片页。

import SwiftUI

struct ListeningMilestonesView: View {
    let milestones: ListeningMilestones
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let row = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
        VStack(alignment: .leading, spacing: 14) {
            Label(L10n.text("聆听里程碑"), systemImage: "flag.fill")
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            ForEach(milestones.upcoming) { next in
                let heading = L10n.format("下一节点 · %@", title(for: next.kind))
                VStack(alignment: .leading, spacing: 5) {
                    Text(heading)
                        .font(.subheadline.weight(.medium))
                    ProgressView(value: next.fraction)
                        .tint(ListeningTheme.accent)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(heading)
                .accessibilityValue(next.fraction.formatted(.percent.locale(L10n.locale)))
            }
            DisclosureGroup(L10n.format("已达成 %lld 项", Int64(milestones.achievements.count))) {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(milestones.achievements) { achievement in
                        row {
                            Label {
                                Text(title(for: achievement.kind))
                            } icon: {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(ListeningTheme.accent)
                            }
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Text(Fmt.prettyDay(achievement.day))
                                .font(.caption)
                                .foregroundStyle(ListeningTheme.secondary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.top, 12)
            }
        }
        .listeningPanel()
    }

    private func title(for kind: ListeningMilestones.Kind) -> String {
        switch kind {
        case .firstDay:
            return L10n.text("首次聆听")
        case .listeningHours(let hours):
            return L10n.format("累计聆听 %lld 小时", Int64(hours))
        case .activeDays(let days):
            return L10n.format("活跃 %lld 天", Int64(days))
        }
    }
}
