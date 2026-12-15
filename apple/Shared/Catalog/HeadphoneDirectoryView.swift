// 跨 Apple 端设备目录检索列表与详尽参数详情页。

import SwiftUI

struct HeadphoneDirectoryView: View {
    private let modelOverride: String?
    private let onSelect: ((String) -> Void)?

    @Environment(\.dismiss) private var dismiss
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSize
#endif
    @State private var query = ""
    @State private var customModel: String
    @State private var brand: String?
    @State private var form: HeadphoneCatalog.Form?
    @State private var favoritesOnly = false
    @State private var cabinetOnly = false
    @State private var showRoulette = false
    @State private var showCompare = false
    @State private var selectedProduct: HeadphoneCatalog.Product?
    @State private var sections: [(brand: String, products: [HeadphoneCatalog.Product])] = HeadphoneCatalog.allGroupedSections
    @ObservedObject private var cabinet = HeadphoneCabinetStore.shared
    @AppStorage("preferences.headphoneDirectoryFavorites") private var savedFavorites = ""

    init(modelOverride: String? = nil, onSelect: ((String) -> Void)? = nil) {
        self.modelOverride = modelOverride
        self.onSelect = onSelect
        let savedCustom: String? = modelOverride.flatMap { model in
            model == HeadphoneCatalog.unknownModel || HeadphoneCatalog.product(for: model) != nil ? nil : model
        }
        _customModel = State(initialValue: savedCustom ?? "")
    }

    private struct FilterState: Equatable {
        let query: String
        let brand: String?
        let form: HeadphoneCatalog.Form?
        let favoritesOnly: Bool
        let favoritesToken: String
        let cabinetOnly: Bool
        let cabinetCount: Int
    }

    private var isFiltered: Bool { brand != nil || form != nil || favoritesOnly || cabinetOnly }
    private var favorites: Set<String> { Set(savedFavorites.split(separator: "\n").map(String.init)) }

    var body: some View {
        NavigationStack {
            List {
                if let onSelect {
                    modelActions(onSelect)
                }
                if sections.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(L10n.text("暂无匹配型号"), systemImage: "magnifyingglass")
                            .foregroundStyle(.secondary)
                        if isFiltered || !query.isEmpty {
                            Button(L10n.text("清除筛选")) {
                                resetFilters()
                                query = ""
                            }
                        }
                    }
                }
                ForEach(sections, id: \.brand) { section in
                    Section(section.brand) {
                        ForEach(section.products) { product in
                            if let onSelect {
                                Button { onSelect(product.name) } label: {
                                    HStack {
                                        productLabel(product)
                                        Spacer(minLength: 8)
                                        selectedMark(modelOverride == product.name)
                                    }
                                }
                            } else {
                                Button {
                                    selectedProduct = product
                                } label: {
                                    HStack {
                                        productLabel(product)
                                        Spacer(minLength: 8)
                                        Image(systemName: "info.circle")
                                            .font(.subheadline)
                                            .foregroundStyle(.tertiary)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: L10n.text("搜索品牌或型号"))
            .task(id: FilterState(
                query: query,
                brand: brand,
                form: form,
                favoritesOnly: favoritesOnly,
                favoritesToken: favoritesOnly ? savedFavorites : "",
                cabinetOnly: cabinetOnly,
                cabinetCount: cabinetOnly ? cabinet.entries.count : 0
            )) {
                let q = query
                let b = brand
                let f = form
                let favOnly = favoritesOnly
                let favs = favOnly ? favorites : Set<String>()
                let cabOnly = cabinetOnly
                let cabs = cabOnly ? cabinet.archivedNames : Set<String>()
                let computed = await Task.detached(priority: .userInitiated) {
                    HeadphoneCatalog.groupedSections(
                        query: q, brand: b, form: f,
                        favoritesOnly: favOnly, favorites: favs,
                        cabinetOnly: cabOnly, cabinetNames: cabs
                    )
                }.value
                if !Task.isCancelled {
                    sections = computed
                }
            }
            .navigationTitle(L10n.text(onSelect == nil ? "音频设备目录" : "选择音频设备型号"))
            #if os(iOS)
            .scrollContentBackground(.hidden)
            .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("关闭")) { dismiss() }
                }
                if onSelect == nil {
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button { showRoulette = true } label: {
                            Label(L10n.text("今天戴哪副"), systemImage: "dice")
                        }
                        if !cabinet.compareQueue.isEmpty {
                            Button { showCompare = true } label: {
                                Label(L10n.format("横评 (%lld/3)", Int64(cabinet.compareQueue.count)), systemImage: "square.split.2x1")
                            }
                        }
                        filters
                    }
                } else {
                    ToolbarItem(placement: .primaryAction) {
                        filters
                    }
                }
            }
        }
        .sheet(isPresented: $showRoulette) {
            HeadphoneRouletteSheet(favorites: favorites) { chosen in
                selectedProduct = chosen
            }
        }
        .sheet(isPresented: $showCompare) {
            HeadphoneCompareSheet()
        }
        .sheet(item: $selectedProduct) { product in
            NavigationStack {
                HeadphoneDirectoryProductView(product: product, isFavorite: favoriteBinding(for: product))
            }
            #if os(iOS)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            #elseif os(macOS)
            .frame(minWidth: 440, idealWidth: 520, minHeight: 500, idealHeight: 620)
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 480, idealWidth: 620, minHeight: 500, idealHeight: 620)
        #endif
    }

