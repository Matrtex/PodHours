import Foundation

struct ListeningSnapshot: Codable {
    let day: Date
    let todaySeconds: Double
    let dailySeconds: [Double]
    let hourlySeconds: [Double]
    let totalSeconds: Double
    let sessions: Int
    let language: String
    var headphones: [Headphone]? = nil

    static let group = "group.com.erdong97.podsstats"

    struct Headphone: Codable, Identifiable {
        let id: String
        let name: String
        let todaySeconds: Double
        let totalSeconds: Double
    }

    private static var storage: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent("ListeningSnapshot.json")
    }

    static func load() -> ListeningSnapshot? {
        guard let url = storage, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    func save() throws {
        guard let url = Self.storage else { return }
        try JSONEncoder().encode(self).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func clear() throws {
        guard let url = storage, FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.removeItem(at: url)
    }
}

struct ListeningWidgetCopy {
    let today: String
    let week: String
    let total: String
    let hours: String
    let refresh: String

    init(language: String) {
        let values: (String, String, String, String, String)
        switch language {
        case "zh-Hans": values = ("今日聆听", "近 7 天", "累计聆听", "当日时段", "请先在 iPhone 刷新记录")
        case "zh-Hant": values = ("今日聆聽", "近 7 天", "累計聆聽", "當日時段", "請先在 iPhone 更新記錄")
        case "ja": values = ("今日のリスニング", "過去7日間", "累計時間", "時間帯別", "iPhoneで記録を更新してください")
        case "ko": values = ("오늘의 청취", "최근 7일", "누적 청취", "시간대별 청취", "iPhone에서 기록을 새로 고치세요")
        case "de": values = ("Heute gehört", "Letzte 7 Tage", "Gesamthörzeit", "Hörzeiten", "Auf dem iPhone aktualisieren")
        case "fr": values = ("Écoute du jour", "7 derniers jours", "Durée totale", "Écoute par heure", "Actualiser sur l’iPhone")
        case "es": values = ("Escucha de hoy", "Últimos 7 días", "Tiempo total", "Escucha por hora", "Actualiza los datos en el iPhone")
        case "pt-BR": values = ("Escuta de hoje", "Últimos 7 dias", "Tempo total", "Escuta por hora", "Atualize os dados no iPhone")
        case "it": values = ("Ascolto di oggi", "Ultimi 7 giorni", "Durata totale", "Ascolto per ora", "Aggiorna i dati sull’iPhone")
        default: values = ("Today’s listening", "Last 7 days", "All headphone time", "Listening by hour", "Refresh PodsStats on your iPhone")
        }
        today = values.0
        week = values.1
        total = values.2
        hours = values.3
        refresh = values.4
    }
}
