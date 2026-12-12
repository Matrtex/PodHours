#if os(iOS)
import ActivityKit
import Foundation

@available(iOS 16.2, *)
struct ListeningActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let seconds: Double
        let goalMinutes: Int
        let updatedAt: Date
        let language: String
    }

    let day: Date

    static let summaryURL = URL(string: "podsstats://today")!
}
#endif
