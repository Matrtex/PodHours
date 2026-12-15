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
    @Environment(\.horizontalSizeClass) private var horizontalSize

    var body: some View {
        let isRegular = horizontalSize == .regular
        let iconBox: CGFloat = isRegular ? 38 : 32
        HStack(spacing: isRegular ? 10 : 8) {
            Image(systemName: symbol)
                .font(.system(size: isRegular ? 18 : 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: iconBox, height: iconBox)
                .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: isRegular ? 11 : 10))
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
        .frame(minHeight: isRegular ? 44 : 38)
        .listeningTintedTile(tint, padding: 12, cornerRadius: 19)
        .contentShape(Rectangle())
    }
}
