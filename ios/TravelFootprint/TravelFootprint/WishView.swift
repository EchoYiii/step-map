import SwiftUI

struct GuideRequest: Identifiable {
    let id = UUID()
    var wishID: String?
    var place: String
    var days: Int
    var emoji: String
    var note: String
    var autoGenerate: Bool
}

/// 心愿：想去的地方 + 攻略
struct WishView: View {
    @EnvironmentObject var app: AppState
    @State private var guideSheet: GuideRequest?
    @State private var detailWish: Wish?

    private var guideCount: Int {
        app.wishes.filter { ($0.guide ?? "").isEmpty == false }.count
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("心愿")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Text("\(app.wishes.count) 个想去的地方 · \(guideCount) 份攻略")
                        .font(.system(size: 13))
                        .foregroundColor(Palette.sub)
                }

                entryCard

                if app.wishes.isEmpty {
                    EmptyHint(
                        symbol: "sparkles",
                        title: "还没有心愿目的地",
                        desc: "把想去的地方记下来，再生成一份专属攻略"
                    )
                    .softCard()
                } else {
                    ForEach(app.wishes) { w in
                        Button {
                            Feedback.tap()
                            openWish(w)
                        } label: {
                            WishCard(wish: w)
                        }
                        .buttonStyle(PressableStyle())
                        .contextMenu {
                            Button(role: .destructive) {
                                app.deleteWish(w)
                            } label: {
                                Label("删除心愿", systemImage: "trash")
                            }
                        }
                    }
                }

                Color.clear.frame(height: 110)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
        }
        .sheet(item: $guideSheet) { req in
            GuideSheet(request: req).environmentObject(app)
        }
        .sheet(item: $detailWish) { w in
            GuideDetailView(wishID: w.id).environmentObject(app)
        }
    }

    private var entryCard: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("AI 行程攻略")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.ink)
                Text(app.settings.llmReady ? "已连接在线模型，生成更贴心的行程" : "输入目的地与天数，一键生成每日行程")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.sub)
                PillButton(title: "生成一份攻略", systemImage: "sparkles", height: 38) {
                    guideSheet = GuideRequest(wishID: nil, place: "", days: 4, emoji: "🌏", note: "", autoGenerate: false)
                }
                .padding(.top, 6)
            }
            Spacer(minLength: 0)
            Text("🧳")
                .font(.system(size: 44))
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Palette.heroGradient)
        )
        .shadow(color: Palette.shadow.opacity(0.18), radius: 16, x: 0, y: 8)
    }

    private func openWish(_ w: Wish) {
        if (w.guide ?? "").isEmpty {
            guideSheet = GuideRequest(wishID: w.id, place: w.place, days: w.days, emoji: w.emoji, note: w.note, autoGenerate: true)
        } else {
            detailWish = w
        }
    }
}

private struct WishCard: View {
    let wish: Wish

    private var hasGuide: Bool {
        !(wish.guide ?? "").isEmpty
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(wish.emoji)
                .font(.system(size: 24))
                .frame(width: 50, height: 50)
                .background(Circle().fill(Palette.heroGradient))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(wish.place)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Text("\(wish.days) 天")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Palette.lav)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Palette.lavSoft))
                }
                if !wish.note.isEmpty {
                    Text(wish.note)
                        .font(.system(size: 12))
                        .foregroundColor(Palette.sub)
                        .lineLimit(1)
                }
                Text(hasGuide ? "已生成攻略 · 点击查看" : "还没有攻略 · 点击生成")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(hasGuide ? Palette.coralDeep : Palette.lav)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Palette.sub.opacity(0.6))
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
        .shadow(color: Palette.shadow.opacity(0.13), radius: 12, x: 0, y: 6)
    }
}

// MARK: - 生成攻略表单 + 结果

