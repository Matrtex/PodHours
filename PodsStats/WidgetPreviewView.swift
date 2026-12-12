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
                            ListeningWidgetPresentation(summary: snapshot, date: context.date,
                                                        metric: metric, family: .systemSmall,
                                                        language: preferences.language)
                                .frame(minHeight: 106)
                                .listeningPanel(padding: 14)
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
}
