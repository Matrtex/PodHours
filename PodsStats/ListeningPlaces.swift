import MapKit
import SwiftUI

private struct ListeningCity: Codable, Identifiable, Equatable {
    let id: Int
    let name: String
    let area: String
    let latitude: Double
    let longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var region: MKCoordinateRegion {
        MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 3, longitudeDelta: 3))
    }
}

private struct ListeningWeather: Codable {
    let date: Date
    let temperature: Double
    let code: Int
    let airQuality: Double?

    var condition: (title: String, symbol: String) {
        switch code {
        case 0: return ("晴", "sun.max")
        case 1, 2: return ("局部多云", "cloud.sun")
        case 3: return ("阴", "cloud")
        case 45, 48: return ("雾", "cloud.fog")
        case 51...67, 80...82: return ("雨", "cloud.rain")
        case 71...77, 85, 86: return ("雪", "cloud.snow")
        case 95...99: return ("雷暴", "cloud.bolt.rain")
        default: return ("天气", "cloud")
        }
    }
}

private struct ListeningPlace: Codable, Identifiable {
    var id = UUID()
    let date: Date
    var city: ListeningCity? = nil
    let seconds: Double?
    var weather: ListeningWeather? = nil
    var note = ""
}

private enum ListeningPlaceService {
    private struct CityResult: Decodable {
        let id: Int
        let name: String
        let admin1: String?
        let country: String?
        let latitude: Double
        let longitude: Double
        let feature_code: String?
    }

    private struct SearchResponse: Decodable {
        let results: [CityResult]?
    }

    private struct CurrentWeather: Decodable {
        let time: TimeInterval
        let temperature_2m: Double
        let weather_code: Int
    }

    private struct CurrentAir: Decodable {
        let us_aqi: Double?
    }

    private struct CurrentResponse<Value: Decodable>: Decodable {
        let current: Value
    }

    private static func request<Value: Decodable>(_ host: String, path: String, items: [URLQueryItem]) async throws -> Value {
        var parts = URLComponents()
        parts.scheme = "https"
        parts.host = host
        parts.path = path
        parts.queryItems = items
        guard let url = parts.url else { throw URLError(.badURL) }
        let request = URLRequest(url: url, timeoutInterval: 12)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(Value.self, from: data)
    }

    static func cities(named name: String) async throws -> [ListeningCity] {
        let language = L10n.locale.languageCode ?? "en"
        let response: SearchResponse = try await request("geocoding-api.open-meteo.com", path: "/v1/search", items: [
            URLQueryItem(name: "name", value: name),
            URLQueryItem(name: "count", value: "16"),
            URLQueryItem(name: "language", value: language)
        ])
        return (response.results ?? []).compactMap { result in
            guard result.feature_code?.hasPrefix("PPL") == true else { return nil }
            let area = [result.admin1, result.country].compactMap { value in
                value == result.name ? nil : value
            }.joined(separator: " · ")
            // 城市中心只保留一位小数，天气请求和本地标记共用同一精度。
            return ListeningCity(id: result.id, name: result.name, area: area,
                                 latitude: (result.latitude * 10).rounded() / 10,
                                 longitude: (result.longitude * 10).rounded() / 10)
        }
    }

    static func weather(in city: ListeningCity) async throws -> ListeningWeather {
        let coordinates = [
            URLQueryItem(name: "latitude", value: String(city.latitude)),
            URLQueryItem(name: "longitude", value: String(city.longitude)),
            URLQueryItem(name: "timeformat", value: "unixtime")
        ]
        async let forecast: CurrentResponse<CurrentWeather> = request(
            "api.open-meteo.com", path: "/v1/forecast",
            items: coordinates + [URLQueryItem(name: "current", value: "temperature_2m,weather_code")]
        )
        async let air: CurrentResponse<CurrentAir>? = try? request(
            "air-quality-api.open-meteo.com", path: "/v1/air-quality",
            items: coordinates + [URLQueryItem(name: "current", value: "us_aqi")]
        )
        let current = try await forecast.current
        let airQuality = await air?.current.us_aqi
        return ListeningWeather(date: Date(timeIntervalSince1970: current.time),
                                temperature: current.temperature_2m, code: current.weather_code,
                                airQuality: airQuality)
    }
}

