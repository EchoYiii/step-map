import SwiftUI

/// 旅程：时间轴（按年份倒序）
struct TripsView: View {
    @EnvironmentObject var app: AppState
    @State private var showEditor = false
    @State private var detailTrip: Trip?

    private struct YearGroup: Identifiable {
        let id: Int
        let trips: [Trip]
    }

    private var groups: [YearGroup] {
        let cal = Calendar.current
        let sorted = app.trips.sorted { $0.startDate > $1.startDate }
        var dict: [Int: [Trip]] = [:]
        for t in sorted {
            let y = cal.component(.year, from: t.startDate)
            dict[y, default: []].append(t)
        }
        return dict.keys.sorted(by: >).map { YearGroup(id: $0, trips: dict[$0] ?? []) }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("旅程")
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.ink)
                        Text("\(app.trips.count) 段旅程 · \(app.photos.count) 张照片")
                            .font(.system(size: 13))
                            .foregroundColor(Palette.sub)
                    }
                    Spacer()
                    Button {
                        Feedback.tap()
                        showEditor = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .bold))
                            Text("补录")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(Capsule().fill(Palette.ctaGradient))
                    }
                    .buttonStyle(PressableStyle())
                }

                timeline

                Color.clear.frame(height: 110)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
        }
        .sheet(isPresented: $showEditor) {
            TripEditorView().environmentObject(app)
        }
        .sheet(item: $detailTrip) { t in
            TripDetailView(tripID: t.id).environmentObject(app)
        }
    }

    @ViewBuilder
    private var timeline: some View {
        if groups.isEmpty {
            VStack(spacing: 14) {
                EmptyHint(symbol: "airplane", title: "还没有旅程记录", desc: "点右上角「补录」手动添加，或从首页导入照片自动生成")
                PillButton(title: "补录第一段旅程", systemImage: "plus", expand: true) {
                    showEditor = true
                }
            }
            .softCard()
        } else {
            VStack(alignment: .leading, spacing: 24) {
                ForEach(groups) { g in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(String(g.id))
                                .font(.system(size: 30, weight: .heavy, design: .rounded))
                                .foregroundColor(Palette.coral)
                            Text("年")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Palette.sub)
                            Text("· \(g.trips.count) 段旅程")
                                .font(.system(size: 12))
                                .foregroundColor(Palette.sub)
                        }
                        ForEach(g.trips) { t in
                            Button {
                                Feedback.tap()
                                detailTrip = t
                            } label: {
                                TimelineRow(trip: t, photoURLs: app.photos(for: t).map { app.photoURL($0.id) })
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 时间轴行

private struct TimelineRow: View {
    let trip: Trip
    let photoURLs: [URL]

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(Palette.ctaGradient)
                .frame(width: 12, height: 12)
                .padding(.top, 22)
            card
                .padding(.leading, 2)
        }
        .background(alignment: .topLeading) {
            Rectangle()
                .fill(Palette.coral.opacity(0.35))
                .frame(width: 2)
                .padding(.top, 34)
                .padding(.leading, 5)
                .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Text(trip.emoji)
                    .font(.system(size: 20))
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Palette.heroGradient))
                VStack(alignment: .leading, spacing: 2) {
                    Text(trip.title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                        .lineLimit(1)
                    Text(trip.dateText + " · \(trip.days) 天")
                        .font(.system(size: 11))
                        .foregroundColor(Palette.sub)
                }
                Spacer(minLength: 0)
                Text(trip.place)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.coralDeep)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color(hex: 0xFFE7EE)))
                    .lineLimit(1)
            }

            if !trip.note.isEmpty {
                Text(trip.note)
                    .font(.system(size: 13))
                    .foregroundColor(Palette.sub)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }

            if !photoURLs.isEmpty {
                HStack(spacing: 6) {
                    ForEach(Array(photoURLs.prefix(4)), id: \.self) { url in
                        LocalPhotoView(url: url)
                            .frame(width: 52, height: 52)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    if photoURLs.count > 4 {
                        Text("+\(photoURLs.count - 4)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.sub)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
        .shadow(color: Palette.shadow.opacity(0.14), radius: 12, x: 0, y: 6)
    }
}
