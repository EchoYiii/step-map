import SwiftUI

@main
struct TravelFootprintApp: App {
    @StateObject private var app = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var app: AppState
    @State private var tab = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            Palette.pageGradient
                .ignoresSafeArea()

            Group {
                switch tab {
                case 0:
                    HomeView()
                case 1:
                    TripsView()
                case 2:
                    WishView()
                default:
                    ProfileView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            AppTabBar(selection: $tab)
                .padding(.horizontal, 18)
                .padding(.bottom, 2)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear {
            syncFeedback()
        }
        .onChange(of: app.settings) { _, newValue in
            Feedback.hapticOn = newValue.haptic
            Feedback.soundOn = newValue.sound
            app.save()
        }
    }

    private func syncFeedback() {
        Feedback.hapticOn = app.settings.haptic
        Feedback.soundOn = app.settings.sound
    }
}

struct AppTabBar: View {
    @Binding var selection: Int

    private let items: [(title: String, symbol: String)] = [
        ("足迹", "globe.asia.australia.fill"),
        ("旅程", "airplane"),
        ("心愿", "sparkles"),
        ("我的", "person.fill")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<items.count, id: \.self) { i in
                Button {
                    if selection != i { Feedback.select() }
                    selection = i
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: items[i].symbol)
                            .font(.system(size: 17, weight: .semibold))
                        Text(items[i].title)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(selection == i ? Palette.coralDeep : Palette.sub.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(selection == i ? Palette.coral.opacity(0.22) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.97))
                .shadow(color: Palette.shadow.opacity(0.22), radius: 20, x: 0, y: 10)
        )
    }
}
