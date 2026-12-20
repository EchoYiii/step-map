import SwiftUI
import UIKit

// MARK: - Pastel Soft 设计变量

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

enum Palette {
    static let bg = Color(hex: 0xFFF8F6)
    static let card = Color.white
    static let ink = Color(hex: 0x3A3145)
    static let sub = Color(hex: 0x8B8197)
    static let line = Color(hex: 0xF1E7EF)
    static let coral = Color(hex: 0xFFB5C2)
    static let coralDeep = Color(hex: 0xF6739C)
    static let lav = Color(hex: 0x9B7ACC)
    static let lavSoft = Color(hex: 0xEFE7FB)
    static let offFill = Color(hex: 0xF4F1F8)

    /// 到访 1–5 次对应的五级粉色（与网页版一致）
    static let pinkHexes: [UInt32] = [0xFFDCE5, 0xFFBDCF, 0xFF98B5, 0xF6739C, 0xDF4F85]

    static func pinkHex(_ count: Int) -> UInt32 {
        guard count > 0 else { return 0xF4F1F8 }
        return pinkHexes[min(count, 5) - 1]
    }

    static func pink(_ count: Int) -> Color {
        Color(hex: pinkHex(count))
    }

    /// 回忆日历热力色：次数越多越深
    static func heat(_ count: Int) -> Color {
        switch count {
        case ..<1: return Color(hex: 0xF1ECF6)
        case 1: return Color(hex: 0xFFDCE5)
        case 2: return Color(hex: 0xFFBDCF)
        case 3...4: return Color(hex: 0xFF98B5)
        case 5...7: return Color(hex: 0xF6739C)
        default: return Color(hex: 0xDF4F85)
        }
    }

    static let pageGradient = LinearGradient(
        colors: [Color(hex: 0xFFF8F6), Color(hex: 0xFBF4FF), Color(hex: 0xFFF5F9)],
        startPoint: .top,
        endPoint: .bottom
    )

    static let heroGradient = LinearGradient(
        colors: [Color(hex: 0xFFE4EE), Color(hex: 0xE6DCFF), Color(hex: 0xFFF0F5)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let ctaGradient = LinearGradient(
        colors: [Color(hex: 0xFF9DB8), Color(hex: 0xB58BE8)],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let shadow = Color(hex: 0xC9A6C8)
}

// MARK: - 通用修饰

extension View {
    func softCard(radius: CGFloat = 24, padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color.white)
            )
            .shadow(color: Palette.shadow.opacity(0.16), radius: 18, x: 0, y: 10)
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - 日期格式

enum Fmt {
    static let day: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy.MM.dd"
        return f
    }()

    static let monthDay: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "MM.dd"
        return f
    }()

    static let isoDay: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        var c = DateComponents()
        c.year = y
        c.month = m
        c.day = d
        c.hour = 12
        return Calendar.current.date(from: c) ?? Date()
    }

    /// 2026.10.01 – 10.04（跨年时两端都带年份）
    static func rangeText(_ s: Date, _ e: Date) -> String {
        let cal = Calendar.current
        if cal.isDate(s, inSameDayAs: e) { return day.string(from: s) }
        if cal.component(.year, from: s) == cal.component(.year, from: e) {
            return "\(day.string(from: s)) – \(monthDay.string(from: e))"
        }
        return "\(day.string(from: s)) – \(day.string(from: e))"
    }

    static func days(_ s: Date, _ e: Date) -> Int {
        let cal = Calendar.current
        let a = cal.startOfDay(for: s)
        let b = cal.startOfDay(for: e)
        let diff = cal.dateComponents([.day], from: a, to: b).day ?? 0
        return max(1, diff + 1)
    }
}

// MARK: - 层级文案

enum LevelMeta {
    static func label(_ key: String) -> String {
        switch key {
        case "world": return "国家"
        case "china": return "省份"
        case "city": return "城区"
        default: return "地方"
        }
    }

    static func emoji(_ key: String) -> String {
        switch key {
        case "world": return "🌍"
        case "china": return "🏯"
        case "city": return "🏙️"
        default: return "📍"
        }
    }
}
