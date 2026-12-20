import SwiftUI

/// 我的：个人资料、旅行统计、照片回忆、AI 服务与数据管理
struct ProfileView: View {
    @EnvironmentObject var app: AppState
    @State private var showAlbum = false
    @State private var showAI = false
    @State private var confirmClear = false
    @State private var toast: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("我的")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.ink)

                profileCard
                statsCard
                menuCard

                Text("旅行足迹 v1.0 · 所有数据仅保存在这台设备上")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.sub)
                    .frame(maxWidth: .infinity)

                Color.clear.frame(height: 110)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
        }
        .sheet(isPresented: $showAlbum) {
            PhotoAlbumView().environmentObject(app)
        }
        .sheet(isPresented: $showAI) {
            AISettingsView().environmentObject(app)
        }
        .alert("清空全部数据？", isPresented: $confirmClear) {
            Button("清空", role: .destructive) {
                app.clearAll()
                Feedback.warning()
                toast = "已清空所有足迹数据"
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("点亮记录、照片、旅程、随笔与心愿都会被删除，且无法恢复。")
        }
        .toast($toast)
    }

    // MARK: 资料

    private var profileCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Palette.heroGradient)
                    .frame(width: 64, height: 64)
                Text("🧭")
                    .font(.system(size: 30))
            }
            VStack(alignment: .leading, spacing: 4) {
                TextField("昵称", text: $app.settings.nickname)
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.ink)
                TextField("签名", text: $app.settings.signature)
                    .font(.system(size: 12))
                    .foregroundColor(Palette.sub)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Palette.heroGradient)
        )
        .shadow(color: Palette.shadow.opacity(0.18), radius: 16, x: 0, y: 8)
    }

    // MARK: 统计

    private var statsCard: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
            spacing: 16
        ) {
            StatCell(value: "\(app.litWorld)", label: "点亮国家")
            StatCell(value: "\(app.litChina)", label: "点亮省份")
            StatCell(value: "\(app.litCity)", label: "点亮城区")
            StatCell(value: "\(app.photos.count)", label: "照片", tint: Palette.lav)
            StatCell(value: "\(app.trips.count)", label: "旅程", tint: Palette.lav)
        }
        .softCard(radius: 24, padding: 16)
    }

    // MARK: 菜单

    private var menuCard: some View {
        VStack(spacing: 0) {
            menuRow(symbol: "photo.on.rectangle", title: "照片回忆", detail: "\(app.photos.count) 张") {
                showAlbum = true
            }
            divider
            menuRow(
                symbol: "sparkles",
                title: "AI 服务",
                detail: app.settings.llmReady ? "在线模型 · \(app.settings.llmModel)" : "离线攻略引擎"
            ) {
                showAI = true
            }
            divider
            HStack(spacing: 12) {
                Image(systemName: "iphone.radiowaves.left.and.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Palette.coralDeep)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color(hex: 0xFFE7EE)))
                Text("触觉反馈")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.ink)
                Spacer()
                Toggle("", isOn: $app.settings.haptic)
                    .labelsHidden()
                    .tint(Palette.coralDeep)
            }
            .padding(.vertical, 10)
            divider
            HStack(spacing: 12) {
                Image(systemName: "speaker.wave.2")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Palette.coralDeep)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color(hex: 0xFFE7EE)))
                Text("音效")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.ink)
                Spacer()
                Toggle("", isOn: $app.settings.sound)
                    .labelsHidden()
                    .tint(Palette.coralDeep)
            }
            .padding(.vertical, 10)
            divider
            Button {
                Feedback.tap()
                confirmClear = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "trash")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Palette.coralDeep)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Color(hex: 0xFFE7EE)))
                    Text("清空全部数据")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(Palette.coralDeep)
                    Spacer()
                }
                .padding(.vertical, 10)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white))
        .shadow(color: Palette.shadow.opacity(0.14), radius: 14, x: 0, y: 7)
    }

    private var divider: some View {
        Rectangle()
            .fill(Palette.line)
            .frame(height: 1)
    }

    private func menuRow(symbol: String, title: String, detail: String, action: @escaping () -> Void) -> some View {
        Button {
            Feedback.tap()
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Palette.coralDeep)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color(hex: 0xFFE7EE)))
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.ink)
                Spacer()
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundColor(Palette.sub)
                    .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Palette.sub.opacity(0.6))
            }
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 照片回忆

struct PhotoAlbumView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var preview: PhotoItem?

    private var photos: [PhotoItem] {
        app.photos.sorted { $0.date > $1.date }
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(
                title: "照片回忆",
                subtitle: "共 \(photos.count) 张 · 按拍摄时间倒序",
                onClose: { dismiss() }
            )
            .padding(.horizontal, 20)
            .padding(.top, 18)

            if photos.isEmpty {
                Spacer()
                EmptyHint(symbol: "photo.on.rectangle", title: "还没有照片", desc: "回到首页点「导入照片」添加旅途照片")
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3),
                        spacing: 8
                    ) {
                        ForEach(photos) { p in
                            Button {
                                preview = p
                            } label: {
                                LocalPhotoView(url: app.photoURL(p.id))
                                    .frame(height: 112)
                                    .frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(alignment: .bottomLeading) {
                                        Text(p.place)
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 3)
                                            .background(Capsule().fill(Color.black.opacity(0.35)))
                                            .padding(6)
                                    }
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) {
                                    app.deletePhoto(p)
                                } label: {
                                    Label("删除照片", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    Color.clear.frame(height: 24)
                }
            }
        }
        .background(Palette.bg.ignoresSafeArea())
        .fullScreenCover(item: $preview) { p in
            PhotoPreviewView(photo: p, url: app.photoURL(p.id)) {
                preview = nil
            }
        }
    }
}

// MARK: - AI 服务设置

struct AISettingsView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var endpoint = ""
    @State private var key = ""
    @State private var model = ""
    @State private var toast: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                SheetHeader(
                    title: "AI 服务",
                    subtitle: "可选：接入任意 OpenAI 兼容接口来生成攻略",
                    onClose: { dismiss() }
                )

                field("接口地址", "https://api.openai.com/v1", $endpoint)
                secureField("API Key", "sk-...", $key)
                field("模型名称", "gpt-4o-mini", $model)

                Text("三项都填写后，心愿攻略会优先调用在线模型；留空则使用内置的离线攻略引擎。Key 只保存在本机。")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.sub)

                HStack(spacing: 10) {
                    PillButton(title: "恢复离线", kind: .soft) {
                        endpoint = ""
                        key = ""
                        model = ""
                    }
                    PillButton(title: "保存", systemImage: "checkmark", expand: true) {
                        save()
                    }
                }

                Color.clear.frame(height: 20)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
        }
        .background(Palette.bg.ignoresSafeArea())
        .toast($toast)
        .onAppear {
            endpoint = app.settings.llmEndpoint
            key = app.settings.llmKey
            model = app.settings.llmModel
        }
    }

    private func field(_ title: String, _ placeholder: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Palette.sub)
            TextField(placeholder, text: text)
                .font(.system(size: 14))
                .foregroundColor(Palette.ink)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .fieldStyle()
        }
    }

    private func secureField(_ title: String, _ placeholder: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Palette.sub)
            SecureField(placeholder, text: text)
                .font(.system(size: 14))
                .foregroundColor(Palette.ink)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .fieldStyle()
        }
    }

    private func save() {
        app.settings.llmEndpoint = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        app.settings.llmKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        app.settings.llmModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        app.save()
        Feedback.success()
        toast = app.settings.llmReady ? "已启用在线模型" : "已切换为离线攻略引擎"
    }
}