struct GuideSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let request: GuideRequest

    @State private var place: String
    @State private var days: Int
    @State private var emoji: String
    @State private var note: String
    @State private var styles: Set<String>
    @State private var loading = false
    @State private var result: String?
    @State private var online = false
    @State private var savedWishID: String?
    @State private var toast: String?
    @State private var didAuto = false

    private let emojis = ["🌏", "🏔️", "🏖️", "🏛️", "🍜", "🗼", "⛩️", "🌌"]

    init(request: GuideRequest) {
        self.request = request
        _place = State(initialValue: request.place)
        _days = State(initialValue: max(1, min(30, request.days)))
        _emoji = State(initialValue: request.emoji.isEmpty ? "🌏" : request.emoji)
        _note = State(initialValue: request.note)
        _styles = State(initialValue: ["人文", "美食"])
        _savedWishID = State(initialValue: request.wishID)
    }

    var body: some View {
        Group {
            if let text = result {
                resultView(text)
            } else {
                formView
            }
        }
        .background(Palette.bg.ignoresSafeArea())
        .toast($toast)
        .onAppear {
            if request.autoGenerate && !didAuto {
                didAuto = true
                generate()
            }
        }
    }

    // MARK: 表单

    private var formView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                SheetHeader(
                    title: request.wishID == nil ? "生成心愿攻略" : "生成攻略",
                    subtitle: app.settings.llmReady ? "将使用你配置的在线模型生成" : "当前使用离线攻略引擎，可在「我的 → AI 服务」接入在线模型",
                    onClose: { dismiss() }
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text("想去的地方")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    TextField("如：京都 / 冰岛 / 云南", text: $place)
                        .font(.system(size: 15))
                        .foregroundColor(Palette.ink)
                        .fieldStyle()
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("玩几天")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Palette.sub)
                        Spacer()
                        Text("\(days) 天")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.coralDeep)
                    }
                    Stepper("天数", value: $days, in: 1...30)
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.bg))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.line, lineWidth: 1))

                VStack(alignment: .leading, spacing: 8) {
                    Text("旅行偏好（可多选）")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 76), spacing: 8, alignment: .leading)],
                        alignment: .leading,
                        spacing: 8
                    ) {
                        ForEach(GuideService.styleOptions, id: \.self) { s in
                            Chip(title: s, selected: styles.contains(s)) {
                                if styles.contains(s) {
                                    if styles.count > 1 { styles.remove(s) }
                                } else {
                                    styles.insert(s)
                                }
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("选个表情")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    HStack(spacing: 8) {
                        ForEach(emojis, id: \.self) { e in
                            Button {
                                Feedback.select()
                                emoji = e
                            } label: {
                                Text(e)
                                    .font(.system(size: 20))
                                    .frame(width: 38, height: 38)
                                    .background(Circle().fill(emoji == e ? Palette.pinks[0] : Color.white))
                                    .overlay(Circle().stroke(emoji == e ? Palette.coralDeep : Palette.line, lineWidth: 1.4))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("备注（可选）")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    TextField("比如：带爸妈、想轻松一点", text: $note)
                        .font(.system(size: 15))
                        .foregroundColor(Palette.ink)
                        .fieldStyle()
                }

                if loading {
                    HStack(spacing: 8) {
                        ProgressView()
                            .tint(Palette.coralDeep)
                        Text("正在为你规划行程…")
                            .font(.system(size: 13))
                            .foregroundColor(Palette.sub)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 6)
                }

                PillButton(title: loading ? "生成中…" : "生成攻略", systemImage: "sparkles", expand: true, height: 50) {
                    generate()
                }

                Color.clear.frame(height: 20)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
        }
    }

    // MARK: 结果

    private func resultView(_ text: String) -> some View {
        VStack(spacing: 0) {
            SheetHeader(
                title: "\(emoji) \(place) · \(days) 天攻略",
                subtitle: (online ? "在线模型生成" : "离线攻略引擎生成") + " · 已保存到心愿",
                onClose: { dismiss() }
            )
            .padding(.horizontal, 20)
            .padding(.top, 18)

            ScrollView(showsIndicators: false) {
                Text(text)
                    .font(.system(size: 15))
                    .foregroundColor(Palette.ink)
                    .lineSpacing(6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white))
                    .shadow(color: Palette.shadow.opacity(0.12), radius: 12, x: 0, y: 6)
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                Color.clear.frame(height: 20)
            }

            HStack(spacing: 10) {
                PillButton(title: "重新生成", systemImage: "arrow.clockwise", kind: .soft) {
                    result = nil
                }
                PillButton(title: "完成", systemImage: "checkmark", expand: true) {
                    dismiss()
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
    }

    // MARK: 生成

    private func generate() {
        let name = place.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            toast = "先填一个想去的地方"
            return
        }
        guard !loading else { return }
        loading = true
        let picked = GuideService.styleOptions.filter { styles.contains($0) }
        let dayCount = max(1, min(30, days))
        let settings = app.settings
        let currentEmoji = emoji
        let currentNote = note
        let wishID = savedWishID

        Task {
            let output = await GuideService.generate(place: name, days: dayCount, styles: picked, settings: settings)
            DispatchQueue.main.async {
                loading = false
                result = output.text
                online = output.online
                let saved = app.saveWish(id: wishID, place: name, note: currentNote, days: dayCount, emoji: currentEmoji, guide: output.text)
                if let w = saved { savedWishID = w.id }
                Feedback.lightUp()
            }
        }
    }
}

// MARK: - 攻略详情

struct GuideDetailView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let wishID: String

    @State private var regenerate = false
    @State private var confirmDelete = false

    private var wish: Wish? {
        app.wish(wishID)
    }

    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            if let w = wish {
                VStack(spacing: 0) {
                    SheetHeader(
                        title: "\(w.emoji) \(w.place) · \(w.days) 天",
                        subtitle: w.note.isEmpty ? "心愿攻略" : w.note,
                        onClose: { dismiss() }
                    )
                    .padding(.horizontal, 20)
                    .padding(.top, 18)

                    ScrollView(showsIndicators: false) {
                        Text(w.guide ?? "")
                            .font(.system(size: 15))
                            .foregroundColor(Palette.ink)
                            .lineSpacing(6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(18)
                            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white))
                            .shadow(color: Palette.shadow.opacity(0.12), radius: 12, x: 0, y: 6)
                            .padding(.horizontal, 20)
                            .padding(.top, 14)
                        Color.clear.frame(height: 20)
                    }

                    HStack(spacing: 10) {
                        Button {
                            Feedback.tap()
                            confirmDelete = true
                        } label: {
                            Text("删除心愿")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundColor(Palette.coralDeep)
                                .padding(.horizontal, 16)
                                .frame(height: 46)
                                .background(Capsule().fill(Color(hex: 0xFFE7EE)))
                        }
                        .buttonStyle(PressableStyle())

                        PillButton(title: "重新生成", systemImage: "arrow.clockwise", expand: true) {
                            regenerate = true
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                }
            }
        }
        .sheet(isPresented: $regenerate) {
            if let w = wish {
                GuideSheet(request: GuideRequest(wishID: w.id, place: w.place, days: w.days, emoji: w.emoji, note: w.note, autoGenerate: true))
                    .environmentObject(app)
            }
        }
        .alert("删除这个心愿？", isPresented: $confirmDelete) {
            Button("删除", role: .destructive) {
                if let w = wish { app.deleteWish(w) }
                dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("攻略内容也会一并删除。")
        }
    }
}