struct ListeningPlacesButton: View {
    let today: Date
    let seconds: Double?
    @AppStorage("listeningPlaces.notes.v1") private var saved = Data()
    @State private var showingMap = false

    private var latestNote: ListeningPlace? {
        ((try? JSONDecoder().decode([ListeningPlace].self, from: saved)) ?? []).max { $0.date < $1.date }
    }

    var body: some View {
        Button { showingMap = true } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Label(L10n.text("聆听地图"), systemImage: "map")
                        .listeningSectionHeading()
                        .foregroundStyle(ListeningTheme.blue)
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(ListeningTheme.secondary)
                        .accessibilityHidden(true)
                }
                if let latest = latestNote {
                    HStack(spacing: 10) {
                        if let city = latest.city {
                            Label(city.name, systemImage: "mappin.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(ListeningTheme.mint)
                        }
                        if let weather = latest.weather {
                            let temperature = weather.temperature.formatted(.number.precision(.fractionLength(1)).locale(L10n.locale))
                            Label("\(temperature) °C", systemImage: weather.condition.symbol)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(ListeningTheme.blue)
                        }
                        Spacer(minLength: 4)
                        Text(Fmt.date(latest.date))
                            .font(.caption)
                            .foregroundStyle(ListeningTheme.secondary)
                    }
                    if !latest.note.isEmpty {
                        Text(latest.note)
                            .font(.footnote)
                            .foregroundStyle(ListeningTheme.secondary)
                            .lineLimit(2)
                    }
                } else {
                    Text(L10n.text("新建聆听手记"))
                        .font(.subheadline)
                        .foregroundStyle(ListeningTheme.secondary)
                }
            }
            .listeningPanel()
            .contentShape(Rectangle())
        }
        .buttonStyle(ListeningPressStyle())
        .sheet(isPresented: $showingMap) {
            ListeningPlacesView(today: today, seconds: seconds)
        }
    }
}

