import CryptoKit
import ImageIO
import PhotosUI
import SwiftUI
import UIKit

enum HeadphonePhotoStore {
    static let revisionKey = "preferences.headphonePhotosRevision"

    // 照片按耳机键存放，旧版本已导入的图片继续沿用原路径。
    static func url(for deviceID: String, createDirectory: Bool = false) throws -> URL {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                               appropriateFor: nil, create: createDirectory)
        var directory = base.appendingPathComponent("HeadphonePhotos", isDirectory: true)
        if createDirectory {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directory.setResourceValues(values)
        }
        let name = SHA256.hash(data: Data(deviceID.utf8)).map { String(format: "%02x", $0) }.joined()
        return directory.appendingPathComponent(name).appendingPathExtension("jpg")
    }

    static func load(_ deviceID: String) async -> Data? {
        await Task.detached(priority: .utility) { () -> Data? in
            guard let url = try? Self.url(for: deviceID) else { return nil }
            return try? Data(contentsOf: url)
        }.value
    }
}

struct HeadphoneProductView: View {
    let device: DeviceStats
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.dismiss) private var dismiss
    @AppStorage(HeadphonePhotoStore.revisionKey) private var photoRevision = ""
    @State private var selection: PhotosPickerItem?
    @State private var photo: UIImage?
    @State private var photoError = false

    var body: some View {
        let unknownModel = preferences.modelOverride(for: device) == HeadphoneCatalog.unknownModel
        let model = preferences.model(for: device)
        let product = model.flatMap(HeadphoneCatalog.product(for:))
        let title = unknownModel ? L10n.text("未知型号") : model ?? preferences.name(for: device)
        NavigationStack {
            ListeningPage {
                if let photo {
                    Image(uiImage: photo).resizable().scaledToFit()
                        .frame(maxHeight: 230)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(L10n.text("耳机照片"))
                } else if let catalogPhoto = product?.photo, let image = catalogPhoto.image(maxPixelSize: 640) {
                    HeadphoneProductPhoto(photo: catalogPhoto, image: image)
                } else {
                    HeadphoneIcon(device: device, model: model, size: 72, appearance: preferences.appearance(device),
                                  showsLocalPhoto: false)
                }
                ListeningHeading(title: title)
                VStack(alignment: .leading, spacing: 12) {
                    if let product {
                        HeadphoneProductSpecifications(product: product)
                    }
                    if !device.model.isEmpty { LabeledContent(L10n.text("记录型号"), value: device.model) }
                    if let first = device.first { LabeledContent(L10n.text("首次使用"), value: Fmt.date(first)) }
                    if let last = device.last { LabeledContent(L10n.text("最近使用"), value: Fmt.date(last)) }
                }
                .listeningPanel()
                PhotosPicker(selection: $selection, matching: .images) {
                    Label(L10n.text("选择耳机照片"), systemImage: "photo")
                }
                if photo != nil {
                    Button(L10n.text("移除耳机照片"), role: .destructive) {
                        do {
                            try FileManager.default.removeItem(at: HeadphonePhotoStore.url(for: device.id))
                            photo = nil
                            selection = nil
                            photoRevision = UUID().uuidString
                        } catch { photoError = true }
                    }
                }
            }
            .navigationTitle(L10n.text("产品资料"))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L10n.text("关闭")) { dismiss() } } }
        }
        .task(id: photoRevision) {
            let bytes = await HeadphonePhotoStore.load(device.id)
            if !Task.isCancelled { photo = bytes.flatMap { UIImage(data: $0) } }
        }
        .task(id: selection) {
            guard let selection else { return }
            do {
                guard let data = try await selection.loadTransferable(type: Data.self),
                      let source = CGImageSourceCreateWithData(data as CFData, nil),
                      let preview = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 800
                      ] as CFDictionary),
                      let jpeg = UIImage(cgImage: preview).jpegData(compressionQuality: 0.82) else {
                    photoError = true
                    return
                }
                guard !Task.isCancelled else { return }
                try jpeg.write(to: HeadphonePhotoStore.url(for: device.id, createDirectory: true),
                               options: [.atomic, .completeFileProtection])
                photo = UIImage(data: jpeg)
                photoRevision = UUID().uuidString
            } catch {
                if !Task.isCancelled { photoError = true }
            }
        }
        .alert(L10n.text("无法更新耳机照片"), isPresented: $photoError) { Button(L10n.text("关闭")) {} }
    }
}
