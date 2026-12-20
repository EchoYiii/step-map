import SwiftUI
import PhotosUI
import UIKit

/// 批量导入照片：EXIF 定位 / 地名反查 → 自动点亮地点 → 按地点与日期整理成旅程
struct BatchImportView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var picked: [PhotosPickerItem] = []
    @State private var candidates: [ImportCandidate] = []
    @State private var loading = false
    @State private var resolving = false
    @State private var pickerTarget: ImportCandidate?
    @State private var toast: String?

    private var readyCount: Int {
        candidates.filter { $0.resolved }.count
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(
                title: "导入照片",
                subtitle: "按 GPS 定位，自动点亮地点并整理成旅程",
                onClose: { dismiss() }
            )
            .padding(.horizontal, 20)
            .padding(.top, 18)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    PhotosPicker(selection: $picked, maxSelectionCount: 30, matching: .images) {
                        VStack(spacing: 8) {
                            Image(systemName: "photo.stack")
                                .font(.system(size: 26, weight: .semibold))
                                .foregroundColor(Palette.coralDeep)
                            Text("选择照片")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(Palette.ink)
                            Text("一次最多选 30 张")
                                .font(.system(size: 11))
                                .foregroundColor(Palette.sub)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 22)
                        .padding(.horizontal, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(
                                    Palette.coral.opacity(0.85),
                                    style: StrokeStyle(lineWidth: 1.6, dash: [7, 6])
                                )
                        )
                    }
                    .buttonStyle(PressableStyle())

                    if loading || resolving {
                        HStack(spacing: 8) {
                            ProgressView()
                                .tint(Palette.coralDeep)
                            Text(loading ? "正在读取照片…" : "正在反查照片地点…")
                                .font(.system(size: 13))
                                .foregroundColor(Palette.sub)
                        }
                    }

                    if !candidates.isEmpty {
                        HStack {
                            Text("识别结果")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(Palette.ink)
                            Spacer()
                            Text("\(readyCount) / \(candidates.count) 张可加入")
                                .font(.system(size: 12))
                                .foregroundColor(Palette.sub)
                        }
                        ForEach(candidates) { c in
                            candidateRow(c)
                        }
                    } else if !loading {
                        EmptyHint(
                            symbol: "photo.on.rectangle.angled",
                            title: "还没有选择照片",
                            desc: "选几张旅途照片开始导入"
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 30)
            }
        }
        .background(Palette.bg.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Button {
                commit()
            } label: {
                Text(readyCount > 0 ? "添加到旅程（\(readyCount) 张）" : "请先选择照片并确认地点")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(Capsule().fill(Palette.ctaGradient))
                    .opacity(readyCount > 0 ? 1 : 0.45)
            }
            .buttonStyle(PressableStyle())
            .disabled(readyCount == 0)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(Palette.bg.opacity(0.96))
        }
        .toast($toast)
        .onChange(of: picked) { _, items in
            if !items.isEmpty { load(items) }
        }
        .sheet(item: $pickerTarget) { target in
            RegionPickerSheet(title: "选择地点", preselect: target.place) { region in
                assign(target.id, region: region)
            }
            .environmentObject(app)
        }
    }

    // MARK: 候选行

    private func candidateRow(_ c: ImportCandidate) -> some View {
        HStack(spacing: 12) {
            Group {
                if let thumb = c.thumb {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                } else {
                    Palette.lavSoft
                }
            }
            .frame(width: 58, height: 58)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                if let place = c.place {
                    Text(place)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                } else {
                    Text("未识别到地点")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.coralDeep)
                }
                Text(Fmt.day.string(from: c.date) + " · " + c.source.rawValue)
                    .font(.system(size: 11))
                    .foregroundColor(Palette.sub)
            }
            Spacer(minLength: 0)

            Button {
                Feedback.tap()
                pickerTarget = c
            } label: {
                Text(c.place == nil ? "选地点" : "改")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(c.place == nil ? .white : Palette.ink)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(
                        Capsule().fill(
                            c.place == nil
                                ? AnyShapeStyle(Palette.ctaGradient)
                                : AnyShapeStyle(Palette.lavSoft)
                        )
                    )
            }
            .buttonStyle(PressableStyle())

            Button {
                Feedback.tap()
                candidates.removeAll { $0.id == c.id }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Palette.sub)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(Palette.bg))
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
        .shadow(color: Palette.shadow.opacity(0.1), radius: 8, x: 0, y: 4)
    }

    // MARK: 读取与反查

    private func load(_ items: [PhotosPickerItem]) {
        loading = true
        Task {
            var datas: [Data] = []
            for item in items {
                if let d = try? await item.loadTransferable(type: Data.self) {
                    datas.append(d)
                }
            }
            let added = PhotoImporter.candidates(from: datas)
            DispatchQueue.main.async {
                candidates.append(contentsOf: added)
                picked = []
                loading = false
                resolveMissing()
            }
        }
    }

    private func resolveMissing() {
        let pending = candidates.filter { $0.coordinate != nil && $0.place == nil }
        guard !pending.isEmpty else { return }
        resolving = true
        var index = 0

        func next() {
            guard index < pending.count else {
                resolving = false
                return
            }
            let c = pending[index]
            index += 1
            guard let coord = c.coordinate else {
                next()
                return
            }
            PhotoImporter.reverseGeocode(coord) { name, level in
                DispatchQueue.main.async {
                    if let nm = name, let i = candidates.firstIndex(where: { $0.id == c.id }) {
                        candidates[i].place = nm
                        candidates[i].levelKey = level
                        candidates[i].source = .geocode
                    }
                    next()
                }
            }
        }
        next()
    }

    private func assign(_ id: UUID, region: GeoRegion) {
        guard let i = candidates.firstIndex(where: { $0.id == id }) else { return }
        candidates[i].place = region.name
        candidates[i].levelKey = region.levelKey
        candidates[i].source = .manual
    }

    private func commit() {
        let n = app.commitImport(candidates)
        if n > 0 {
            Feedback.lightUp()
            dismiss()
        } else {
            toast = "没有可添加的照片"
        }
    }
}