private struct ListeningPlacesView: View {
    let today: Date
    let seconds: Double?
    @AppStorage("listeningPlaces.notes.v1") private var saved = Data()
    @Environment(\.dismiss) private var dismiss
    @State private var editing: ListeningPlace?
    @State private var pendingRemoval: ListeningPlace?
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 28, longitude: 10),
        span: MKCoordinateSpan(latitudeDelta: 140, longitudeDelta: 160)
    )

    private var notes: [ListeningPlace] {
        ((try? JSONDecoder().decode([ListeningPlace].self, from: saved)) ?? []).sorted { $0.date > $1.date }
    }

    var body: some View {
        let notes = self.notes
        var seen = Set<Int>()
        let cities = notes.compactMap(\.city).filter { seen.insert($0.id).inserted }
        NavigationStack {
            ListeningPage {
                ListeningHeading(title: L10n.text("聆听地图"))
                if !cities.isEmpty {
                    Map(coordinateRegion: $region, annotationItems: cities) { city in
                        MapMarker(coordinate: city.coordinate, tint: ListeningTheme.mint)
                    }
                    .frame(height: 250)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .accessibilityLabel(L10n.text("手记中的城市"))
                }
                Button {
                    editing = ListeningPlace(date: today, seconds: seconds)
                } label: {
                    Label(L10n.text("新建聆听手记"), systemImage: "plus")
                }
                .listeningActionStyle(prominent: true)
                if notes.isEmpty {
                    ListeningEmptyState(title: L10n.text("暂无聆听手记"), symbol: "map")
                }
                ForEach(notes) { entry in
                    noteRow(entry)
                }
                if notes.contains(where: { $0.weather != nil }) {
                    weatherSourceLink
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L10n.text("关闭")) { dismiss() } }
            }
        }
        .onAppear { if let city = cities.first { region = city.region } }
        .sheet(item: $editing) { entry in
            ListeningPlaceEditor(entry: entry, onSave: save)
        }
        .confirmationDialog(L10n.text("删除这条聆听手记？"), isPresented: Binding(
            get: { pendingRemoval != nil }, set: { if !$0 { pendingRemoval = nil } }
        ), titleVisibility: .visible, presenting: pendingRemoval) { entry in
            Button(L10n.text("删除"), role: .destructive) {
                if let data = try? JSONEncoder().encode(notes.filter { $0.id != entry.id }) { saved = data }
            }
        }
    }

    private func noteRow(_ entry: ListeningPlace) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 12) {
                if let city = entry.city {
                    Button { region = city.region } label: {
                        Label(city.name, systemImage: "mappin.circle")
                            .font(.headline)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(ListeningTheme.mint)
                }
                Spacer(minLength: 4)
                Menu {
                    Button { editing = entry } label: { Label(L10n.text("编辑"), systemImage: "pencil") }
                    Button(role: .destructive) { pendingRemoval = entry } label: {
                        Label(L10n.text("删除"), systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle").frame(minWidth: 44, minHeight: 44)
                }
                .accessibilityLabel(L10n.text("手记操作"))
            }
            Text(Fmt.date(entry.date)).font(.caption).foregroundStyle(ListeningTheme.secondary)
            if let seconds = entry.seconds {
                Label(Fmt.hm(seconds), systemImage: "headphones")
                    .font(.subheadline)
                    .accessibilityLabel(L10n.format("聆听时长 %@", Fmt.hm(seconds)))
            }
            if let weather = entry.weather { ListeningWeatherLabel(weather: weather) }
            if !entry.note.isEmpty { Text(entry.note).font(.subheadline) }
        }
        .listeningPanel()
    }

    private func save(_ entry: ListeningPlace) throws {
        saved = try JSONEncoder().encode([entry] + notes.filter { $0.id != entry.id })
        if let city = entry.city { region = city.region }
    }
}

private struct ListeningWeatherLabel: View {
    let weather: ListeningWeather

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            let temperature = weather.temperature.formatted(.number.precision(.fractionLength(1)).locale(L10n.locale))
            Label("\(L10n.text(weather.condition.title)) · \(temperature) °C", systemImage: weather.condition.symbol)
                .foregroundStyle(ListeningTheme.blue)
            if let air = weather.airQuality {
                Text("US AQI \(air.formatted(.number.precision(.fractionLength(0)).locale(L10n.locale)))")
            }
            Text(L10n.format("更新于 %@", Fmt.updated(weather.date)))
                .foregroundStyle(ListeningTheme.secondary)
        }
        .font(.caption)
        .accessibilityElement(children: .combine)
    }
}