    private var filters: some View {
        let products = HeadphoneCatalog.products
        let brands = Set(products.map(\.brand)).sorted(by: alphabeticalOrder)
        let forms = Set(products.map(\.form)).sorted { alphabeticalOrder($0.title, $1.title) }
        return Menu {
            Picker(L10n.text("品牌"), selection: $brand) {
                Text(L10n.text("全部品牌")).tag(nil as String?)
                ForEach(brands, id: \.self) { Text($0).tag(Optional($0)) }
            }
            Picker(L10n.text("类型"), selection: $form) {
                Text(L10n.text("全部类型")).tag(nil as HeadphoneCatalog.Form?)
                ForEach(forms, id: \.self) { Text($0.title).tag(Optional($0)) }
            }
            if onSelect == nil {
                Toggle(L10n.text("只看收藏"), isOn: $favoritesOnly)
                Toggle(L10n.text("只看耳机柜"), isOn: $cabinetOnly)
            }
            if isFiltered {
                Button { resetFilters() } label: {
                    Label(L10n.text("清除筛选"), systemImage: "xmark.circle")
                }
            }
        } label: {
            Label(L10n.text("筛选"), systemImage: isFiltered
                  ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
        }
        .accessibilityValue([brand, form?.title].compactMap { $0 }.joined(separator: " · "))
    }

    private func modelActions(_ select: @escaping (String) -> Void) -> some View {
        Section {
            Button { select("") } label: {
                HStack {
                    Label(L10n.text("自动识别"), systemImage: "magnifyingglass")
                    Spacer(minLength: 8)
                    selectedMark(modelOverride == nil)
                }
            }
            Button { select(HeadphoneCatalog.unknownModel) } label: {
                HStack {
                    Label(L10n.text("标记未知型号"), systemImage: "questionmark.circle")
                    Spacer(minLength: 8)
                    selectedMark(modelOverride == HeadphoneCatalog.unknownModel)
                }
            }
            let cleaned = String(customModel.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
            let canSaveCustom = !cleaned.isEmpty && cleaned != HeadphoneCatalog.unknownModel
            TextField(L10n.text("输入其他型号"), text: $customModel)
                .autocorrectionDisabled()
                .onSubmit {
                    if canSaveCustom { select(cleaned) }
                }
            if canSaveCustom {
                Button(L10n.text("保存")) { select(cleaned) }
            }
        }
    }

    private func productLabel(_ product: HeadphoneCatalog.Product) -> some View {
#if os(iOS)
        let isPad = horizontalSize == .regular
#else
        let isPad = false
#endif
        return Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(product.name).foregroundStyle(.primary)
                Text(product.form.title).font(.caption).foregroundStyle(.secondary)
            }
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.leading)
        } icon: {
            DirectoryRowThumbnail(photo: product.photo, symbol: product.symbol, maxPixelSize: isPad ? 144 : 96)
                .frame(width: isPad ? 60 : 44, height: isPad ? 50 : 38)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func selectedMark(_ isSelected: Bool) -> some View {
        if isSelected {
            Image(systemName: "checkmark")
                .accessibilityLabel(L10n.text("已选"))
        }
    }

    private func resetFilters() {
        brand = nil
        form = nil
        favoritesOnly = false
        cabinetOnly = false
    }

    private func favoriteBinding(for product: HeadphoneCatalog.Product) -> Binding<Bool> {
        Binding(
            get: { favorites.contains(product.name) },
            set: { isFavorite in
                var names = favorites
                if isFavorite { names.insert(product.name) } else { names.remove(product.name) }
                savedFavorites = names.sorted().joined(separator: "\n")
            }
        )
    }

    private func alphabeticalOrder(_ first: String, _ second: String) -> Bool {
        first.localizedStandardCompare(second) == .orderedAscending
    }
}

/// 异步按需解码并缓存列表缩略图，避免 1,777 行目录高速滚动时阻塞主线程与触发材质重算。
private struct DirectoryRowThumbnail: View {
    let photo: HeadphoneCatalog.Photo?
    let symbol: String
    var maxPixelSize: CGFloat = 96
    @State private var image: CGImage?

