import Foundation
import ImageIO

enum HeadphoneCatalog {
    struct Product: Identifiable {
        let brand: String
        let form: Form
        let name: String
        var id: String { name }
        var otherNames: [String] { HeadphoneCatalog.aliases[name, default: []] }
        var photo: Photo? { HeadphoneCatalog.photos[name] }
        var symbol: String {
            if brand == "Apple" {
                if name.hasPrefix("AirPods Max") { return "airpodsmax" }
                if name.hasPrefix("AirPods Pro") { return "airpodspro" }
                if name.hasPrefix("AirPods") { return "airpods" }
                if name.hasPrefix("EarPods") { return "earpods" }
            }
            return form.symbol
        }

        // 每款设备对应独立的官方资料，降噪续航采用单次充电规格。
        private static let modelSpecs: [String: (url: String, parameters: [(String, String)])] = [
            "AirPods 1": ("https://support.apple.com/en-us/111855", []),
            "AirPods 2": ("https://support.apple.com/en-us/111856", [("蓝牙版本", "5.0")]),
            "AirPods 3": ("https://support.apple.com/en-us/111863",
                          [("蓝牙版本", "5.0"), ("防护等级", "IPX4")]),
            "AirPods 4": ("https://support.apple.com/en-us/121203",
                          [("蓝牙版本", "5.3"), ("防护等级", "IP54")]),
            "AirPods 4 (ANC)": ("https://support.apple.com/en-us/121204",
                                [("蓝牙版本", "5.3"), ("防护等级", "IP54"), ("开启降噪续航", "≤ 4 h")]),
            "AirPods 5": ("https://support.apple.com/en-us/148759",
                          [("蓝牙版本", "5.3"), ("防护等级", "IP57"), ("开启降噪续航", "≤ 4 h")]),
            "AirPods 5 with Wireless Charging Case": ("https://support.apple.com/en-us/148760",
                                                      [("蓝牙版本", "5.3"), ("防护等级", "IP57"), ("开启降噪续航", "≤ 5 h")]),
            "AirPods Pro 1": ("https://support.apple.com/en-us/111861",
                              [("蓝牙版本", "5.0"), ("防护等级", "IPX4"), ("开启降噪续航", "≤ 4.5 h")]),
            "AirPods Pro 2 (Lightning)": ("https://support.apple.com/en-us/111851",
                                           [("蓝牙版本", "5.3"), ("防护等级", "IPX4"), ("开启降噪续航", "≤ 6 h")]),
            "AirPods Pro 2 (USB-C)": ("https://support.apple.com/en-us/111834",
                                      [("蓝牙版本", "5.3"), ("防护等级", "IP54"), ("开启降噪续航", "≤ 6 h")]),
            "AirPods Pro 3": ("https://www.apple.com/airpods-pro/specs/",
                              [("蓝牙版本", "5.3"), ("防护等级", "IP57"), ("开启降噪续航", "≤ 8 h")]),
            "AirPods Max (Lightning)": ("https://support.apple.com/en-us/111858",
                                        [("蓝牙版本", "5.0"), ("开启降噪续航", "≤ 20 h")]),
            "AirPods Max (USB-C)": ("https://support.apple.com/en-us/121205",
                                    [("蓝牙版本", "5.0"), ("开启降噪续航", "≤ 20 h")]),
            "AirPods Max 2": ("https://support.apple.com/en-us/126620",
                              [("蓝牙版本", "5.3"), ("开启降噪续航", "≤ 20 h")]),
            "Sony WH-1000XM6": ("https://www.sony.com/electronics/support/wireless-bluetooth-headphones/wh-1000xm6/specifications",
                                [("蓝牙版本", "5.3"), ("开启降噪续航", "30 h")]),
            "Sony WF-1000XM6": ("https://www.sony.com/electronics/support/wireless-headphones-bluetooth-headphones/wf-1000xm6/specifications",
                                [("蓝牙版本", "5.3"), ("防护等级", "IPX4"), ("开启降噪续航", "8 h")])
        ]

