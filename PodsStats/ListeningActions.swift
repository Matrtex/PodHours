import SwiftUI

/// 统计和设备共用的快捷入口按可用宽度排版，分屏及辅助字号下保留完整标题。
struct ListeningActionGrid<Content: View>: View {
    @Environment(\.listeningContentWidth) private var width
    @Environment(\.dynamicTypeSize) private var typeSize
    @ViewBuilder let content: () -> Content

    var body: some View {
        let count = typeSize.isAccessibilitySize || width < 320 ? 1 : (width >= 760 ? 4 : 2)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: count)
        LazyVGrid(columns: columns, spacing: 10) { content() }
            .buttonStyle(ListeningPressStyle())
    }
}

struct ListeningActionLabel: View {
    let title: String
    let symbol: String
    let tint: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ListeningTheme.text)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.forward")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(ListeningTheme.secondary)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 38)
        .listeningTintedTile(tint, padding: 12, cornerRadius: 19)
        .contentShape(Rectangle())
    }
}
