// 冬季特效开关、自选背景生效页与 134 款主屏幕图标配置页。

import ImageIO
import PhotosUI
import SwiftUI
import UIKit

enum WallpaperPage: String, CaseIterable, Identifiable {
    case today, report, devices, profile
    var id: Self { self }
    var title: String {
        switch self {
        case .today: return L10n.text("概览")
        case .report: return L10n.text("统计")
        case .devices: return L10n.text("设备")
        case .profile: return L10n.text("个人")
        }
    }
}

@MainActor
struct AppearanceOptions: View {
    @AppStorage("preferences.wallpaper") private var photo = Data()
    @AppStorage("preferences.wallpaperPages") private var pages = ""
    @AppStorage("preferences.auroraFlowPages") private var auroraFlowPages = ""
    @AppStorage("preferences.cardTransparency") private var cardTransparency = 0.35
    @AppStorage("preferences.cardTintStrength") private var cardTintStrength = 0.45
    @AppStorage(WinterPreferences.snowfallKey) private var winterSnowfall = WinterPreferences.defaultEnabled
    @AppStorage(WinterPreferences.frostKey) private var winterFrost = WinterPreferences.defaultEnabled
    @AppStorage(WinterPreferences.snowCapKey) private var winterSnowCap = WinterPreferences.defaultEnabled
    @AppStorage(WinterPreferences.tiltKey) private var winterTilt = true
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var horizontalSize
    @StateObject private var icons = AppIconSelection.shared
    @State private var selection: PhotosPickerItem?
    @State private var error: String?
    @State private var winterExpanded = false

    private var allWinterEnabled: Bool { winterSnowfall && winterFrost && winterSnowCap }