        var officialSite: URL? {
            if let modelPage = Self.modelSpecs[name]?.url { return URL(string: modelPage) }
            if brand == "Apple", name.hasPrefix("HomePod") { return URL(string: "https://www.apple.com/homepod/") }
            if brand == "Apple", name.hasPrefix("Apple TV") { return URL(string: "https://www.apple.com/apple-tv-4k/") }
            switch form {
            case .car, .speaker, .soundbar, .receiver, .television, .hearingAid, .digital, .builtIn:
                return Self.outputSites[brand].flatMap(URL.init(string:))
            default:
                return Self.headphoneSites[brand].flatMap(URL.init(string:))
            }
        }

        private static let outputSites = [
            "Bose": "https://www.bose.com/", "Denon": "https://www.denon.com/",
            "FiiO": "https://www.fiio.com/", "Focal": "https://www.focal.com/",
            "JBL": "https://www.jbl.com/", "Marshall": "https://www.marshall.com/",
            "Samsung": "https://www.samsung.com/", "Sonos": "https://www.sonos.com/",
            "Sony": "https://www.sony.com/", "Technics": "https://www.technics.com/",
            "Xiaomi": "https://www.mi.com/global/", "Yamaha": "https://usa.yamaha.com/products/audio_visual/index.html"
        ]

        private static let headphoneSites: [String: String] = {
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
                "Marshall": "https://www.marshall.com/",
                "64 Audio": "https://www.64audio.com/collections/universal-iems",
                "Audeze": "https://www.audeze.com/collections/all",
                "beyerdynamic": "https://global.beyerdynamic.com/",
                "FiiO": "https://www.fiio.com/",
                "final": "https://final-inc.com/en/collections/all",
                "Focal": "https://www.focal.com/",
                "HIFIMAN": "https://store.hifiman.com/index.php/headphones.html",
                "JLab": "https://www.jlab.com/collections/true-wireless-earbuds",
                "MOONDROP": "https://moondroplab.com/en/products",
                "Razer": "https://www.razer.com/pc/gaming-headsets-and-audio",
                "Shure": "https://www.shure.com/en-US/products/headphones",
                "SteelSeries": "https://steelseries.com/gaming-headsets",
                "Yamaha": "https://usa.yamaha.com/products/audio_visual/headphones/index.html"
            ]
            return sites
        }()

