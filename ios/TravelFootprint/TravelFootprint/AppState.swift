import Foundation
import SwiftUI
import Combine

/// 全局数据与业务操作（本地持久化到 Documents/state.json）
final class AppState: ObservableObject {
    @Published var counts: [String: Int] = [:]          // regionID → 到访次数 1...5
    @Published var photos: [PhotoItem] = []
    @Published var trips: [Trip] = []
    @Published var notes: [String: String] = [:]
    @Published var wishes: [Wish] = []
    @Published var settings = AppSettings()

    private(set) var seeded = false

    private let fm = FileManager.default
    private let cal = Calendar.current

    init() {
        ensurePhotosDir()
        load()
    }

    // MARK: 路径

    var documentsDir: URL {
        fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    var photosDir: URL {
        documentsDir.appendingPathComponent("Photos", isDirectory: true)
    }

    var stateURL: URL {
        documentsDir.appendingPathComponent("state.json")
    }

    func photoURL(_ id: String) -> URL {
        photosDir.appendingPathComponent("\(id).jpg")
    }

    private func ensurePhotosDir() {
        if !fm.fileExists(atPath: photosDir.path) {
            try? fm.createDirectory(at: photosDir, withIntermediateDirectories: true)
        }
    }

    // MARK: 读写

    private func load() {
        if let data = try? Data(contentsOf: stateURL),
           let st = try? JSONDecoder().decode(PersistedState.self, from: data) {
            counts = st.counts
            photos = st.photos
            trips = st.trips
            notes = st.notes
            wishes = st.wishes
            settings = st.settings
            seeded = st.seeded
            if !seeded { seedDemo() }
        } else {
            seedDemo()
        }
    }

    func save() {
        let snapshot = PersistedState(
            version: 1,
            seeded: seeded,
            counts: counts,
            photos: photos,
            trips: trips,
            notes: notes,
            wishes: wishes,
            settings: settings
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            try? data.write(to: stateURL, options: .atomic)
        }
    }

    // MARK: 首次启动示例数据（可在「我的 → 清空全部数据」移除）

    private func seedDemo() {
        let geo = GeoStore.shared
        let worldSeed: [String: Int] = ["中国": 3, "冰岛": 2, "泰国": 1, "美国": 1, "日本": 1, "英国": 1]
        let chinaSeed: [String: Int] = ["四川省": 4, "北京市": 3, "上海市": 2, "陕西省": 1, "浙江省": 1, "广东省": 1, "黑龙江省": 1, "海南省": 1]
        let citySeed: [String: Int] = ["锦江区": 4, "武侯区": 3, "青羊区": 2, "都江堰市": 1, "金牛区": 1]

        for (key, dict) in [("world", worldSeed), ("china", chinaSeed), ("city", citySeed)] {
            for (name, c) in dict {
                if let r = geo.find(name: name), r.levelKey == key {
                    counts[r.id] = c
                }
            }
        }

        notes["china:四川省"] = "第五次来四川，还是会被这里的松弛感打动。"
        notes["city:锦江区"] = "太古里的夜，和巷子里的糖油果子。"

        trips = [
            Trip(id: "demo-trip-4", title: "京城秋日", place: "北京市", startDate: Fmt.date(2026, 10, 1), endDate: Fmt.date(2026, 10, 4), note: "红墙、银杏、故宫的黄昏。", emoji: "🍂", auto: false, createdAt: Fmt.date(2026, 10, 5)),
            Trip(id: "demo-trip-3", title: "成都的慢生活", place: "四川省", startDate: Fmt.date(2026, 5, 1), endDate: Fmt.date(2026, 5, 5), note: "火锅、茶馆和巷子里的太阳。", emoji: "🐼", auto: false, createdAt: Fmt.date(2026, 5, 6)),
            Trip(id: "demo-trip-2", title: "冰岛环岛自驾", place: "冰岛", startDate: Fmt.date(2026, 2, 10), endDate: Fmt.date(2026, 2, 18), note: "追着极光跑了半个岛。", emoji: "🌌", auto: false, createdAt: Fmt.date(2026, 2, 19)),
            Trip(id: "demo-trip-1", title: "清迈慢时光", place: "泰国", startDate: Fmt.date(2025, 11, 2), endDate: Fmt.date(2025, 11, 7), note: "咖啡、寺庙与夜市，日子被拉得很慢。", emoji: "⛩️", auto: false, createdAt: Fmt.date(2025, 11, 8))
        ]

        wishes = [
            Wish(id: "demo-wish-1", place: "京都", emoji: "⛩️", note: "秋天去看一次红叶", days: 6, guide: nil, createdAt: Fmt.date(2026, 12, 1)),
            Wish(id: "demo-wish-2", place: "冰岛", emoji: "🌌", note: "冬天环岛追极光", days: 8, guide: nil, createdAt: Fmt.date(2026, 11, 20))
        ]

        seeded = true
        save()
    }

    // MARK: 点亮 / 到访次数

    func count(for region: GeoRegion) -> Int {
        counts[region.id] ?? 0
    }

    /// 0 = 取消点亮，1...5 = 到访次数（超过 5 次按 5 档展示）
    func setCount(_ value: Int, for region: GeoRegion) {
        let v = max(0, min(5, value))
        if v == 0 {
            counts.removeValue(forKey: region.id)
        } else {
            counts[region.id] = v
        }
        save()
    }

    func litCount(level key: String) -> Int {
        guard let lv = GeoStore.shared.level(key) else { return 0 }
        return lv.regions.filter { (counts[$0.id] ?? 0) > 0 }.count
    }

    var litTotal: Int {
        counts.values.filter { $0 > 0 }.count
    }

    var litWorld: Int { litCount(level: "world") }
    var litChina: Int { litCount(level: "china") }
    var litCity: Int { litCount(level: "city") }

    /// 高光足迹：点亮的板块按到访次数排序
    func topLit(limit: Int) -> [LitItem] {
        let geo = GeoStore.shared
        var items: [LitItem] = []
        for (key, value) in counts where value > 0 {
            if let r = geo.region(id: key) {
                items.append(LitItem(region: r, count: value))
            }
        }
        items.sort { a, b in
            if a.count != b.count { return a.count > b.count }
            return a.id < b.id
        }
        return Array(items.prefix(limit))
    }

    // MARK: 随笔

    func note(for region: GeoRegion) -> String {
        notes[region.id] ?? ""
    }

    func setNote(_ text: String, for region: GeoRegion) {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            notes.removeValue(forKey: region.id)
        } else {
            notes[region.id] = text
        }
        save()
    }

