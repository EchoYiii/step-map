import SwiftUI

struct MapFocusTarget: Identifiable {
    let id = UUID()
    var levelKey: String
    var regionID: String?
}

struct HomeView: View {
    @EnvironmentObject var app: AppState
    @State private var mapTarget: MapFocusTarget?
    @State private var showImport = false
    @State private var showTripEditor = false

    private var year: Int {
        Calendar.current.component(.year, from: Date())
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                header
                globeCard
                quickActions
                highlightSection
                calendarCard
                Color.clear.frame(height: 110)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
        }
        .fullScreenCover(item: $mapTarget) { target in
            MapFocusView(initialLevel: target.levelKey, initialSelectedID: target.regionID)
                .environmentObject(app)
        }
        .sheet(isPresented: $showImport) {
            BatchImportView().environmentObject(app)
        }
        .sheet(isPresented: $showTripEditor) {
            TripEditorView().environmentObject(app)
        }
    }

    // MARK: 顶部问候

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Hi, \(app.settings.nickname)")
                    .font(.system(size: 25, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.ink)
                Text(app.settings.signature)
                    .font(.system(size: 13))
                    .foregroundColor(Palette.sub)
            }
            Spacer()
            ZStack {
                Circle()
                    .fill(Palette.heroGradient)
                    .frame(width: 46, height: 46)
                Text("🧭")
                    .font(.system(size: 22))
            }
            .shadow(color: Palette.shadow.opacity(0.2), radius: 8, x: 0, y: 4)
        }
    }

    // MARK: 3D 地球仪卡片

    private var globeCard: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("点亮地图")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Text("拖动旋转 · 轻点展开全屏 · 去过的地方会被点亮")
                        .font(.system(size: 11))
                        .foregroundColor(Palette.sub)
                }
                Spacer()
                Button {
                    Feedback.tap()
                    openMap(level: "world", regionID: nil)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 11, weight: .bold))
                        Text("全屏")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(Palette.ink.opacity(0.82))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.white.opacity(0.9)))
                    .shadow(color: Palette.shadow.opacity(0.15), radius: 6, x: 0, y: 3)
                }
                .buttonStyle(PressableStyle())
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.85), Color.white.opacity(0)],
                            center: .center,
                            startRadius: 20,
                            endRadius: 140
                        )
                    )
                    .frame(width: 280, height: 280)
                GlobeView(counts: app.counts) {
                    openMap(level: "world", regionID: nil)
                }
                .frame(height: 286)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 286)
        }
        .background(Palette.heroGradient)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: Palette.shadow.opacity(0.2), radius: 20, x: 0, y: 12)
    }

    // MARK: 快捷入口

    private var quickActions: some View {
        HStack(spacing: 12) {
            QuickActionCard(symbol: "photo.on.rectangle.angled", title: "导入照片", caption: "自动识别地点并生成旅程") {
                showImport = true
            }
            QuickActionCard(symbol: "airplane.departure", title: "补录旅程", caption: "手动添加一段旅行") {
                showTripEditor = true
            }
        }
    }

    // MARK: 高光足迹

    private var highlightSection: some View {
        let tops = app.topLit(limit: 10)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("高光足迹")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.ink)
                Spacer()
                Text("已点亮 \(app.litWorld) 国 · \(app.litChina) 省 · \(app.litCity) 城区")
                    .font(.system(size: 12))
                    .foregroundColor(Palette.sub)
            }

            if tops.isEmpty {
                EmptyHint(symbol: "mappin.and.ellipse", title: "还没有点亮的板块", desc: "展开全屏地图点一下，或导入照片自动点亮")
                    .softCard()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(tops) { item in
                            Button {
                                Feedback.tap()
                                openMap(level: item.region.levelKey, regionID: item.region.id)
                            } label: {
                                LitCard(item: item)
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 2)
                }
            }
        }
    }

    // MARK: 回忆日历

    private var calendarCard: some View {
        let map = app.activity(for: year)
        let activeDays = map.values.filter { $0 > 0 }.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("回忆日历")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.ink)
                Spacer()
                Text("\(year) 年 · \(activeDays) 天在路上")
                    .font(.system(size: 12))
                    .foregroundColor(Palette.sub)
            }
            HeatmapView(activity: map, year: year)
            HStack(spacing: 4) {
                Spacer()
                Text("少")
                    .font(.system(size: 10))
                    .foregroundColor(Palette.sub)
                ForEach([0, 1, 2, 3, 5, 8], id: \.self) { c in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Palette.heat(c))
                        .frame(width: 10, height: 10)
                }
                Text("多")
                    .font(.system(size: 10))
                    .foregroundColor(Palette.sub)
            }
        }
        .softCard(radius: 24, padding: 16)
    }

    private func openMap(level: String, regionID: String?) {
        mapTarget = MapFocusTarget(levelKey: level, regionID: regionID)
    }
}

// MARK: - 局部组件

private struct QuickActionCard: View {
    let symbol: String
    let title: String
    let caption: String
    let action: () -> Void

    var body: some View {
        Button {
            Feedback.tap()
            action()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Palette.coralDeep)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Color(hex: 0xFFE7EE)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Text(caption)
                        .font(.system(size: 10))
                        .foregroundColor(Palette.sub)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
            .shadow(color: Palette.shadow.opacity(0.14), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(PressableStyle())
    }
}

private struct LitCard: View {
    let item: LitItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(LevelMeta.emoji(item.region.levelKey))
                    .font(.system(size: 20))
                Spacer()
                Text("\(item.count) 次")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(item.count >= 4 ? .white : Palette.coralDeep)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule().fill(
                            item.count >= 4
                                ? AnyShapeStyle(Palette.ctaGradient)
                                : AnyShapeStyle(Palette.pinks[0].opacity(0.7))
                        )
                    )
            }
            Text(item.region.name)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(LevelMeta.label(item.region.levelKey) + "板块")
                .font(.system(size: 11))
                .foregroundColor(Palette.sub)
        }
        .frame(width: 122, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Palette.pink(max(1, item.count)).opacity(0.75), lineWidth: 1.5)
        )
        .shadow(color: Palette.shadow.opacity(0.15), radius: 12, x: 0, y: 6)
    }
}