        var parameters: [(String, String)] {
            Self.modelSpecs[name]?.parameters ?? []
        }
    }

    enum Form: String, CaseIterable, Identifiable, Hashable {
        case buds, inEar, overEar, onEar, open, bone, clip, hook, monitor, gaming
        case car, speaker, soundbar, receiver, television, hearingAid, digital, builtIn

        var id: String { rawValue }

        var title: String {
            switch self {
            case .buds: return L10n.text("半入耳")
            case .inEar: return L10n.text("入耳式")
            case .overEar: return L10n.text("包耳式")
            case .onEar: return L10n.text("贴耳式")
            case .open: return L10n.text("开放式")
            case .bone: return L10n.text("骨传导")
            case .clip: return L10n.text("耳夹式")
            case .hook: return L10n.text("耳挂式")
            case .monitor: return L10n.text("专业监听")
            case .gaming: return L10n.text("游戏耳麦")
            case .car: return L10n.text("车载音响")
            case .speaker: return L10n.text("音箱")
            case .soundbar: return L10n.text("回音壁与家庭影院")
            case .receiver: return L10n.text("功放与接收器")
            case .television: return L10n.text("电视与显示器")
            case .hearingAid: return L10n.text("助听设备")
            case .digital: return L10n.text("数字与线路输出")
            case .builtIn: return L10n.text("内置扬声器")
            }
        }

        var symbol: String {
            switch self {
            case .buds: return "airpods"
            case .inEar: return "earbuds"
            case .overEar: return "headphones"
            case .onEar: return "headphones.circle"
            case .open: return "ear"
            case .bone: return "waveform"
            case .clip: return "ear.and.waveform"
            case .hook: return "ear.badge.checkmark"
            case .monitor: return "slider.vertical.3"
            case .gaming: return "gamecontroller"
            case .car: return "car"
            case .speaker: return "hifispeaker"
            case .soundbar: return "hifispeaker.2"
            case .receiver: return "amplifier"
            case .television: return "tv"
            case .hearingAid: return "ear"
            case .digital: return "cable.connector"
            case .builtIn: return "speaker.wave.2"
            }
        }

        var searchKeywords: String {
            switch self {
            case .car: return "car automotive infotainment car audio 车载 车机 汽车 音响"
            case .speaker: return "speaker monitor desktop smart portable 扬声器 音箱 音响 监听音箱 桌面音箱 智能音箱"
            case .soundbar: return "soundbar home theater surround 回音壁 条形音箱 家庭影院 环绕 音响"
            case .receiver: return "amplifier receiver stereo 功放 接收器 音响"
            case .television: return "television TV display monitor 电视 显示器"
            case .hearingAid: return "hearing aid 助听器 助听"
            case .digital: return "digital USB HDMI AirPlay line out 数字音频 线路输出 音频接口"
            case .builtIn: return "built in internal speaker 内置扬声器 外放"
            default: return ""
            }
        }
    }

    static let unknownModel = "$unknown"

    struct Photo: Decodable {
        let file: String
        let author: String
        let license: String
        let source: URL
        let licenseURL: URL

        func image(maxPixelSize: Int) -> CGImage? {
            guard let url = Bundle.main.url(forResource: file, withExtension: nil, subdirectory: "device-photos"),
                  let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            return CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
            ] as CFDictionary)
        }
    }

    private static let photos: [String: Photo] = {
        guard let url = Bundle.main.url(forResource: "device-photos", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: Photo].self, from: data)) ?? [:]
    }()

    private static let aliases: [String: [String]] = {
        guard let path = Bundle.main.url(forResource: "headphone-aliases", withExtension: "txt"),
              let source = try? String(contentsOf: path, encoding: .utf8) else { return [:] }
        var entries: [String: [String]] = [:]
        for line in source.split(whereSeparator: \.isNewline) {
            let fields = line.split(separator: "|", maxSplits: 1)
            guard fields.count == 2 else { continue }
            entries[String(fields[0]), default: []].append(contentsOf: fields[1].split(separator: "/").map(String.init))
        }
        return entries
    }()

    static let products: [Product] = {
        guard let path = Bundle.main.url(forResource: "headphone-models", withExtension: "txt"),
              let source = try? String(contentsOf: path, encoding: .utf8) else { return [] }
        return source.split(whereSeparator: \.isNewline).flatMap { line -> [Product] in
            let fields = line.split(separator: "|")
            guard fields.count == 3, let form = Form(rawValue: String(fields[1])) else { return [] }
            return fields[2].split(separator: "/").map { Product(brand: String(fields[0]), form: form, name: String($0)) }
        }.sorted {
            if $0.brand != $1.brand { return $0.brand.localizedStandardCompare($1.brand) == .orderedAscending }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }()

    // 只接受能映射到唯一商品的名称和别名，保留用户的原始记录。
    private static let index: [String: Product] = {
        var candidates: [String: [Product]] = [:]
        for product in products {
            let searchKeys = product.otherNames + [product.name]
            for name in searchKeys {
                candidates[normalized(name), default: []].append(product)
            }
        }
        return candidates.compactMapValues { matches in
            guard let first = matches.first, matches.allSatisfy({ $0.id == first.id }) else { return nil }
            return first
        }
    }()

    static func product(for name: String) -> Product? {
        index[normalized(name)]
    }

    static func identify(_ name: String) -> String? {
        product(for: name)?.name
    }

    private static let searchable = products.map { product in
        let keys = [product.name, product.brand] + product.otherNames
        return (product: product, keys: keys.map(normalized) + tokens(product.form.searchKeywords))
    }

    static func search(_ query: String) -> [Product] {
        let terms = tokens(query)
        guard !terms.isEmpty else { return products }
        return searchable.filter { entry in
            terms.allSatisfy { term in entry.keys.contains { $0.contains(term) } }
        }.map { $0.product }
    }

    private static func normalized(_ text: String) -> String {
        tokens(text).joined()
    }

    private static func tokens(_ text: String) -> [String] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "+", with: " plus ")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
    }
}
