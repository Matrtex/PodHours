import CryptoKit
import ImageIO
import PhotosUI
import SwiftUI
import UIKit

enum HeadphoneCatalog {
    struct Product: Identifiable {
        let brand: String
        let form: Form
        let name: String
        var id: String { name }

        var officialSite: URL? {
            let specific = [
                "AirPods Pro 3": "https://www.apple.com/airpods-pro/specs/",
                "Sony WH-1000XM6": "https://www.sony.com/electronics/support/wireless-bluetooth-headphones/wh-1000xm6/specifications",
                "Sony WF-1000XM6": "https://www.sony.com/electronics/support/wireless-headphones-bluetooth-headphones/wf-1000xm6/specifications"
            ]
            let sites = [
                "Apple": "https://www.apple.com/airpods/", "Beats": "https://www.beatsbydre.com/",
                "Sony": "https://www.sony.com/electronics/headphones", "Bose": "https://www.bose.com/c/headphones",
                "Samsung": "https://www.samsung.com/us/mobile-audio/", "Xiaomi": "https://www.mi.com/global/",
                "Huawei": "https://consumer.huawei.com/en/audio/", "Soundcore": "https://www.soundcore.com/",
                "Sennheiser": "https://www.sennheiser-hearing.com/", "Nothing": "https://nothing.tech/",
                "Shokz": "https://shokz.com/", "JBL": "https://www.jbl.com/headphones/",
                "OnePlus": "https://www.oneplus.com/", "OPPO": "https://www.oppo.com/en/accessories/",
                "Google": "https://store.google.com/category/earbuds", "Jabra": "https://www.jabra.com/",
                "Technics": "https://www.technics.com/", "Bowers & Wilkins": "https://www.bowerswilkins.com/",
                "Marshall": "https://www.marshall.com/"
            ]
            return (specific[name] ?? sites[brand]).flatMap(URL.init(string:))
        }

        var parameters: [(String, String)] {
            switch name {
            case "AirPods Pro 3": return [("蓝牙版本", "5.3"), ("防护等级", "IP57"), ("开启降噪续航", "8 h")]
            case "Sony WH-1000XM6": return [("蓝牙版本", "5.3"), ("开启降噪续航", "30 h")]
            case "Sony WF-1000XM6": return [("蓝牙版本", "5.3"), ("防护等级", "IPX4"), ("开启降噪续航", "8 h")]
            default: return []
            }
        }
    }

    enum Form: String {
        case buds, inEar, overEar, onEar, open

        var title: String {
            switch self {
            case .buds: return L10n.text("半入耳")
            case .inEar: return L10n.text("入耳式")
            case .overEar: return L10n.text("包耳式")
            case .onEar: return L10n.text("贴耳式")
            case .open: return L10n.text("开放式")
            }
        }

        var symbol: String {
            switch self {
            case .buds: return "earbuds"
            case .inEar: return "earbuds"
            case .overEar, .onEar, .open: return "headphones"
            }
        }
    }

    static let products: [Product] = {
        guard let path = Bundle.main.url(forResource: "HeadphoneModels", withExtension: "txt"),
              let source = try? String(contentsOf: path, encoding: .utf8) else { return [] }
        return source.split(whereSeparator: \.isNewline).flatMap { line -> [Product] in
            let fields = line.split(separator: "|")
            guard fields.count == 3, let form = Form(rawValue: String(fields[1])) else { return [] }
            return fields[2].split(separator: "/").map { Product(brand: String(fields[0]), form: form, name: String($0)) }
        }
    }()

    static func product(for name: String) -> Product? {
        products.first { $0.name.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
    }

    static func identify(_ name: String) -> String? {
        products.filter { product in
            name.range(of: product.name, options: [.caseInsensitive, .diacriticInsensitive, .anchored]) != nil
                && (name.count == product.name.count || name.dropFirst(product.name.count).first == " ")
        }.max { $0.name.count < $1.name.count }?.name
    }
}

struct HeadphoneCatalogPicker: View {
    let device: DeviceStats
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var custom = ""

    var body: some View {
        let products = HeadphoneCatalog.products.filter {
            search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.brand.localizedCaseInsensitiveContains(search)
        }
        let grouped = Dictionary(grouping: products, by: \.brand)
        NavigationStack {
            List {
                Section {
                    Button(L10n.text("自动识别")) { save("") }
                    TextField(L10n.text("输入其他型号"), text: $custom)
                        .submitLabel(.done)
                        .onSubmit { save(custom) }
                    if !custom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Button(L10n.text("保存")) { save(custom) }
                    }
                }
                ForEach(grouped.keys.sorted(), id: \.self) { brand in
                    Section(brand) {
                        ForEach(grouped[brand, default: []]) { product in
                            Button { save(product.name) } label: {
                                HStack {
                                    Text(product.name)
                                    Spacer()
                                    if preferences.model(for: device) == product.name { Image(systemName: "checkmark") }
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: L10n.text("搜索品牌或型号"))
            .navigationTitle(L10n.text("选择耳机型号"))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L10n.text("关闭")) { dismiss() } } }
        }
    }

    private func save(_ model: String) {
        preferences.setModel(String(model.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)), for: device)
        dismiss()
    }
}

struct HeadphoneProductView: View {
    let device: DeviceStats
    let model: String
    @EnvironmentObject private var preferences: Preferences
    @Environment(\.dismiss) private var dismiss
    @State private var selection: PhotosPickerItem?
    @State private var photo: UIImage?
    @State private var photoError = false

    var body: some View {
        NavigationStack {
            ListeningPage {
                if let photo {
                    Image(uiImage: photo).resizable().scaledToFit()
                        .frame(maxHeight: 230)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(L10n.text("耳机照片"))
                } else {
                    HeadphoneIcon(device: device, model: model, size: 72, appearance: preferences.appearance(device))
                }
                ListeningHeading(title: model)
                VStack(alignment: .leading, spacing: 12) {
                    if let product = HeadphoneCatalog.product(for: model) {
                        LabeledContent(L10n.text("品牌"), value: product.brand)
                        LabeledContent(L10n.text("佩戴类型"), value: product.form.title)
                        ForEach(product.parameters, id: \.0) { parameter in
                            LabeledContent(L10n.text(parameter.0), value: parameter.1)
                        }
                        if let official = product.officialSite {
                            Link(destination: official) { Label(L10n.text("制造商产品与参数"), systemImage: "arrow.up.right") }
                        }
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
                            try FileManager.default.removeItem(at: photoURL())
                            photo = nil
                            selection = nil
                        } catch { photoError = true }
                    }
                }
            }
            .navigationTitle(L10n.text("产品资料"))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L10n.text("关闭")) { dismiss() } } }
        }
        .task {
            if let url = try? photoURL(), let bytes = try? Data(contentsOf: url) { photo = UIImage(data: bytes) }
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
                try jpeg.write(to: photoURL(), options: [.atomic, .completeFileProtection])
                photo = UIImage(data: jpeg)
            } catch {
                if !Task.isCancelled { photoError = true }
            }
        }
        .alert(L10n.text("无法更新耳机照片"), isPresented: $photoError) { Button(L10n.text("关闭")) {} }
    }

    private func photoURL() throws -> URL {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        var directory = base.appendingPathComponent("HeadphonePhotos", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)
        let name = SHA256.hash(data: Data(device.id.utf8)).map { String(format: "%02x", $0) }.joined()
        return directory.appendingPathComponent(name).appendingPathExtension("jpg")
    }
}
