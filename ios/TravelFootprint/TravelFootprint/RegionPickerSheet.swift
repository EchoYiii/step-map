import SwiftUI

/// 通用地点选择器：按 世界 / 中国 / 城市 三个层级搜索并选择板块
struct RegionPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var app: AppState

    let title: String
    var preselect: String? = nil
    let onPick: (GeoRegion) -> Void

    @State private var levelKey = "world"
    @State private var query = ""

    private var regions: [GeoRegion] {
        let all = GeoStore.shared.level(levelKey)?.regions ?? []
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return all }
        let norm = GeoStore.normalize(q)
        return all.filter { r in
            r.name.contains(q) || GeoStore.normalize(r.name).contains(norm)
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            SheetHeader(title: title, subtitle: "选择要关联的地点板块", onClose: { dismiss() })
                .padding(.horizontal, 20)
                .padding(.top, 18)

            SegmentedChips(
                items: GeoStore.shared.levels.map { SegmentItem(id: $0.id, title: $0.label) },
                selection: levelKey,
                onSelect: { key in
                    levelKey = key
                    query = ""
                }
            )
            .padding(.horizontal, 20)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Palette.sub)
                TextField("搜索地名，如 四川 / 日本 / 锦江", text: $query)
                    .font(.system(size: 14))
                    .foregroundColor(Palette.ink)
                    .autocorrectionDisabled()
            }
            .fieldStyle()
            .padding(.horizontal, 20)

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 8) {
                    if regions.isEmpty {
                        EmptyHint(symbol: "magnifyingglass", title: "没有找到这个地名", desc: "换个关键词，或切换到其他层级试试")
                    }
                    ForEach(regions) { r in
                        Button {
                            Feedback.tap()
                            onPick(r)
                            dismiss()
                        } label: {
                            HStack(spacing: 10) {
                                Text(LevelMeta.emoji(r.levelKey))
                                    .font(.system(size: 18))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(r.name)
                                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                                        .foregroundColor(Palette.ink)
                                    Text(LevelMeta.label(r.levelKey) + (app.count(for: r) > 0 ? " · 已点亮 \(app.count(for: r)) 次" : " · 未点亮"))
                                        .font(.system(size: 11))
                                        .foregroundColor(Palette.sub)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Palette.sub.opacity(0.6))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.white))
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(Palette.bg.ignoresSafeArea())
        .onAppear {
            if let pre = preselect, let r = GeoStore.shared.find(name: pre) {
                levelKey = r.levelKey
            }
        }
    }
}