    var body: some View {
        let resolved = image ?? photo?.cachedImage(maxPixelSize: maxPixelSize)
        Group {
            if let resolved {
                Image(decorative: resolved, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .padding(3)
                    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(.primary.opacity(0.10), lineWidth: 0.5)
                    }
            } else {
                Image(systemName: symbol)
            }
        }
        .task(id: "\(photo?.file ?? "")|\(Int(maxPixelSize))") {
            guard let photo else {
                image = nil
                return
            }
            if let cached = photo.cachedImage(maxPixelSize: maxPixelSize) {
                image = cached
                return
            }
            let decoded = await photo.loadImageAsync(maxPixelSize: maxPixelSize)
            if !Task.isCancelled {
                image = decoded
            }
        }
    }
}

struct HeadphoneProductSpecifications: View {
    let product: HeadphoneCatalog.Product

    private var useChinese: Bool {
        L10n.text("产品介绍") == "产品介绍"
    }

    var body: some View {
        if let spec = product.spec {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(L10n.text("产品介绍"))
                        .font(.subheadline.weight(.semibold))
                    Spacer(minLength: 8)
                    Text(L10n.text(spec.official ? "官方资料" : "综合整理"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.accentColor.opacity(0.14), in: Capsule())
                }
                Text(spec.summary(useChinese: useChinese))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)

            if let rows = spec.specs?.rows(useChinese: useChinese), !rows.isEmpty {
                ForEach(rows, id: \.0) { row in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.text(row.0))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(row.1)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        LabeledContent(L10n.text("品牌"), value: product.brand)
        LabeledContent(L10n.text("类型"), value: product.form.title)
        if let release = product.spec?.release, !release.isEmpty {
            LabeledContent(L10n.text("发布与定位"), value: release)
        }
        if product.form == .car {
            Text(L10n.text("原厂音响配置因车型版本和地区而异。"))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        if !product.otherNames.isEmpty {
            let aliases = product.otherNames.joined(separator: " · ")
            let title = L10n.text("别名与型号编号")
            ViewThatFits(in: .horizontal) {
                LabeledContent {
                    Text(aliases).fixedSize()
                } label: {
                    Text(title).fixedSize()
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                    Text(aliases).foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        ForEach(product.parameters, id: \.0) { parameter in
            LabeledContent(L10n.text(parameter.0), value: parameter.1)
        }
        if let officialSite = product.officialSite {
            Link(destination: officialSite) {
                Label(L10n.text("查看官网"), systemImage: "arrow.up.right")
            }
        }
    }
}

struct HeadphoneProductPhoto: View {
    let photo: HeadphoneCatalog.Photo
    let image: CGImage

    var body: some View {
        VStack(spacing: 8) {
            Image(decorative: image, scale: 1)
                .resizable()
                .scaledToFit()
                .padding(14)
                .shadow(color: .black.opacity(0.24), radius: 12, y: 6)
                .frame(height: 196)
                .frame(maxWidth: .infinity)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(.primary.opacity(0.12), lineWidth: 0.75)
                }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Link(photo.author, destination: photo.source)
                    Link(photo.license, destination: photo.licenseURL)
                }
                .fixedSize(horizontal: true, vertical: false)
                VStack(spacing: 4) {
                    Link(photo.author, destination: photo.source)
                    Link(photo.license, destination: photo.licenseURL)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .font(.footnote)
            .multilineTextAlignment(.center)
        }
    }
}

private struct HeadphoneDirectoryProductView: View {
    let product: HeadphoneCatalog.Product
    @Binding var isFavorite: Bool
    @Environment(\.dismiss) private var dismiss
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSize
#endif

    var body: some View {
        List {
            if let photo = product.photo, let image = photo.image(maxPixelSize: 640) {
                HeadphoneProductPhoto(photo: photo, image: image)
            }
            Label {
                Text(product.name).font(.title2.weight(.semibold))
            } icon: {
                Image(systemName: product.symbol)
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
            }
            .accessibilityAddTraits(.isHeader)
            HeadphoneProductSpecifications(product: product)
            HeadphoneCabinetEditorSection(product: product)
        }
        .navigationTitle(L10n.text("产品资料"))
        #if os(iOS)
        .scrollContentBackground(.hidden)
        .background { ThemeChoice.current.adaptiveBackground.ignoresSafeArea() }
        #endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L10n.text("关闭")) { dismiss() }
            }
            ToolbarItem(placement: .primaryAction) {
                Button { isFavorite.toggle() } label: {
                    Label(L10n.text(isFavorite ? "取消收藏" : "收藏型号"),
                          systemImage: isFavorite ? "star.fill" : "star")
                }
            }
        }
    }
}
