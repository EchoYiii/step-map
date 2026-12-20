import Foundation

// MARK: - 业务模型

struct PhotoItem: Identifiable, Codable, Hashable {
    var id: String
    var place: String
    var levelKey: String
    var date: Date
    var createdAt: Date
    var tripID: String?
    var caption: String
}

struct Trip: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var place: String
    var startDate: Date
    var endDate: Date
    var note: String
    var emoji: String
    var auto: Bool
    var createdAt: Date

    var days: Int { Fmt.days(startDate, endDate) }
    var dateText: String { Fmt.rangeText(startDate, endDate) }
}

struct Wish: Identifiable, Codable, Hashable {
    var id: String
    var place: String
    var emoji: String
    var note: String
    var days: Int
    var guide: String?
    var createdAt: Date
}

struct AppSettings: Codable, Hashable {
    var haptic: Bool = true
    var sound: Bool = true
    var nickname: String = "旅行者"
    var signature: String = "把走过的路，都点亮"
    /// 可选：OpenAI 兼容接口（留空则使用离线攻略生成）
    var llmEndpoint: String = ""
    var llmKey: String = ""
    var llmModel: String = ""

    var llmReady: Bool {
        !llmEndpoint.trimmingCharacters(in: .whitespaces).isEmpty
            && !llmKey.trimmingCharacters(in: .whitespaces).isEmpty
            && !llmModel.trimmingCharacters(in: .whitespaces).isEmpty
    }
}

struct PersistedState: Codable {
    var version: Int
    var seeded: Bool
    var counts: [String: Int]
    var photos: [PhotoItem]
    var trips: [Trip]
    var notes: [String: String]
    var wishes: [Wish]
    var settings: AppSettings
}

/// 已点亮板块（用于高光卡片）
struct LitItem: Identifiable {
    let region: GeoRegion
    let count: Int
    var id: String { region.id }
}

// MARK: - 日历热力

struct DayActivity: Identifiable, Hashable {
    let id: String      // yyyy-MM-dd
    let date: Date
    let count: Int
}
