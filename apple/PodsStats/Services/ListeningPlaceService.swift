// 聆听地点搜索与历史/实时天气查询服务（基于 Open-Meteo 公开接口）。

import Foundation
import MapKit

struct ListeningCity: Codable, Identifiable, Equatable {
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

struct ListeningWeather: Codable {
    let date: Date
    let temperature: Double?
    let code: Int
    let airQuality: Double?
    var low: Double? = nil
    var high: Double? = nil
    var sunrise: Date? = nil
    var sunset: Date? = nil
    var timeZone: String? = nil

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

struct ListeningPlace: Codable, Identifiable {
    var id = UUID()
    let date: Date
    var city: ListeningCity? = nil
    let seconds: Double?
    var weather: ListeningWeather? = nil
    var note = ""
}

enum ListeningPlaceService {
    private struct CityResult: Decodable {
        let id: Int
        let name: String
        let admin1: String?
        let country: String?
        let latitude: Double
        let longitude: Double
        let featureCode: String?

        enum CodingKeys: String, CodingKey {
            case id, name, admin1, country, latitude, longitude
            case featureCode = "feature_code"
        }
    }

    private struct SearchResponse: Decodable {
        let results: [CityResult]?
    }

    private struct CurrentWeather: Decodable {
        let time: TimeInterval
        let temperature2m: Double
        let weatherCode: Int

        enum CodingKeys: String, CodingKey {
            case time
            case temperature2m = "temperature_2m"
            case weatherCode = "weather_code"
        }
    }

    private struct CurrentAir: Decodable {
        let usAqi: Double?

        enum CodingKeys: String, CodingKey {
            case usAqi = "us_aqi"
        }
    }

    private struct CurrentResponse<Value: Decodable>: Decodable {
        let current: Value
    }

    private struct ArchiveResponse: Decodable {
        struct Daily: Decodable {
            let weatherCode: [Int?]
            let temperature2mMin: [Double?]
            let temperature2mMax: [Double?]
            let sunrise: [TimeInterval?]
            let sunset: [TimeInterval?]

            enum CodingKeys: String, CodingKey {
                case sunrise, sunset
                case weatherCode = "weather_code"
                case temperature2mMin = "temperature_2m_min"
                case temperature2mMax = "temperature_2m_max"
            }
        }
        let timezone: String
        let daily: Daily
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
            guard result.featureCode?.hasPrefix("PPL") == true else { return nil }
            let area = [result.admin1, result.country].compactMap { value in
                value == result.name ? nil : value
            }.joined(separator: " · ")
            // 城市中心只保留一位小数，天气请求和本地标记共用同一精度。
            return ListeningCity(id: result.id, name: result.name, area: area,
                                 latitude: (result.latitude * 10).rounded() / 10,
                                 longitude: (result.longitude * 10).rounded() / 10)
        }
    }

    private static func coordinates(_ city: ListeningCity) -> [URLQueryItem] {
        [
            URLQueryItem(name: "latitude", value: String(city.latitude)),
            URLQueryItem(name: "longitude", value: String(city.longitude)),
            URLQueryItem(name: "timeformat", value: "unixtime")
        ]
    }

    static func weather(in city: ListeningCity, on day: Date) async throws -> ListeningWeather {
        if !Calendar.current.isDateInToday(day) {
            return try await archive(in: city, day: day)
        }
        let coordinates = coordinates(city)
        async let forecast: CurrentResponse<CurrentWeather> = request(
            "api.open-meteo.com", path: "/v1/forecast",
            items: coordinates + [URLQueryItem(name: "current", value: "temperature_2m,weather_code")]
        )
        async let air: CurrentResponse<CurrentAir>? = try? request(
            "air-quality-api.open-meteo.com", path: "/v1/air-quality",
            items: coordinates + [URLQueryItem(name: "current", value: "us_aqi")]
        )
        let current = try await forecast.current
        let airQuality = await air?.current.usAqi
        return ListeningWeather(date: Date(timeIntervalSince1970: current.time),
                                temperature: current.temperature2m, code: current.weatherCode,
                                airQuality: airQuality)
    }

    // 请求手记中的日历日期，由天气服务按所选城市时区返回整日资料。
    private static func archive(in city: ListeningCity, day: Date) async throws -> ListeningWeather {
        let key = StatsEngine().dayKey(day)
        let response: ArchiveResponse = try await request("archive-api.open-meteo.com", path: "/v1/archive",
            items: coordinates(city) + [
                URLQueryItem(name: "timezone", value: "auto"),
                URLQueryItem(name: "daily", value: "temperature_2m_min,temperature_2m_max,weather_code,sunrise,sunset"),
                URLQueryItem(name: "start_date", value: key),
                URLQueryItem(name: "end_date", value: key)
            ])
        let data = response.daily
        guard let code = data.weatherCode.first ?? nil else { throw URLError(.resourceUnavailable) }
        return ListeningWeather(date: .now, temperature: nil, code: code, airQuality: nil,
                                low: data.temperature2mMin.first ?? nil, high: data.temperature2mMax.first ?? nil,
                                sunrise: (data.sunrise.first ?? nil).map(Date.init(timeIntervalSince1970:)),
                                sunset: (data.sunset.first ?? nil).map(Date.init(timeIntervalSince1970:)),
                                timeZone: response.timezone)
    }
}