private struct ListeningPlaceEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var entry: ListeningPlace
    @State private var query = ""
    @State private var cities: [ListeningCity] = []
    @State private var searching = false
    @State private var loadingWeather = false
    @State private var searchMessage: String?
    @State private var weatherMessage: String?
    @State private var saveError = false
    @State private var searchTask: Task<Void, Never>?
    @State private var weatherTask: Task<Void, Never>?
    let onSave: (ListeningPlace) throws -> Void

    init(entry: ListeningPlace, onSave: @escaping (ListeningPlace) throws -> Void) {
        _entry = State(initialValue: entry)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(L10n.text("搜索城市"), text: $query)
                        .listeningFrostInput(cornerRadius: 10)
                        .submitLabel(.search)
                        .onSubmit(search)
                    Button(action: search) { Label(L10n.text("搜索城市"), systemImage: "magnifyingglass") }
                        .disabled(searching || query.trimmingCharacters(in: .whitespacesAndNewlines).count < 2)
                    if searching { ProgressView() }
                    if let searchMessage { Text(searchMessage).foregroundStyle(ListeningTheme.secondary) }
                    ForEach(cities) { city in
                        Button {
                            weatherTask?.cancel()
                            loadingWeather = false
                            weatherMessage = nil
                            if entry.city?.id != city.id { entry.weather = nil }
                            entry.city = city
                            cities = []
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(city.name)
                                if !city.area.isEmpty { Text(city.area).font(.caption).foregroundStyle(ListeningTheme.secondary) }
                            }
                        }
                    }
                } footer: {
                    Link("GeoNames / Open-Meteo", destination: URL(string: "https://open-meteo.com/en/docs/geocoding-api")!)
                }
                if let city = entry.city {
                    Section {
                        LabeledContent(L10n.text("城市"), value: city.name)
                        Map(coordinateRegion: .constant(city.region), interactionModes: [], annotationItems: [city]) { pin in
                            MapMarker(coordinate: pin.coordinate, tint: ListeningTheme.mint)
                        }
                        .frame(height: 140)
                        .accessibilityHidden(true)
                        if let weather = entry.weather { ListeningWeatherLabel(weather: weather) }
                        if Calendar.current.isDateInToday(entry.date) {
                            Button { loadWeather(city) } label: { Label(L10n.text("查询当前天气"), systemImage: "cloud.sun") }
                                .disabled(loadingWeather)
                        }
                        if loadingWeather { ProgressView() }
                        if let weatherMessage { Text(weatherMessage).foregroundStyle(ListeningTheme.secondary) }
                    } footer: {
                        if entry.weather != nil {
                            weatherSourceLink
                        }
                    }
                }
                Section {
                    TextField(L10n.text("手记"), text: $entry.note, axis: .vertical)
                        .lineLimit(3...6)
                        .listeningFrostInput(cornerRadius: 10)
                        .onChange(of: entry.note) { value in
                            if value.count > 300 { entry.note = String(value.prefix(300)) }
                        }
                }
            }
            .navigationTitle(L10n.text("聆听手记"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L10n.text("取消")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("保存")) {
                        do {
                            try onSave(entry)
                            dismiss()
                        } catch {
                            saveError = true
                        }
                    }
                    .disabled(entry.city == nil || loadingWeather)
                }
            }
            .alert(L10n.text("无法保存聆听手记"), isPresented: $saveError) {
                Button(L10n.text("关闭"), role: .cancel) {}
            }
        }
        .onDisappear {
            searchTask?.cancel()
            weatherTask?.cancel()
        }
    }

    private func search() {
        let name = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !searching, name.count >= 2 else { return }
        searching = true
        searchMessage = nil
        cities = []
        searchTask = Task {
            defer { searching = false }
            do {
                let results = try await ListeningPlaceService.cities(named: String(name.prefix(80)))
                guard !Task.isCancelled else { return }
                cities = results
                if cities.isEmpty { searchMessage = L10n.text("没有找到城市") }
            } catch {
                if !Task.isCancelled { searchMessage = L10n.text("暂时无法搜索城市") }
            }
        }
    }

    private func loadWeather(_ city: ListeningCity) {
        loadingWeather = true
        weatherMessage = nil
        weatherTask = Task {
            defer { if !Task.isCancelled { loadingWeather = false } }
            do {
                let weather = try await ListeningPlaceService.weather(in: city)
                guard !Task.isCancelled, entry.city?.id == city.id else { return }
                entry.weather = weather
            } catch {
                if !Task.isCancelled { weatherMessage = L10n.text("暂时无法获取天气") }
            }
        }
    }
}

private var weatherSourceLink: some View {
    Link("Open-Meteo / CAMS", destination: URL(string: "https://open-meteo.com/en/docs/air-quality-api")!)
        .font(.caption)
}
