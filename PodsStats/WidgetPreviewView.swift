import SwiftUI
import WidgetKit

struct WidgetPreviewView: View {
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ListeningPage(wallpaper: .profile) {
            ListeningHeading(title: L10n.text("小组件预览"))
            TimelineView(.everyMinute) { context in
                let snapshot = ListeningSnapshot.load()
                VStack(alignment: .leading, spacing: 12) {
                    if snapshot == nil {
                        Label(ListeningWidgetCopy(language: preferences.language).refresh, systemImage: "arrow.clockwise")
                            .font(.footnote)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 240 : 132), spacing: 12)],
                              spacing: 12) {
                        ForEach(WidgetMetric.allCases, id: \.self) { metric in
                            previewTile(metric: metric, snapshot: snapshot, date: context.date)
                                .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
            Label(L10n.text("长按主屏幕空白处，轻点“编辑”中的“添加小组件”或左上角的加号，然后搜索 PodsStats。"),
                  systemImage: "plus.rectangle.on.rectangle")
                .font(.footnote)
                .foregroundStyle(ListeningTheme.secondary)
                .listeningPanel()
        }
    }

    @ViewBuilder
    private func previewTile(metric: WidgetMetric, snapshot: ListeningSnapshot?, date: Date) -> some View {
        let base = ListeningWidgetPresentation(summary: snapshot, date: date, metric: metric,
                                               family: .systemSmall, language: preferences.language)
            .frame(minHeight: 106)
            .padding(14)
        switch preferences.widgetStyle {
        case .frostedLight:
            base
                .foregroundStyle(Color(red: 0.08, green: 0.14, blue: 0.18))
                .background(
                    LinearGradient(colors: [Color.white.opacity(0.92), Color(red: 0.88, green: 0.94, blue: 0.98).opacity(0.86)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
        case .frostedDark:
            base
                .foregroundStyle(Color.white)
                .background(
                    LinearGradient(colors: [Color(white: 0.13), Color(white: 0.06)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
        case .transparent:
            base
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(ListeningTheme.border.opacity(0.65), style: StrokeStyle(lineWidth: 1, dash: [4]))
                )
        case .followApp:
            base.listeningPanel(padding: 0, cornerRadius: 22)
        }
    }
}
