// iOS 设备名称匹配、型号校正与自定义设备图片缓存。

import CryptoKit
import ImageIO
import PhotosUI
import SwiftUI
import UIKit

enum HeadphonePhotoStore {
    static let revisionKey = "preferences.headphonePhotosRevision"

    private static let imageCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.totalCostLimit = 24 * 1024 * 1024
        return cache
    }()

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

    static func cachedImage(for deviceID: String, revision: String) -> UIImage? {
        imageCache.object(forKey: "\(deviceID)|\(revision)" as NSString)
    }

    /// 后台解码并预解压自定义耳机图片，彻底消除列表滚动主线程图片解码卡顿。
    static func loadImage(_ deviceID: String, revision: String) async -> UIImage? {
        let cacheKey = "\(deviceID)|\(revision)" as NSString
        if let cached = imageCache.object(forKey: cacheKey) {
            return cached
        }
        return await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let url = try? Self.url(for: deviceID),
                  let data = try? Data(contentsOf: url),
                  let image = UIImage(data: data) else { return nil }
            let prepared = image.preparingForDisplay() ?? image
            let cost = Int(prepared.size.width * prepared.scale * prepared.size.height * prepared.scale * 4)
            Self.imageCache.setObject(prepared, forKey: cacheKey, cost: max(1024, cost))
            return prepared
        }.value
    }
}

struct HeadphoneProductView: View {
    let device: DeviceStats
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.dismiss) private var dismiss
    @AppStorage(HeadphonePhotoStore.revisionKey) private var photoRevision = ""
    @State private var showingEditor = false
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
                HStack(spacing: 10) {
                    Button {
                        showingEditor = true
                    } label: {
                        Label(L10n.text("编辑设备图片"), systemImage: "photo.badge.plus")
                            .frame(maxWidth: .infinity)
                    }
                    .listeningActionStyle(prominent: true)

                    if photo != nil {
                        Button(role: .destructive) {
                            do {
                                try FileManager.default.removeItem(at: HeadphonePhotoStore.url(for: device.id))
                                photo = nil
                                photoRevision = UUID().uuidString
                            } catch { photoError = true }
                        } label: {
                            Label(L10n.text("移除耳机照片"), systemImage: "trash")
                                .frame(maxWidth: .infinity)
                        }
                        .listeningActionStyle()
                    }
                }
            }
            .navigationTitle(L10n.text("产品资料"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .buttonStyle(ListeningCircleButtonStyle(size: 32))
                        .accessibilityLabel(L10n.text("关闭"))
                }
            }
        }
        .sheet(isPresented: $showingEditor) {
            DevicePhotoEditorView(
                deviceID: device.id,
                fallbackSymbol: model.map(Fmt.symbol) ?? "headphones",
                initialPhoto: photo
            ) { saved in
                photo = saved
                photoRevision = UUID().uuidString
            }
        }
        .task(id: photoRevision) {
            let bytes = await HeadphonePhotoStore.load(device.id)
            if !Task.isCancelled { photo = bytes.flatMap { UIImage(data: $0) } }
        }
        .alert(L10n.text("无法更新耳机照片"), isPresented: $photoError) { Button(L10n.text("关闭")) {} }
    }
}
