import SwiftUI
import MapKit
import PhotosUI

/// 全屏点亮地图：以地图为焦点，点板块查看详情、点亮 / 取消点亮、写随笔、加照片
struct MapFocusView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let initialLevel: String
    let initialSelectedID: String?

    @State private var levelKey = "world"
    @State private var selectedID: String?
    @State private var focusRegion: MKCoordinateRegion?
    @State private var focusToken = 0
    @State private var draftCount = 1
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var importing = false
    @State private var toast: String?
    @State private var confirmCancel = false
    @State private var didInit = false

    init(initialLevel: String, initialSelectedID: String? = nil) {
        self.initialLevel = initialLevel
        self.initialSelectedID = initialSelectedID
    }

    private var level: GeoLevel {
        GeoStore.shared.level(levelKey) ?? GeoStore.shared.levels[0]
    }

    private var selected: GeoRegion? {
        guard let id = selectedID else { return nil }
        return GeoStore.shared.region(id: id)
    }

    private var drillKey: String? {
        guard let r = selected else { return nil }
        if r.levelKey == "world" && r.name == "中国" { return "china" }
        if r.levelKey == "china" && r.name == "四川省" { return "city" }
        return nil
    }

    var body: some View {
        ZStack {
            PolygonMapView(
                level: level,
                counts: app.counts,
                selectedID: selectedID,
                focusRegion: focusRegion,
                focusToken: focusToken
            ) { region in
                select(region)
            }
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                Spacer()
                if let region = selected {
                    detailCard(region)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .background(Palette.bg)
        .toast($toast)
        .onAppear { setupIfNeeded() }
        .onChange(of: selectedID) { _, _ in
            if let r = selected {
                draftCount = max(1, app.count(for: r))
            }
        }
        .onChange(of: pickerItems) { _, items in
            if !items.isEmpty { handlePicked(items) }
        }
        .confirmationDialog(
            "取消点亮「\(selected?.name ?? "")」？",
            isPresented: $confirmCancel,
            titleVisibility: .visible
        ) {
            Button("取消点亮", role: .destructive) { cancelLight() }
            Button("再想想", role: .cancel) {}
        } message: {
            Text("取消后这块板块会恢复为未点亮状态。")
        }
    }

    // MARK: 顶部栏

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                Feedback.tap()
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(Palette.ink)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Color.white.opacity(0.96)))
                    .shadow(color: Palette.shadow.opacity(0.2), radius: 10, x: 0, y: 4)
            }
            .buttonStyle(.plain)

            Spacer()

            HStack(spacing: 4) {
                ForEach(GeoStore.shared.levels) { lv in
                    Button {
                        switchLevel(lv.id)
                    } label: {
                        Text(lv.label)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundColor(levelKey == lv.id ? .white : Palette.sub)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(
                                    levelKey == lv.id
                                        ? AnyShapeStyle(Palette.ctaGradient)
                                        : AnyShapeStyle(Color.clear)
                                )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Capsule().fill(Color.white.opacity(0.96)))
            .shadow(color: Palette.shadow.opacity(0.2), radius: 10, x: 0, y: 4)

            Spacer()

            Color.clear.frame(width: 42, height: 42)
        }
    }

    // MARK: 板块详情卡片

    private func detailCard(_ region: GeoRegion) -> some View {
        let c = app.count(for: region)
        let placePhotos = app.photos(inPlace: region.name)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(region.name)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Text("\(levelTitle(region.levelKey)) · " + (c > 0 ? "已点亮 · 到访 \(c) 次" : "尚未点亮"))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Palette.sub)
                }
                Spacer()
                ZStack {
                    Circle()
                        .fill(Palette.pink(c))
                        .frame(width: 46, height: 46)
                    Text(c > 0 ? "\(c)" : "○")
                        .font(.system(size: c > 0 ? 20 : 18, weight: .heavy, design: .rounded))
                        .foregroundColor(c >= 4 ? .white : Palette.coralDeep)
                }
            }

            HStack(spacing: 8) {
                Text("到访次数")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Palette.sub)
                ForEach(1..<6, id: \.self) { n in
                    Button {
                        Feedback.select()
                        draftCount = n
                    } label: {
                        Text(n == 5 ? "5+" : "\(n)")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(draftCount == n ? (n >= 3 ? .white : Palette.coralDeep) : Palette.ink.opacity(0.65))
                            .frame(width: 34, height: 30)
                            .background(Capsule().fill(draftCount == n ? Palette.pink(n) : Palette.bg))
                            .overlay(
                                Capsule().stroke(
                                    draftCount == n ? Palette.coralDeep.opacity(0.65) : Palette.line,
                                    lineWidth: 1
                                )
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }

            TextField(
                "写一句关于这里的随笔…",
                text: Binding(
                    get: { app.note(for: region) },
                    set: { app.setNote($0, for: region) }
                ),
                axis: .vertical
            )
            .font(.system(size: 14))
            .foregroundColor(Palette.ink)
            .lineLimit(1...3)
            .fieldStyle()

            if !placePhotos.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(placePhotos.prefix(8))) { p in
                            LocalPhotoView(url: app.photoURL(p.id))
                                .frame(width: 46, height: 46)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
            }

            if let dk = drillKey {
                Button {
                    switchLevel(dk)
                } label: {
                    HStack(spacing: 4) {
                        Text("进入「\(GeoStore.shared.level(dk)?.label ?? "")」各板块")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(Palette.lav)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $pickerItems, maxSelectionCount: 10, matching: .images) {
                    HStack(spacing: 5) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 13, weight: .semibold))
                        Text("加照片")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(Palette.ink)
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(Capsule().fill(Palette.lavSoft))
                }

                if c > 0 {
                    Button {
                        Feedback.tap()
                        confirmCancel = true
                    } label: {
                        Text("取消点亮")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(Palette.coralDeep)
                            .padding(.horizontal, 14)
                            .frame(height: 44)
                            .background(Capsule().fill(Color(hex: 0xFFE7EE)))
                    }
                    .buttonStyle(PressableStyle())
                }

                Spacer(minLength: 0)

                Text(importing ? "正在添加…" : "")
                    .font(.system(size: 12))
                    .foregroundColor(Palette.sub)
            }

            Button {
                lightUp(region)
            } label: {
                Text(primaryTitle(c))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(Capsule().fill(Palette.ctaGradient))
                    .opacity(c > 0 && draftCount == c ? 0.55 : 1)
            }
            .buttonStyle(PressableStyle())
            .disabled(c > 0 && draftCount == c)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white)
        )
        .shadow(color: Palette.shadow.opacity(0.25), radius: 24, x: 0, y: 12)
    }

    // MARK: 操作

    private func setupIfNeeded() {
        guard !didInit else { return }
        didInit = true
        if let sid = initialSelectedID, let r = GeoStore.shared.region(id: sid) {
            levelKey = r.levelKey
            selectedID = r.id
            draftCount = max(1, app.count(for: r))
            focusRegion = r.focusRegion
            focusToken += 1
        } else if GeoStore.shared.level(initialLevel) != nil {
            levelKey = initialLevel
        }
    }

    private func switchLevel(_ key: String) {
        Feedback.select()
        levelKey = key
        selectedID = nil
        focusRegion = GeoStore.shared.level(key)?.initialRegion
        focusToken += 1
    }

    private func select(_ region: GeoRegion) {
        Feedback.tap()
        selectedID = region.id
        draftCount = max(1, app.count(for: region))
        focusRegion = region.focusRegion
        focusToken += 1
    }

    private func lightUp(_ region: GeoRegion) {
        let v = max(1, min(5, draftCount))
        app.setCount(v, for: region)
        Feedback.lightUp()
        toast = "「\(region.name)」已点亮 · \(v) 次到访"
    }

    private func cancelLight() {
        guard let region = selected else { return }
        app.setCount(0, for: region)
        Feedback.warning()
        toast = "已取消点亮「\(region.name)」"
    }

    private func handlePicked(_ items: [PhotosPickerItem]) {
        guard let region = selected, !importing else { return }
        importing = true
        let place = region.name
        let lv = region.levelKey
        Task {
            var datas: [Data] = []
            for item in items {
                if let d = try? await item.loadTransferable(type: Data.self) {
                    datas.append(d)
                }
            }
            let candidates = PhotoImporter.candidates(from: datas, fixedPlace: place, fixedLevel: lv, tripID: nil)
            DispatchQueue.main.async {
                let n = app.commitImport(candidates)
                importing = false
                pickerItems = []
                toast = n > 0 ? "已添加 \(n) 张照片到「\(place)」" : "照片读取失败，请重试"
            }
        }
    }

    private func primaryTitle(_ c: Int) -> String {
        if c == 0 { return "点亮 · \(draftCount) 次到访" }
        if draftCount == c { return "已点亮 · \(c) 次到访" }
        return "更新为 \(draftCount) 次到访"
    }

    private func levelTitle(_ key: String) -> String {
        switch key {
        case "world": return "国家板块"
        case "china": return "省份板块"
        case "city": return "城区板块"
        default: return "板块"
        }
    }
}
