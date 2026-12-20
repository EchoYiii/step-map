import Foundation
import MapKit
import CoreLocation

/// 一个可点亮的板块（国家 / 省份 / 城区）
struct GeoRegion: Identifiable, Equatable {
    let id: String              // "world:中国" / "china:四川省" / "city:锦江区"
    let levelKey: String
    let index: Int
    let name: String
    let center: CLLocationCoordinate2D
    let polygons: [[[CLLocationCoordinate2D]]]   // 多边形 → 环 → 坐标

    static func == (a: GeoRegion, b: GeoRegion) -> Bool { a.id == b.id }

    /// 以该板块为中心的相机区域（用于点击后聚焦）
    var focusRegion: MKCoordinateRegion {
        var minLat = 90.0, maxLat = -90.0, minLon = 180.0, maxLon = -180.0
        for poly in polygons {
            for ring in poly {
                for c in ring {
                    minLat = min(minLat, c.latitude)
                    maxLat = max(maxLat, c.latitude)
                    minLon = min(minLon, c.longitude)
                    maxLon = max(maxLon, c.longitude)
                }
            }
        }
        if minLat > maxLat {
            return MKCoordinateRegion(center: center, latitudinalMeters: 800_000, longitudinalMeters: 800_000)
        }
        let spanLat = min(140.0, max((maxLat - minLat) * 2.2, 0.35))
        let spanLon = min(350.0, max((maxLon - minLon) * 2.0, 0.35))
        let mid = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2)
        return MKCoordinateRegion(center: mid, span: MKCoordinateSpan(latitudeDelta: spanLat, longitudeDelta: spanLon))
    }
}

struct GeoLevel: Identifiable {
    let id: String              // world / china / city
    let label: String           // 世界 / 中国 / 城市
    let initialRegion: MKCoordinateRegion
    let regions: [GeoRegion]
}

/// 内置地理数据（geo.json）的加载与空间查询
final class GeoStore {
    static let shared = GeoStore()

    /// 从浅到深：世界 → 中国 → 城市
    let levels: [GeoLevel]

    private let regionByID: [String: GeoRegion]
    private let regionByName: [String: GeoRegion]
    private let regionByNormalized: [String: GeoRegion]

    private struct RawFile: Decodable {
        let levels: [RawLevel]
    }

    private struct RawLevel: Decodable {
        let key: String
        let label: String
        let center: [Double]
        let regions: [RawRegion]
    }

    private struct RawRegion: Decodable {
        let n: String
        let p: [Double]
        let g: [[[[Double]]]]
    }

    private init() {
        var builtLevels: [GeoLevel] = []
        var byID: [String: GeoRegion] = [:]
        var byName: [String: GeoRegion] = [:]
        var byNorm: [String: GeoRegion] = [:]

        if let url = Bundle.main.url(forResource: "geo", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let raw = try? JSONDecoder().decode(RawFile.self, from: data) {
            for lv in raw.levels {
                var regions: [GeoRegion] = []
                for (i, r) in lv.regions.enumerated() {
                    let polys: [[[CLLocationCoordinate2D]]] = r.g.map { poly in
                        poly.map { ring in
                            ring.compactMap { pt -> CLLocationCoordinate2D? in
                                guard pt.count >= 2 else { return nil }
                                return CLLocationCoordinate2D(latitude: pt[1], longitude: pt[0])
                            }
                        }
                    }
                    let lat = r.p.count > 1 ? r.p[0] : 0
                    let lon = r.p.count > 1 ? r.p[1] : 0
                    let region = GeoRegion(
                        id: "\(lv.key):\(r.n)",
                        levelKey: lv.key,
                        index: i,
                        name: r.n,
                        center: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                        polygons: polys
                    )
                    regions.append(region)
                    byID[region.id] = region
                    // 深层级覆盖浅层级同名板块
                    byName[r.n] = region
                    let norm = GeoStore.normalize(r.n)
                    if !norm.isEmpty { byNorm[norm] = region }
                }
                let cLat = lv.center.count > 1 ? lv.center[0] : 20
                let cLon = lv.center.count > 1 ? lv.center[1] : 15
                let region = MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: cLat, longitude: cLon),
                    span: GeoStore.span(for: lv.key)
                )
                builtLevels.append(GeoLevel(id: lv.key, label: lv.label, initialRegion: region, regions: regions))
            }
        }