    // MARK: 照片与导入

    func photos(for trip: Trip) -> [PhotoItem] {
        photos.filter { $0.tripID == trip.id }.sorted { $0.date < $1.date }
    }

    func photos(inPlace place: String) -> [PhotoItem] {
        photos.filter { $0.place == place }.sorted { $0.createdAt > $1.createdAt }
    }

    func deletePhoto(_ item: PhotoItem) {
        try? fm.removeItem(at: photoURL(item.id))
        photos.removeAll { $0.id == item.id }
        save()
    }

    /// 写入照片、点亮所在地，并按地点 + 日期自动生成 / 合并旅程
    @discardableResult
    func commitImport(_ candidates: [ImportCandidate]) -> Int {
        let geo = GeoStore.shared
        let ready = candidates.filter { !($0.place ?? "").isEmpty }
        guard !ready.isEmpty else { return 0 }
        ensurePhotosDir()

        var added: [PhotoItem] = []
        for c in ready {
            guard let place = c.place else { continue }
            guard let jpeg = PhotoImporter.downscale(c.data) else { continue }
            let id = UUID().uuidString
            let url = photoURL(id)
            do {
                try jpeg.write(to: url, options: .atomic)
            } catch {
                continue
            }
            let levelKey = c.levelKey ?? geo.find(name: place)?.levelKey ?? "world"
            let item = PhotoItem(id: id, place: place, levelKey: levelKey, date: c.date, createdAt: Date(), tripID: c.tripID, caption: "")
            added.append(item)
            if let r = geo.find(name: place), (counts[r.id] ?? 0) == 0 {
                counts[r.id] = 1
            }
        }
        guard !added.isEmpty else { return 0 }
        photos.append(contentsOf: added)

        // 1) 明确指定了旅程的照片：直接归入该旅程，并扩展旅程日期范围
        for p in added {
            guard let tid = p.tripID, let ti = trips.firstIndex(where: { $0.id == tid }) else { continue }
            if p.date < trips[ti].startDate { trips[ti].startDate = p.date }
            if p.date > trips[ti].endDate { trips[ti].endDate = p.date }
        }

        // 2) 其余照片：按地点分组，组内按 20 天间隔分成多段，自动生成或合并「自动旅程」
        let free = added.filter { $0.tripID == nil }
        let groups = Dictionary(grouping: free, by: { $0.place })
        let gap: TimeInterval = 20 * 86400
        for (place, items) in groups {
            let sorted = items.sorted { $0.date < $1.date }
            var clusters: [[PhotoItem]] = []
            for p in sorted {
                if let lastDate = clusters.last?.last?.date, p.date.timeIntervalSince(lastDate) <= gap {
                    clusters[clusters.count - 1].append(p)
                } else {
                    clusters.append([p])
                }
            }
            for cluster in clusters {
                guard let first = cluster.first?.date, let last = cluster.last?.date else { continue }

                var targetIndex: Int?
                for (i, t) in trips.enumerated() where t.auto && t.place == place {
                    let near = first <= t.endDate.addingTimeInterval(gap) && last >= t.startDate.addingTimeInterval(-gap)
                    if near {
                        targetIndex = i
                        break
                    }
                }

                if let i = targetIndex {
                    let tid = trips[i].id
                    trips[i].startDate = min(trips[i].startDate, first)
                    trips[i].endDate = max(trips[i].endDate, last)
                    trips[i].title = "\(place) · \(trips[i].days) 天"
                    for p in cluster {
                        if let idx = photos.firstIndex(where: { $0.id == p.id }) {
                            photos[idx].tripID = tid
                        }
                    }
                } else {
                    let lvKey = cluster.first?.levelKey ?? "world"
                    let days = Fmt.days(first, last)
                    let trip = Trip(
                        id: UUID().uuidString,
                        title: days > 1 ? "\(place) · \(days) 天" : "\(place) 一日",
                        place: place,
                        startDate: first,
                        endDate: last,
                        note: "由照片自动整理的旅程",
                        emoji: LevelMeta.emoji(lvKey),
                        auto: true,
                        createdAt: Date()
                    )
                    trips.append(trip)
                    for p in cluster {
                        if let idx = photos.firstIndex(where: { $0.id == p.id }) {
                            photos[idx].tripID = trip.id
                        }
                    }
                }
            }
        }

        save()
        return added.count
    }

