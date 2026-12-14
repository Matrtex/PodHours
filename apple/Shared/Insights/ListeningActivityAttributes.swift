// 灵动岛与锁屏 Live Activity 共享数据属性定义。

#if os(iOS)
import ActivityKit
import Foundation

enum ListeningLink {
    static let today = URL(string: "podsstats://today")!
}

@available(iOS 16.2, *)
struct ListeningActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let seconds: Double
        let goalMinutes: Int
        let updatedAt: Date
        let language: String
    }

    let day: Date

    static let summaryURL = ListeningLink.today
}
#endif