        // 保证顺序为 世界 / 中国 / 城市
        let order = ["world", "china", "city"]
        levels = builtLevels.sorted { (order.firstIndex(of: $0.id) ?? 9) < (order.firstIndex(of: $1.id) ?? 9) }
        regionByID = byID
        regionByName = byName
        regionByNormalized = byNorm
    }

    // MARK: 查询

    static func span(for key: String) -> MKCoordinateSpan {
        switch key {
        case "world": return MKCoordinateSpan(latitudeDelta: 125, longitudeDelta: 340)
        case "china": return MKCoordinateSpan(latitudeDelta: 40, longitudeDelta: 62)
        default: return MKCoordinateSpan(latitudeDelta: 0.55, longitudeDelta: 0.55)
        }
    }

    func level(_ key: String) -> GeoLevel? {
        levels.first { $0.id == key }
    }

    func region(id: String) -> GeoRegion? {
        regionByID[id]
    }

    static func normalize(_ s: String) -> String {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        let suffixes = ["特别行政区", "维吾尔自治区", "壮族自治区", "回族自治区", "自治区", "自治州", "自治县", "省", "市", "县", "区"]
        var changed = true
        while changed {
            changed = false
            for suf in suffixes where t.hasSuffix(suf) && t.count > suf.count + 1 {
                t = String(t.dropLast(suf.count))
                changed = true
            }
        }
        return t
    }

    /// 按名称查找板块：精确 → 去后缀 → 前缀包含
    func find(name: String) -> GeoRegion? {
        let raw = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.isEmpty { return nil }
        if let r = regionByName[raw] { return r }
        let norm = GeoStore.normalize(raw)
        if norm.isEmpty { return nil }
        if let r = regionByNormalized[norm] { return r }
        if norm.count >= 2 {
            for (key, value) in regionByNormalized where key.count >= 2 {
                if key.hasPrefix(norm) || norm.hasPrefix(key) { return value }
            }
        }
        return nil
    }

    // MARK: 坐标 → 板块

    /// 由经纬度定位最深的板块：城区 → 省份 → 国家，都没命中时取 350km 内最近的中心
    func locate(latitude: Double, longitude: Double) -> GeoRegion? {
        for key in ["city", "china", "world"] {
            guard let lv = level(key) else { continue }
            for r in lv.regions where GeoStore.contains(r, latitude: latitude, longitude: longitude) {
                return r
            }
        }
        return nearest(latitude: latitude, longitude: longitude, maxKm: 350)
    }

    func nearest(latitude: Double, longitude: Double, maxKm: Double) -> GeoRegion? {
        var bestRegion: GeoRegion?
        var bestDistance = maxKm
        for key in ["city", "china", "world"] {
            guard let lv = level(key) else { continue }
            for r in lv.regions {
                let d = GeoStore.distanceKm(latitude, longitude, r.center.latitude, r.center.longitude)
                if d < bestDistance {
                    bestDistance = d
                    bestRegion = r
                }
            }
        }
        return bestRegion
    }

    static func contains(_ region: GeoRegion, latitude: Double, longitude: Double) -> Bool {
        for poly in region.polygons {
            guard let outer = poly.first, outer.count >= 3 else { continue }
            if !pointInRing(outer, latitude: latitude, longitude: longitude) { continue }
            var inHole = false
            for hole in poly.dropFirst() where hole.count >= 3 {
                if pointInRing(hole, latitude: latitude, longitude: longitude) {
                    inHole = true
                    break
                }
            }
            if !inHole { return true }
        }
        return false
    }

    static func pointInRing(_ ring: [CLLocationCoordinate2D], latitude: Double, longitude: Double) -> Bool {
        var inside = false
        var j = ring.count - 1
        for i in 0..<ring.count {
            let xi = ring[i].longitude, yi = ring[i].latitude
            let xj = ring[j].longitude, yj = ring[j].latitude
            if ((yi > latitude) != (yj > latitude)) {
                let cross = (xj - xi) * (latitude - yi) / (yj - yi) + xi
                if longitude < cross { inside.toggle() }
            }
            j = i
        }
        return inside
    }

    static func distanceKm(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Double {
        let r = 6371.0
        let dLat = (lat2 - lat1) * .pi / 180
        let dLon = (lon2 - lon1) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2) + cos(lat1 * .pi / 180) * cos(lat2 * .pi / 180) * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(max(0, 1 - a)))
        return r * c
    }
}
