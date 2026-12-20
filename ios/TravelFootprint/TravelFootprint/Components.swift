import SwiftUI
import UIKit

// MARK: - 顶部 Toast

struct ToastModifier: ViewModifier {
    @Binding var message: String?

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let msg = message {
                Text(msg)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .background(Capsule().fill(Palette.ink.opacity(0.9)))
                    .padding(.horizontal, 24)
                    .padding(.top, 50)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                            withAnimation(.easeOut(duration: 0.2)) {
                                if message == msg { message = nil }
                            }
                        }
                    }
            }
        }
        .animation(.easeOut(duration: 0.2), value: message)
    }
}

extension View {
    func toast(_ message: Binding<String?>) -> some View {
        modifier(ToastModifier(message: message))
    }
}

// MARK: - 按钮

struct PillButton: View {
    enum Kind { case primary, soft, ghost }

    let title: String
    var systemImage: String? = nil
    var kind: Kind = .primary
    var expand: Bool = false
    var height: CGFloat = 46
    let action: () -> Void

    var body: some View {
        Button {
            Feedback.tap()
            action()
        } label: {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 14, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundColor(foreground)
            .padding(.horizontal, 16)
            .frame(height: height)
            .frame(maxWidth: expand ? .infinity : nil)
            .background(background)
        }
        .buttonStyle(PressableStyle())
        .disabled(false)
    }

    private var foreground: Color {
        switch kind {
        case .primary: return .white
        case .soft: return Palette.ink
        case .ghost: return Palette.sub
        }
    }

    @ViewBuilder private var background: some View {
        switch kind {
        case .primary:
            Capsule().fill(Palette.ctaGradient)
        case .soft:
            Capsule().fill(Palette.lavSoft)
        case .ghost:
            Capsule().fill(Color.white.opacity(0.8))
                .overlay(Capsule().stroke(Palette.line, lineWidth: 1))
        }
    }
}

// MARK: - 选择标签

struct Chip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button {
            Feedback.select()
            action()
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(selected ? .white : Palette.sub)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(selected ? AnyShapeStyle(Palette.ctaGradient) : AnyShapeStyle(Color.white.opacity(0.92)))
                )
                .overlay(
                    Capsule().stroke(selected ? Color.clear : Palette.line, lineWidth: 1)
                )
        }
        .buttonStyle(PressableStyle())
    }
}

struct SegmentItem: Identifiable {
    let id: String
    let title: String
}

struct SegmentedChips: View {
    let items: [SegmentItem]
    let selection: String
    let onSelect: (String) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(items) { item in
                Button {
                    Feedback.select()
                    onSelect(item.id)
                } label: {
                    Text(item.title)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(selection == item.id ? .white : Palette.sub)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            Capsule().fill(selection == item.id ? AnyShapeStyle(Palette.ctaGradient) : AnyShapeStyle(Color.clear))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(5)
        .background(
            Capsule().fill(Color.white.opacity(0.92))
                .shadow(color: Palette.shadow.opacity(0.12), radius: 10, x: 0, y: 4)
        )
    }
}

// MARK: - 常用小组件

struct IconBadge: View {
    let symbol: String
    var size: CGFloat = 38
    var tint: Color = Palette.coralDeep

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundColor(tint)
            .frame(width: size, height: size)
            .background(Circle().fill(Color.white.opacity(0.94)))
            .shadow(color: Palette.shadow.opacity(0.18), radius: 8, x: 0, y: 4)
    }
}

struct SheetHeader: View {
    let title: String
    var subtitle: String? = nil
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.ink)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(Palette.sub)
                }
            }
            Spacer()
            Button {
                Feedback.tap()
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Palette.sub)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Color.white))
                    .shadow(color: Palette.shadow.opacity(0.15), radius: 6, x: 0, y: 3)
            }
            .buttonStyle(.plain)
        }
    }
}

struct EmptyHint: View {
    let symbol: String
    let title: String
    let desc: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .medium))
                .foregroundColor(Palette.coral)
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.ink)
            Text(desc)
                .font(.system(size: 12))
                .foregroundColor(Palette.sub)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
    }
}

struct StatCell: View {
    let value: String
    let label: String
    var tint: Color = Palette.coralDeep

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundColor(tint)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Palette.sub)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 读取本地照片文件的小视图
struct LocalPhotoView: View {
    let url: URL

    var body: some View {
        if let img = UIImage(contentsOfFile: url.path) {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                Palette.lavSoft
                Image(systemName: "photo")
                    .font(.system(size: 16))
                    .foregroundColor(Palette.lav)
            }
        }
    }
}

/// 卡片式输入框背景
struct FieldBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Palette.bg))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.line, lineWidth: 1))
    }
}

extension View {
    func fieldStyle() -> some View {
        modifier(FieldBackground())
    }
}