    // MARK: 旅程

    @discardableResult
    func addTrip(title: String, place: String, start: Date, end: Date, note: String, emoji: String) -> Trip {
        let s = min(start, end)
        let e = max(start, end)
        let region = GeoStore.shared.find(name: place)
        let lvKey = region?.levelKey ?? "world"
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trip = Trip(
            id: UUID().uuidString,
            title: name.isEmpty ? place : name,
            place: place,
            startDate: s,
            endDate: e,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            emoji: emoji.isEmpty ? LevelMeta.emoji(lvKey) : emoji,
            auto: false,
            createdAt: Date()
        )
        trips.append(trip)
        if let r = region, (counts[r.id] ?? 0) == 0 {
            counts[r.id] = 1
        }
        save()
        return trip
    }

    func updateTrip(_ trip: Trip) {
        guard let i = trips.firstIndex(where: { $0.id == trip.id }) else { return }
        trips[i] = trip
        save()
    }

    func deleteTrip(_ trip: Trip) {
        // 照片保留，只解除归属
        for i in photos.indices where photos[i].tripID == trip.id {
            photos[i].tripID = nil
        }
        trips.removeAll { $0.id == trip.id }
        save()
    }

    func trip(_ id: String) -> Trip? {
        trips.first { $0.id == id }
    }

    // MARK: 心愿与攻略

    func wish(_ id: String) -> Wish? {
        wishes.first { $0.id == id }
    }

    @discardableResult
    func saveWish(id: String?, place: String, note: String, days: Int, emoji: String, guide: String?) -> Wish? {
        let name = place.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        let safeDays = max(1, min(30, days))
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if let wid = id, let i = wishes.firstIndex(where: { $0.id == wid }) {
            wishes[i].place = name
            wishes[i].days = safeDays
            wishes[i].emoji = emoji
            if !trimmedNote.isEmpty { wishes[i].note = trimmedNote }
            if let g = guide { wishes[i].guide = g }
            save()
            return wishes[i]
        }
        if let i = wishes.firstIndex(where: { $0.place == name }) {
            wishes[i].days = safeDays
            wishes[i].emoji = emoji
            if !trimmedNote.isEmpty { wishes[i].note = trimmedNote }
            if let g = guide { wishes[i].guide = g }
            save()
            return wishes[i]
        }
        let w = Wish(id: UUID().uuidString, place: name, emoji: emoji, note: trimmedNote, days: safeDays, guide: guide, createdAt: Date())
        wishes.insert(w, at: 0)
        save()
        return w
    }

    func deleteWish(_ wish: Wish) {
        wishes.removeAll { $0.id == wish.id }
        save()
    }

    // MARK: 回忆日历

    func activity(for year: Int) -> [Date: Int] {
        var map: [Date: Int] = [:]
        func bump(_ d: Date, _ n: Int = 1) {
            let k = cal.startOfDay(for: d)
            guard cal.component(.year, from: k) == year else { return }
            map[k, default: 0] += n
        }
        for t in trips {
            var d = cal.startOfDay(for: t.startDate)
            let end = cal.startOfDay(for: t.endDate)
            var steps = 0
            while d <= end && steps < 400 {
                bump(d)
                guard let next = cal.date(byAdding: .day, value: 1, to: d) else { break }
                d = next
                steps += 1
            }
        }
        for p in photos {
            bump(p.date)
        }
        return map
    }

    // MARK: 清空

    func clearAll() {
        let ids = photos.map { $0.id }
        for id in ids {
            try? fm.removeItem(at: photoURL(id))
        }
        counts = [:]
        photos = []
        trips = []
        notes = [:]
        wishes = []
        seeded = true
        save()
    }
}
