// 桌面小组件多尺寸实时预览与背景自定义配置页（支持默认/自选配色/照片下采样/文字阴影与自选耳机）。

import ImageIO
import PhotosUI
import SwiftUI
import UIKit
import WidgetKit

struct WidgetPreviewView: View {
    @EnvironmentObject private var preferences: Preferences
    @ObservedObject private var portfolio = DevicePortfolioStore.shared
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(ThemeChoice.autoHolidayKey) private var autoHolidayTheme = true

    @State private var bgMode = ListeningSnapshot.loadWidgetBackgroundMode()
    @State private var bgHex = ListeningSnapshot.loadWidgetBackgroundColorHex()
    @State private var textShadow = ListeningSnapshot.loadWidgetTextShadow()
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var previewPhoto: UIImage? = loadDownsampledWidgetPhoto(maxPixelSize: 420)
    @State private var previewMedium = false

    private static let presetColors: [(name: String, hex: String)] = [
        ("深海靛", "1E3A5F"),
        ("松林翠", "0D4A3E"),
        ("暮色紫", "3D2658"),
        ("石墨黑", "181A20"),
        ("暖琥珀", "6E3F16"),
        ("玫瑰夜", "5D1F3A")
    ]

    var body: some View {
        let snapshot = ListeningSnapshot.load()
        ListeningPage(wallpaper: .profile) {
            ListeningHeading(title: L10n.text("小组件设置与预览"))

            customizationPanel(snapshot: snapshot)

            TimelineView(.everyMinute) { context in
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(L10n.text("App 内实时预览"))
                            .listeningSectionHeading()
                        Spacer()
                        Picker(L10n.text("尺寸"), selection: $previewMedium) {
                            Text(L10n.text("小号")).tag(false)
                            Text(L10n.text("中号")).tag(true)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 132)
                    }
                    if snapshot == nil {
                        Label(ListeningWidgetCopy(language: preferences.resolvedLanguage).refresh, systemImage: "arrow.clockwise")
                            .font(.footnote)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    let cols = (previewMedium || typeSize.isAccessibilitySize)
                        ? [GridItem(.flexible())]
                        : [GridItem(.adaptive(minimum: 146), spacing: 12)]
                    LazyVGrid(columns: cols, spacing: 12) {
                        ForEach(WidgetMetric.iosPreviewCases, id: \.self) { metric in
                            let family: WidgetFamily = (previewMedium || metric == .monthOverview) ? .systemMedium : .systemSmall
                            previewTile(metric: metric, family: family, snapshot: snapshot, date: context.date)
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
        .task(id: selectedPhotoItem) {
            guard let item = selectedPhotoItem else { return }
            guard let raw = try? await item.loadTransferable(type: Data.self),
                  let source = CGImageSourceCreateWithData(raw as CFData, nil),
                  let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 480
                  ] as CFDictionary),
                  let compressed = UIImage(cgImage: cg).jpegData(compressionQuality: 0.78),
                  !Task.isCancelled else { return }
            ListeningSnapshot.saveWidgetPhotoData(compressed)
            previewPhoto = UIImage(cgImage: cg)
            bgMode = "photo"
            syncWidgetPrefs()
        }
    }

    private func customizationPanel(snapshot: ListeningSnapshot?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker(L10n.text("背景模式"), selection: $bgMode) {
                Text(L10n.text("默认")).tag("default")
                Text(L10n.text("自选配色")).tag("color")
                Text(L10n.text("自选照片")).tag("photo")
            }
            .pickerStyle(.segmented)
            .onChange(of: bgMode) { _ in syncWidgetPrefs() }

            if bgMode == "color" {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Self.presetColors, id: \.hex) { preset in
                            let selected = bgHex == preset.hex
                            Button {
                                bgHex = preset.hex
                                syncWidgetPrefs()
                            } label: {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(widgetColorFromHex(preset.hex))
                                        .frame(width: 16, height: 16)
                                        .overlay { Circle().strokeBorder(.white.opacity(0.6), lineWidth: 1) }
                                    Text(L10n.text(preset.name))
                                        .font(.caption.weight(.semibold))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .listeningGlassControl(tint: widgetColorFromHex(preset.hex), selected: selected, interactive: true)
                            }
                            .buttonStyle(ListeningPressStyle())
                        }
                    }
                    .padding(.vertical, 2)
                }
            } else if bgMode == "photo" {
                HStack(spacing: 10) {
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label(L10n.text(previewPhoto == nil ? "选择小组件背景照片" : "更换照片"), systemImage: "photo")
                            .frame(maxWidth: .infinity)
                    }
                    .listeningActionStyle(prominent: true)

                    if previewPhoto != nil {
                        Button(role: .destructive) {
                            ListeningSnapshot.saveWidgetPhotoData(nil)
                            previewPhoto = nil
                            selectedPhotoItem = nil
                            bgMode = "default"
                            syncWidgetPrefs()
                        } label: {
                            Label(L10n.text("移除"), systemImage: "trash")
                        }
                        .listeningActionStyle()
                    }
                }
            }

            Toggle(L10n.text("开启文字阴影（提升图片背景清晰度）"), isOn: $textShadow)
                .font(.subheadline)
                .tint(ListeningTheme.accent)
                .onChange(of: textShadow) { _ in syncWidgetPrefs() }

            if let headphones = snapshot?.headphones, !headphones.isEmpty {
                Divider()
                HStack {
                    Text(L10n.text("「自选耳机」小组件设备"))
                        .font(.subheadline)
                    Spacer()
                    Menu {
                        Button(L10n.text("自动（最常用）")) {
                            portfolio.featuredDeviceID = ""
                        }
                        ForEach(headphones) { device in
                            Button {
                                portfolio.featuredDeviceID = device.id
                            } label: {
                                if portfolio.featuredDeviceID == device.id {
                                    Label(device.name, systemImage: "checkmark")
                                } else {
                                    Text(device.name)
                                }
                            }
                        }
                    } label: {
                        let currentName = headphones.first { $0.id == portfolio.featuredDeviceID }?.name
                            ?? L10n.text("自动（最常用）")
                        HStack(spacing: 4) {
                            Text(currentName).lineLimit(1)
                            Image(systemName: "chevron.up.chevron.down").font(.caption2)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ListeningTheme.mint)
                    }
                }
            }
        }
        .listeningPanel()
    }

    private func syncWidgetPrefs() {
        ListeningSnapshot.saveWidgetBackground(mode: bgMode, colorHex: bgHex, textShadow: textShadow)
        WidgetCenter.shared.reloadAllTimelines()
    }

    @ViewBuilder
    private func previewTile(metric: WidgetMetric, family: WidgetFamily, snapshot: ListeningSnapshot?, date: Date) -> some View {
        let _ = autoHolidayTheme
        let effective = preferences.theme.resolvedEffective
        let isChristmas = preferences.widgetStyle == .christmas
            || (preferences.widgetStyle == .followApp && effective == .christmas)
        let base = ListeningWidgetPresentation(
            summary: snapshot, date: date, metric: metric, family: family,
            language: preferences.resolvedLanguage, isChristmas: isChristmas
        )
        .shadow(color: textShadow ? Color.black.opacity(0.42) : .clear, radius: textShadow ? 2 : 0, y: textShadow ? 1 : 0)
        .frame(minHeight: family == .systemMedium ? 124 : 118)
        .padding(14)

        if bgMode == "photo", let photo = previewPhoto {
            base
                .foregroundStyle(.white)
                .background {
                    ZStack {
                        Image(uiImage: photo).resizable().scaledToFill()
                        Color.black.opacity(0.32)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
        } else if bgMode == "color" {
            let tint = widgetColorFromHex(bgHex)
            base
                .foregroundStyle(.white)
                .background(
                    LinearGradient(colors: [tint, tint.opacity(0.68)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
        } else {
            switch preferences.widgetStyle {
            case .christmas:
                base
                    .foregroundStyle(Color(red: 0.98, green: 0.97, blue: 0.95))
                    .background {
                        ZStack {
                            LinearGradient(
                                colors: [Color(red: 0.03, green: 0.13, blue: 0.08), Color(red: 0.17, green: 0.04, blue: 0.07)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                            RadialGradient(
                                colors: [Color(red: 0.97, green: 0.79, blue: 0.43).opacity(0.28), .clear],
                                center: .topTrailing, startRadius: 4, endRadius: 120
                            )
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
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
                base.background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(ListeningTheme.border.opacity(0.65), style: StrokeStyle(lineWidth: 1, dash: [4]))
                )
            case .followApp:
                base.listeningPanel(padding: 0, cornerRadius: 22)
            }
        }
    }
}
