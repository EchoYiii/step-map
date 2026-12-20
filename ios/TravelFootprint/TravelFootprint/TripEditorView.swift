import SwiftUI

/// 补录一段旅程：名称、目的地、日期、表情与随笔
struct TripEditorView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var place = ""
    @State private var levelKey = "world"
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var note = ""
    @State private var emoji = "✈️"
    @State private var showPicker = false
    @State private var toast: String?

    private let emojis = ["✈️", "🏔️", "🏖️", "🏛️", "🍜", "🚗", "⛩️", "🗺️"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                SheetHeader(
                    title: "补录旅程",
                    subtitle: "把去过的地方补进时间轴，并点亮对应板块",
                    onClose: { dismiss() }
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text("旅程名称")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    TextField("如：清迈慢时光（可选）", text: $title)
                        .font(.system(size: 15))
                        .foregroundColor(Palette.ink)
                        .fieldStyle()
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("目的地")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    Button {
                        Feedback.tap()
                        showPicker = true
                    } label: {
                        HStack {
                            Text(place.isEmpty ? "选择目的地板块" : place)
                                .font(.system(size: 15, weight: place.isEmpty ? .regular : .bold, design: .rounded))
                                .foregroundColor(place.isEmpty ? Palette.sub : Palette.ink)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Palette.sub.opacity(0.6))
                        }
                        .fieldStyle()
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("日期")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("出发")
                                .font(.system(size: 11))
                                .foregroundColor(Palette.sub)
                            DatePicker("", selection: $startDate, displayedComponents: .date)
                                .labelsHidden()
                                .datePickerStyle(.compact)
                                .environment(\.locale, Locale(identifier: "zh_CN"))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.bg))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.line, lineWidth: 1))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("返回")
                                .font(.system(size: 11))
                                .foregroundColor(Palette.sub)
                            DatePicker("", selection: $endDate, displayedComponents: .date)
                                .labelsHidden()
                                .datePickerStyle(.compact)
                                .environment(\.locale, Locale(identifier: "zh_CN"))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.bg))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.line, lineWidth: 1))
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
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
                                    .frame(width: 40, height: 40)
                                    .background(Circle().fill(emoji == e ? Palette.pinks[0] : Color.white))
                                    .overlay(Circle().stroke(emoji == e ? Palette.coralDeep : Palette.line, lineWidth: 1.4))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("随笔")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Palette.sub)
                    ZStack(alignment: .topLeading) {
                        if note.isEmpty {
                            Text("记下这段旅程里最难忘的一刻…")
                                .font(.system(size: 14))
                                .foregroundColor(Palette.sub.opacity(0.7))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 19)
                        }
                        TextEditor(text: $note)
                            .font(.system(size: 14))
                            .foregroundColor(Palette.ink)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 100)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 8)
                    }
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.bg))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.line, lineWidth: 1))
                }

                Button {
                    save()
                } label: {
                    Text("保存到旅程")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Capsule().fill(Palette.ctaGradient))
                        .opacity(place.isEmpty ? 0.45 : 1)
                }
                .buttonStyle(PressableStyle())
                .disabled(place.isEmpty)

                Text("保存后会自动点亮「目的地」对应的板块（若尚未点亮）。")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.sub)
                    .frame(maxWidth: .infinity, alignment: .center)

                Color.clear.frame(height: 16)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
        }
        .background(Palette.bg.ignoresSafeArea())
        .toast($toast)
        .sheet(isPresented: $showPicker) {
            RegionPickerSheet(title: "选择目的地") { region in
                place = region.name
                levelKey = region.levelKey
            }
            .environmentObject(app)
        }
    }

    private func save() {
        guard !place.isEmpty else {
            toast = "先选一个目的地板块"
            return
        }
        app.addTrip(
            title: title,
            place: place,
            start: startDate,
            end: endDate,
            note: note,
            emoji: emoji
        )
        Feedback.lightUp()
        dismiss()
    }
}
