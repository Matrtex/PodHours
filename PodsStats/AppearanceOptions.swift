import ImageIO
import PhotosUI
import SwiftUI
import UIKit

enum WallpaperPage: String, CaseIterable, Identifiable {
    case today, report, devices, profile
    var id: Self { self }
    var title: String {
        switch self {
        case .today: return L10n.text("今天")
        case .report: return L10n.text("统计")
        case .devices: return L10n.text("设备")
        case .profile: return L10n.text("个人")
        }
    }
}

struct AppearanceOptions: View {
    @AppStorage("preferences.wallpaper") private var photo = Data()
    @AppStorage("preferences.wallpaperPages") private var pages = ""
    @AppStorage("preferences.winterScene") private var winterScene = false
    @AppStorage("preferences.winterTilt") private var winterTilt = true
    @State private var selection: PhotosPickerItem?
    @State private var activeIcon = UIApplication.shared.alternateIconName
    @State private var error: String?

    var body: some View {
        Form {
            Section(L10n.text("季节外观")) {
                Toggle(L10n.text("冬日雪景"), isOn: $winterScene)
                if winterScene {
                    Toggle(L10n.text("倾斜手机移动雪球"), isOn: $winterTilt)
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
                    icon("默认", name: nil, color: .blue)
                    icon("翡翠绿", name: "AppIconJade", color: .teal)
                    icon("墨黑", name: "AppIconInk", color: .gray)
                    icon("暮紫", name: "AppIconPlum", color: .purple)
                    NavigationLink(L10n.text("浏览图标分类")) { iconGallery }
                }
            }
        }
        .navigationTitle(L10n.text("背景与图标"))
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

    private func icon(_ title: String, name: String?, color: Color) -> some View {
        Button { selectIcon(name) } label: {
            HStack {
                iconPreview(color)
                Text(L10n.text(title))
                Spacer()
                if activeIcon == name { Image(systemName: "checkmark").accessibilityHidden(true) }
            }
        }
        .accessibilityAddTraits(activeIcon == name ? .isSelected : [])
    }

    private var iconGallery: some View {
        let families = [
            ("红色", 0.00, 0.16), ("暖色", 0.08, 0.19), ("绿色", 0.24, 0.42),
            ("青色", 0.43, 0.55), ("蓝色", 0.54, 0.69), ("紫色", 0.70, 0.92)
        ]
        return ListeningPage {
            ForEach(Array(families.enumerated()), id: \.offset) { number, family in
                Text(L10n.text(family.0)).font(.headline).accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: 8)], spacing: 10) {
                    ForEach(number * 22..<min(number * 22 + 22, 129), id: \.self) { index in
                        let tone = index % 22
                        let hue = family.1 + (family.2 - family.1) * Double(tone % 11) / 10
                        let color = Color(hue: hue, saturation: tone < 11 ? 0.74 : 0.47, brightness: 0.55)
                        let name = String(format: "PodIcon%03d", index + 1)
                        Button { selectIcon(name) } label: {
                            iconPreview(color)
                                .overlay(alignment: .bottomTrailing) {
                                    if activeIcon == name {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.white).font(.caption).padding(2)
                                    }
                                }
                                .frame(width: 54, height: 49)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.format("%@ %lld", L10n.text(family.0), Int64(tone + 1)))
                        .accessibilityAddTraits(activeIcon == name ? .isSelected : [])
                    }
                }
            }
        }
        .navigationTitle(L10n.text("应用图标"))
    }

    private func selectIcon(_ name: String?) {
        guard activeIcon != name else { return }
        Task {
            do {
                try await UIApplication.shared.setAlternateIconName(name)
                activeIcon = UIApplication.shared.alternateIconName
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    private func iconPreview(_ color: Color) -> some View {
        Text("P").font(.headline.bold()).foregroundStyle(.white)
            .frame(width: 36, height: 36)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: 9))
            .accessibilityHidden(true)
    }
}
