import SwiftUI

struct RootView: View {
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        ZStack {
            p.background.ignoresSafeArea()
            switch game.screen {
            case .home:
                HomeView()
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 1.02)),
                        removal: .opacity.combined(with: .scale(scale: 0.98))
                    ))
            case .game:
                GameView()
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.98)),
                        removal: .opacity.combined(with: .scale(scale: 1.02))
                    ))
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.9), value: game.screen)
        .onAppear { game.applyScheme(scheme) }
        .onChange(of: scheme) { _, newValue in
            game.applyScheme(newValue)
        }
        #if os(iOS)
        .sheet(isPresented: Binding(
            get: { settings.showingSettings },
            set: { settings.showingSettings = $0 }
        )) {
            NavigationStack {
                SettingsView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(settings.t.done) {
                                settings.showingSettings = false
                            }
                        }
                    }
            }
            .environment(settings)
            .environment(game)
        }
        #endif
    }
}