    var body: some View {
        Form {
            Section {
                DisclosureGroup(isExpanded: $winterExpanded) {
                    Toggle(L10n.text("雪花飘落"), isOn: $winterSnowfall)
                    if winterSnowfall {
                        Toggle(L10n.text("倾斜手机移动雪球"), isOn: $winterTilt)
                    }
                    Toggle(L10n.text("边缘结冰"), isOn: $winterFrost)
                    Toggle(L10n.text("顶部积雪"), isOn: $winterSnowCap)
                } label: {
                    HStack {
                        Text(L10n.text("冬季特效"))
                        Spacer()
                        Button(L10n.text(allWinterEnabled ? "全部关闭" : "全部开启")) {
                            let enable = !allWinterEnabled
                            winterSnowfall = enable
                            winterFrost = enable
                            winterSnowCap = enable
                        }
                        .buttonStyle(.borderless)
                        .font(.caption.weight(.semibold))
                    }
                }
            }
            Section(L10n.text("卡片玻璃外观")) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(L10n.text("卡片透明度"))
                        Spacer()
                        Text("\(Int((cardTransparency * 100).rounded()))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    Slider(value: $cardTransparency, in: 0...1, step: 0.05)
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(L10n.text("卡片染色强度"))
                        Spacer()
                        Text("\(Int((cardTintStrength * 100).rounded()))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    Slider(value: $cardTintStrength, in: 0...1, step: 0.05)
                }
                Button(L10n.text("恢复默认玻璃参数")) {
                    cardTransparency = 0.35
                    cardTintStrength = 0.45
                }
            }
            Section(L10n.text("「极光流彩」动态背景")) {
                ForEach([WallpaperPage.today, .report, .devices]) { page in
                    Toggle(page.title, isOn: Binding(
                        get: { auroraFlowPages.split(separator: ",").contains(Substring(page.rawValue)) },
                        set: { enabled in
                            var filtered = Set(auroraFlowPages.split(separator: ",").map(String.init))
                            if enabled { filtered.insert(page.rawValue) } else { filtered.remove(page.rawValue) }
                            auroraFlowPages = filtered.sorted().joined(separator: ",")
                        }
                    ))
                }
            }
            Section(L10n.text("自选背景")) {
                PhotosPicker(selection: $selection, matching: .images) {
                    Label(L10n.text("从相册选取"), systemImage: "photo")
                }
                if !photo.isEmpty {
                    ForEach(WallpaperPage.allCases) { page in
                        Toggle(page.title, isOn: Binding(
                            get: { pages.split(separator: ",").contains(Substring(page.rawValue)) },
                            set: { enabled in
                                var filtered = Set(pages.split(separator: ",").map(String.init))
                                if enabled { filtered.insert(page.rawValue) } else { filtered.remove(page.rawValue) }
                                pages = filtered.sorted().joined(separator: ",")
                            }
                        ))
                    }
                    Button(L10n.text("移除背景"), role: .destructive) { photo = Data(); pages = ""; selection = nil }
                }
            }
            if UIApplication.shared.supportsAlternateIcons {
                Section(L10n.text("应用图标")) {
                    if horizontalSize == .regular {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 12)], spacing: 12) {
                            iconGridCard("默认", name: nil)
                            iconGridCard("翡翠绿", name: "AppIconJade")
                            iconGridCard("墨黑", name: "AppIconInk")
                            iconGridCard("暮紫", name: "AppIconPlum")
                        }
                        .padding(.vertical, 6)
                    } else {
                        icon("默认", name: nil)
                        icon("翡翠绿", name: "AppIconJade")
                        icon("墨黑", name: "AppIconInk")
                        icon("暮紫", name: "AppIconPlum")
                    }
                    NavigationLink {
                        AppIconGallery(icons: icons)
                    } label: {
                        HStack {
                            if let name = icons.activeIcon, name.hasPrefix("PodIcon") {
                                AppIconPreview(name: name, size: horizontalSize == .regular ? 44 : 36)
                            }
                            Text(L10n.text("浏览图标分类"))
                            Spacer()
                            if icons.isSwitching {
                                ProgressView().controlSize(.small)
                            } else if icons.activeIcon?.hasPrefix("PodIcon") == true {
                                Image(systemName: "checkmark").accessibilityHidden(true)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(L10n.text("背景与图标"))
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background {
            ListeningTheme.background.ignoresSafeArea()
        }
        .listeningBarBackground(for: .navigationBar)
        .onAppear { icons.refresh() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { icons.refresh() }
        }
        .task(id: selection) {
            guard let selection else { return }
            do {
                guard let data = try await selection.loadTransferable(type: Data.self),
                      let source = CGImageSourceCreateWithData(data as CFData, nil),
                      let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 1600
                      ] as CFDictionary),
                      let result = UIImage(cgImage: thumbnail).jpegData(compressionQuality: 0.78) else {
                    error = L10n.text("无法读取图片")
                    return
                }
                guard !Task.isCancelled else { return }
                if photo.isEmpty { pages = WallpaperPage.today.rawValue }
                photo = result
            } catch {
                if !Task.isCancelled { self.error = error.localizedDescription }
            }
        }
        .alert(error ?? "", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) { Button(L10n.text("关闭")) {} }
    }

    private func icon(_ title: String, name: String?) -> some View {
        Button { icons.select(name) { error = $0 } } label: {
            HStack {
                AppIconPreview(name: name, size: 36)
                Text(L10n.text(title))
                Spacer()
                if icons.activeIcon == name { Image(systemName: "checkmark").accessibilityHidden(true) }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .disabled(icons.isSwitching)
        .accessibilityAddTraits(icons.activeIcon == name ? .isSelected : [])
    }

    private func iconGridCard(_ title: String, name: String?) -> some View {
        let selected = icons.activeIcon == name
        return Button { icons.select(name) { error = $0 } } label: {
            VStack(spacing: 8) {
                AppIconPreview(name: name, size: 58)
                    .overlay(alignment: .bottomTrailing) {
                        if selected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(.white, ListeningTheme.accent)
                                .offset(x: 4, y: 4)
                                .accessibilityHidden(true)
                        }
                    }
                Text(L10n.text(title))
                    .font(.subheadline.weight(selected ? .semibold : .regular))
                    .foregroundStyle(ListeningTheme.text)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                (selected ? ListeningTheme.accent.opacity(0.12) : Color.primary.opacity(0.04)),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(icons.isSwitching)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

@MainActor
private struct AppIconGallery: View {
    @ObservedObject var icons: AppIconSelection
    @Environment(\.horizontalSizeClass) private var horizontalSize
    @State private var error: String?

    private let families = ["红色", "暖色", "绿色", "青色", "蓝色", "紫色"]
    private let iconsPerFamily = 22
    private let iconCount = 129

    var body: some View {
        ListeningPage {
            ForEach(Array(families.enumerated()), id: \.offset) { index, family in
                let start = index * iconsPerFamily
                VStack(alignment: .leading, spacing: horizontalSize == .regular ? 12 : 8) {
                    Text(L10n.text(family)).font(.headline).accessibilityAddTraits(.isHeader)
                    let minCell: CGFloat = horizontalSize == .regular ? 78 : 56
                    let gridSpacing: CGFloat = horizontalSize == .regular ? 12 : 8
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: minCell), spacing: gridSpacing)], spacing: gridSpacing) {
                        ForEach(start..<min(start + iconsPerFamily, iconCount), id: \.self) { icon in
                            choice(
                                String(format: "PodIcon%03d", icon + 1),
                                label: L10n.format("%@ %lld", L10n.text(family), Int64(icon - start + 1))
                            )
                        }
                    }
                }
            }
        }
        .navigationTitle(L10n.text("应用图标"))
        .toolbar {
            if icons.isSwitching {
                ToolbarItem(placement: .primaryAction) { ProgressView().controlSize(.small) }
            }
        }
        .alert(error ?? "", isPresented: Binding(
            get: { error != nil }, set: { if !$0 { error = nil } }
        )) { Button(L10n.text("关闭")) {} }
    }

    private func choice(_ name: String, label: String) -> some View {
        let selected = icons.activeIcon == name
        let isRegular = horizontalSize == .regular
        let iconSize: CGFloat = isRegular ? 64 : 48
        return Button { icons.select(name) { error = $0 } } label: {
            AppIconPreview(name: name, size: iconSize)
                .overlay(alignment: .bottomTrailing) {
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: isRegular ? 20 : 18, weight: .semibold))
                            .foregroundStyle(.white, .black)
                            .accessibilityHidden(true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: isRegular ? 76 : 56)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(icons.isSwitching)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct AppIconPreview: View {
    let name: String?
    let size: CGFloat
    @Environment(\.horizontalSizeClass) private var horizontalSize

    private var colors: (Color, Color) {
        switch name {
        case "AppIconJade":
            return (Color(red: 8 / 255, green: 74 / 255, blue: 60 / 255),
                    Color(red: 30 / 255, green: 145 / 255, blue: 111 / 255))
        case "AppIconInk":
            return (Color(red: 16 / 255, green: 21 / 255, blue: 23 / 255),
                    Color(red: 60 / 255, green: 74 / 255, blue: 79 / 255))
        case "AppIconPlum":
            return (Color(red: 73 / 255, green: 42 / 255, blue: 108 / 255),
                    Color(red: 149 / 255, green: 92 / 255, blue: 171 / 255))
        case let value? where value.hasPrefix("PodIcon"):
            if let raw = Int(value.dropFirst("PodIcon".count)), (1...129).contains(raw) {
                let index = raw - 1
                let groups: [(Double, Double)] = [
                    (0.00, 0.16), (0.08, 0.19), (0.24, 0.42), (0.43, 0.55), (0.54, 0.69), (0.70, 0.92)
                ]
                let family = index / 22
                let tone = index % 22
                let range = groups[min(family, groups.count - 1)]
                let hue = range.0 + (range.1 - range.0) * Double(tone % 11) / 10.0
                let saturation = tone < 11 ? 0.74 : 0.47
                let low = Color(hue: hue, saturation: saturation, brightness: tone < 11 ? 0.36 : 0.30)
                let highHue = (hue + 0.055).truncatingRemainder(dividingBy: 1.0)
                let high = Color(hue: highHue, saturation: saturation * 0.82, brightness: tone < 11 ? 0.58 : 0.55)
                return (low, high)
            }
            return (Color(red: 11 / 255, green: 134 / 255, blue: 134 / 255),
                    Color(red: 17 / 255, green: 54 / 255, blue: 100 / 255))
        default:
            return (Color(red: 11 / 255, green: 134 / 255, blue: 134 / 255),
                    Color(red: 17 / 255, green: 54 / 255, blue: 100 / 255))
        }
    }

    var body: some View {
        let pair = colors
        let isPad = horizontalSize == .regular
        ZStack {
            LinearGradient(colors: [pair.0, pair.1], startPoint: .top, endPoint: .bottom)
            RadialGradient(
                colors: [Color(red: 216 / 255, green: 249 / 255, blue: 255 / 255).opacity(isPad ? 0.24 : 0.18), .clear],
                center: UnitPoint(x: 0.5, y: 0.10),
                startRadius: 1,
                endRadius: size * (isPad ? 0.62 : 0.52)
            )
            // 大屏预览与 iPad 桌面图同步收细头梁和声波并扩大四周留白。
            Image(systemName: "headphones")
                .font(.system(size: size * (isPad ? 0.41 : 0.48), weight: isPad ? .regular : .semibold))
                .foregroundStyle(.white.opacity(0.95))
            Image(systemName: "waveform")
                .font(.system(size: size * (isPad ? 0.17 : 0.22), weight: isPad ? .semibold : .bold))
                .foregroundStyle(.white.opacity(0.76))
                .offset(y: size * (isPad ? 0.068 : 0.08))
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * (isPad ? 0.215 : 0.22), style: .continuous))
        .accessibilityHidden(true)
    }
}

@MainActor
private final class AppIconSelection: ObservableObject {
    static let shared = AppIconSelection()

    @Published private(set) var activeIcon = UIApplication.shared.alternateIconName
    @Published private(set) var isSwitching = false

    func refresh() {
        activeIcon = UIApplication.shared.alternateIconName
    }

    // 系统应用图标状态在窗口间共享，同一时间只提交一次切换。
    func select(_ name: String?, onFailure: @escaping (String) -> Void) {
        guard UIApplication.shared.supportsAlternateIcons, !isSwitching else { return }
        refresh()
        guard activeIcon != name else { return }
        isSwitching = true
        Task {
            defer {
                refresh()
                isSwitching = false
            }
            do {
                try await UIApplication.shared.setAlternateIconName(name)
            } catch {
                onFailure(error.localizedDescription)
            }
        }
    }
}
