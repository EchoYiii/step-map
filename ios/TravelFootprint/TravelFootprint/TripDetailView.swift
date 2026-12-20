import SwiftUI
import PhotosUI

/// 一段旅程的详情：随笔可编辑、照片可添加 / 删除 / 预览
struct TripDetailView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let tripID: String

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var confirmDelete = false
    @State private var toast: String?
    @State private var previewPhoto: PhotoItem?
    @State private var importing = false

    private var trip: Trip? {
        app.trip(tripID)
    }

    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            if let t = trip {
                content(t)
            } else {
                VStack(spacing: 12) {
                    Spacer()
                    Text("这段旅程已不存在")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    PillButton(title: "关闭", kind: .soft) { dismiss() }
                    Spacer()
                }
            }
        }
        .toast($toast)
        .onChange(of: pickerItems) { _, items in
            if !items.isEmpty { addPhotos(items) }
        }
        .alert("删除这段旅程？", isPresented: $confirmDelete) {
            Button("删除", role: .destructive) {
                if let t = trip { app.deleteTrip(t) }
                dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("照片会保留在相册里，只解除与这段旅程的关联。")
        }
        .fullScreenCover(item: $previewPhoto) { p in
            PhotoPreviewView(photo: p, url: app.photoURL(p.id)) {
                previewPhoto = nil
            }
        }
    }

    private func content(_ t: Trip) -> some View {
        let photos = app.photos(for: t)
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                SheetHeader(
                    title: t.title,
                    subtitle: t.dateText + " · \(t.days) 天",
                    onClose: { dismiss() }
                )

                HStack(spacing: 12) {
                    Text(t.emoji)
                        .font(.system(size: 30))
                        .frame(width: 62, height: 62)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Palette.heroGradient)
                        )
                    VStack(alignment: .leading, spacing: 6) {
                        Text(t.dateText + " · \(t.days) 天")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.ink)
                        HStack(spacing: 6) {
                            Text(t.place)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundColor(Palette.coralDeep)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color(hex: 0xFFE7EE)))
                            if t.auto {
                                Text("照片自动整理")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundColor(Palette.lav)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Palette.lavSoft))
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }

                // 随笔
                VStack(alignment: .leading, spacing: 6) {
                    Text("旅行随笔")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    TextEditor(text: Binding(
                        get: { app.trip(tripID)?.note ?? "" },
                        set: { newValue in
                            if var cur = app.trip(tripID) {
                                cur.note = newValue
                                app.updateTrip(cur)
                            }
                        }
                    ))
                    .font(.system(size: 14))
                    .foregroundColor(Palette.ink)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 86)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.line, lineWidth: 1))
                }

                // 照片
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Text("旅程照片")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.ink)
                        Text("\(photos.count) 张")
                            .font(.system(size: 12))
                            .foregroundColor(Palette.sub)
                        Spacer()
                        if importing {
                            ProgressView()
                                .tint(Palette.coralDeep)
                        }
                        PhotosPicker(selection: $pickerItems, maxSelectionCount: 20, matching: .images) {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                    .font(.system(size: 11, weight: .bold))
                                Text("添加照片")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .frame(height: 34)
                            .background(Capsule().fill(Palette.ctaGradient))
                        }
                    }

                    if photos.isEmpty {
                        EmptyHint(
                            symbol: "photo.on.rectangle",
                            title: "这段旅程还没有照片",
                            desc: "从相册添加，照片会自动归到这段旅程里"
                        )
                        .softCard(radius: 20, padding: 12)
                    } else {
                        LazyVGrid(
                            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
                            spacing: 8
                        ) {
                            ForEach(photos) { p in
                                Button {
                                    previewPhoto = p
                                } label: {
                                    LocalPhotoView(url: app.photoURL(p.id))
                                        .frame(height: 96)
                                        .frame(maxWidth: .infinity)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        app.deletePhoto(p)
                                        toast = "照片已删除"
                                    } label: {
                                        Label("删除照片", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }

                Button {
                    Feedback.tap()
                    confirmDelete = true
                } label: {
                    Text("删除这段旅程")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(Palette.coralDeep)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(Capsule().fill(Color(hex: 0xFFE7EE)))
                }
                .buttonStyle(PressableStyle())

                Color.clear.frame(height: 24)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
        }
    }

    private func addPhotos(_ items: [PhotosPickerItem]) {
        guard let t = app.trip(tripID), !importing else { return }
        importing = true
        let place = t.place
        let tid = t.id
        let lv = GeoStore.shared.find(name: place)?.levelKey
        Task {
            var datas: [Data] = []
            for item in items {
                if let d = try? await item.loadTransferable(type: Data.self) {
                    datas.append(d)
                }
            }
            let candidates = PhotoImporter.candidates(from: datas, fixedPlace: place, fixedLevel: lv, tripID: tid)
            DispatchQueue.main.async {
                let n = app.commitImport(candidates)
                importing = false
                pickerItems = []
                toast = n > 0 ? "已添加 \(n) 张照片到这段旅程" : "照片读取失败，请重试"
            }
        }
    }
}

/// 全屏照片预览
struct PhotoPreviewView: View {
    let photo: PhotoItem
    let url: URL
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                Spacer()
                if let img = UIImage(contentsOfFile: url.path) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .padding(.horizontal, 10)
                } else {
                    Image(systemName: "photo")
                        .font(.system(size: 40))
                        .foregroundColor(.white.opacity(0.5))
                }
                Text(photo.place + " · " + Fmt.day.string(from: photo.date))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.88))
                Spacer()
                Button {
                    onClose()
                } label: {
                    Text("关闭")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 34)
                        .frame(height: 46)
                        .background(Capsule().fill(Color.white.opacity(0.22)))
                }
                .buttonStyle(PressableStyle())
                .padding(.bottom, 30)
            }
        }
    }
}
