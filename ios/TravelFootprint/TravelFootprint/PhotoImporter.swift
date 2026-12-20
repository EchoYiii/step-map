import UIKit
import ImageIO
import CoreLocation

/// 待导入的一张照片
struct ImportCandidate: Identifiable {
    enum Source: String {
        case gps = "EXIF 定位"
        case nearest = "附近推断"
        case geocode = "地名反查"
        case manual = "手动选择"
        case trip = "归入旅程"
    }

    let id = UUID()
    let data: Data
    var thumb: UIImage?
    var date: Date
    var coordinate: CLLocationCoordinate2D?
    var place: String?
    var levelKey: String?
    var source: Source
    var tripID: String?

    var resolved: Bool { place != nil }
}

enum PhotoImporter {

    // MARK: 读取 EXIF（拍摄时间 + GPS）

    static func inspect(_ data: Data) -> (date: Date?, coordinate: CLLocationCoordinate2D?) {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as NSDictionary? else {
            return (nil, nil)
        }

        var date: Date?
        if let exif = props[kCGImagePropertyExifDictionary] as? NSDictionary,
           let str = exif[kCGImagePropertyExifDateTimeOriginal] as? String {
            date = parseExifDate(str)
        }
        if date == nil,
           let tiff = props[kCGImagePropertyTIFFDictionary] as? NSDictionary,
           let str = tiff[kCGImagePropertyTIFFDateTime] as? String {
            date = parseExifDate(str)
        }

        var coordinate: CLLocationCoordinate2D?
        if let gps = props[kCGImagePropertyGPSDictionary] as? NSDictionary,
           let lat = gps[kCGImagePropertyGPSLatitude] as? Double,
           let lon = gps[kCGImagePropertyGPSLongitude] as? Double {
            let latRef = (gps[kCGImagePropertyGPSLatitudeRef] as? String) ?? "N"
            let lonRef = (gps[kCGImagePropertyGPSLongitudeRef] as? String) ?? "E"
            let la = latRef.uppercased().hasPrefix("S") ? -lat : lat
            let lo = lonRef.uppercased().hasPrefix("W") ? -lon : lon
            if abs(la) > 0.0001 || abs(lo) > 0.0001 {
                coordinate = CLLocationCoordinate2D(latitude: la, longitude: lo)
            }
        }
        return (date, coordinate)
    }

    private static func parseExifDate(_ str: String) -> Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return f.date(from: str.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    // MARK: 生成候选（同步部分：EXIF 定位命中即给出地点）

    static func candidates(from items: [Data],
                           fixedPlace: String? = nil,
                           fixedLevel: String? = nil,
                           tripID: String? = nil) -> [ImportCandidate] {
        let geo = GeoStore.shared
        var result: [ImportCandidate] = []
        for data in items {
            guard let img = UIImage(data: data) else { continue }
            let info = inspect(data)
            let date = info.date ?? Date()
            let coord = info.coordinate
            var candidate = ImportCandidate(
                data: data,
                thumb: thumbnail(img, size: 300),
                date: date,
                coordinate: coord,
                place: nil,
                levelKey: nil,
                source: .manual,
                tripID: tripID
            )
            if let fp = fixedPlace {
                candidate.place = fp
                candidate.levelKey = fixedLevel ?? geo.find(name: fp)?.levelKey
                candidate.source = .trip
            } else if let co = coord, let region = geo.locate(latitude: co.latitude, longitude: co.longitude) {
                candidate.place = region.name
                candidate.levelKey = region.levelKey
                candidate.source = region.levelKey == "world" && !GeoStore.contains(region, latitude: co.latitude, longitude: co.longitude) ? .nearest : .gps
            }
            result.append(candidate)
        }
        return result
    }

    // MARK: 有坐标但没匹配到板块时，反查地名

    static func reverseGeocode(_ coord: CLLocationCoordinate2D, completion: @escaping (String?, String?) -> Void) {
        let geocoder = CLGeocoder()
        let location = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "zh_CN")) { placemarks, _ in
            guard let p = placemarks?.first else {
                completion(nil, nil)
                return
            }
            let geo = GeoStore.shared
            let names: [String] = [p.administrativeArea, p.locality, p.subAdministrativeArea, p.country, p.name].compactMap { $0 }
            for name in names {
                if let r = geo.find(name: name) {
                    completion(r.name, r.levelKey)
                    return
                }
            }
            completion(nil, nil)
        }
    }

    // MARK: 图片处理

    static func downscale(_ data: Data, maxDim: CGFloat = 1600, quality: CGFloat = 0.82) -> Data? {
        guard let img = UIImage(data: data) else { return nil }
        return downscale(img, maxDim: maxDim, quality: quality) ?? data
    }

    static func downscale(_ img: UIImage, maxDim: CGFloat, quality: CGFloat) -> Data? {
        let w = img.size.width
        let h = img.size.height
        guard w > 0, h > 0 else { return nil }
        let scale = min(1, maxDim / max(w, h))
        let target = CGSize(width: max(1, (w * scale).rounded()), height: max(1, (h * scale).rounded()))
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = true
        let out = UIGraphicsImageRenderer(size: target, format: fmt).image { _ in
            img.draw(in: CGRect(origin: .zero, size: target))
        }
        return out.jpegData(compressionQuality: quality)
    }

    static func thumbnail(_ img: UIImage, size: CGFloat) -> UIImage? {
        let w = img.size.width
        let h = img.size.height
        guard w > 0, h > 0 else { return nil }
        let s = min(1, size / max(w, h))
        let target = CGSize(width: max(1, (w * s).rounded()), height: max(1, (h * s).rounded()))
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = true
        return UIGraphicsImageRenderer(size: target, format: fmt).image { _ in
            img.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
