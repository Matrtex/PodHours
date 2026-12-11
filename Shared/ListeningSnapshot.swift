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
