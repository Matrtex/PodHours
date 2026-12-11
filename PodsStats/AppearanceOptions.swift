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
    @State private var selection: PhotosPickerItem?
    @State private var activeIcon = UIApplication.shared.alternateIconName
    @State private var error: String?

    var body: some View {
        Form {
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
        Button {
            guard activeIcon != name else { return }
            Task {
                do {
                    try await UIApplication.shared.setAlternateIconName(name)
                    activeIcon = UIApplication.shared.alternateIconName
                } catch {
                    self.error = error.localizedDescription
                }
            }
        } label: {
            HStack {
                Text("P").font(.headline.bold()).foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(color.gradient, in: RoundedRectangle(cornerRadius: 9))
                Text(L10n.text(title))
                Spacer()
                if activeIcon == name { Image(systemName: "checkmark").accessibilityHidden(true) }
            }
        }
        .accessibilityAddTraits(activeIcon == name ? .isSelected : [])
    }
}
