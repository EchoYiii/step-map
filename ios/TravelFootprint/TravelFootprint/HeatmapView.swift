import SwiftUI

/// GitHub 开发者日历风格的年度热力图：一年一列周，每列 7 天，活动越多颜色越深
struct HeatmapView: View {
    let activity: [Date: Int]
    let year: Int

    private let cal = Calendar.current
    private let cell: CGFloat = 12
    private let gap: CGFloat = 3

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: gap) {
                    ForEach(weeks.indices, id: \.self) { index in
                        let week = weeks[index]
                        VStack(spacing: gap) {
                            ForEach(0..<7, id: \.self) { d in
                                if let date = week[d] {
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .fill(Palette.heat(activity[cal.startOfDay(for: date)] ?? 0))
                                        .frame(width: cell, height: cell)
                                } else {
                                    Color.clear
                                        .frame(width: cell, height: cell)
                                }
                            }
                        }
                        .id(index)
                    }
                }
                .padding(.vertical, 2)
                .padding(.horizontal, 1)
            }
            .onAppear {
                DispatchQueue.main.async {
                    if !weeks.isEmpty {
                        proxy.scrollTo(weeks.count - 1, anchor: .trailing)
                    }
                }
            }
        }
    }

    private var weeks: [[Date?]] {
        guard let jan1 = cal.date(from: DateComponents(year: year, month: 1, day: 1)) else { return [] }
        let start = cal.startOfDay(for: jan1)
        let leading = cal.component(.weekday, from: start) - 1   // 周日为一周的第一行
        var days: [Date?] = Array(repeating: nil, count: max(0, leading))
        var d = start
        var guardCount = 0
        while cal.component(.year, from: d) == year && guardCount < 400 {
            days.append(d)
            guard let next = cal.date(byAdding: .day, value: 1, to: d) else { break }
            d = next
            guardCount += 1
        }
        while days.count % 7 != 0 {
            days.append(nil)
        }
        var result: [[Date?]] = []
        var i = 0
        while i < days.count {
            let end = min(i + 7, days.count)
            result.append(Array(days[i..<end]))
            i += 7
        }
        return result
    }
}
