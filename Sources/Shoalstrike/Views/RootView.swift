import SwiftUI
import StoreKit

struct RootView: View {
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme
    @Environment(\.requestReview) private var requestReview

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
        #if DEBUG
        .task {
            let args = ProcessInfo.processInfo.arguments
            guard let i = args.firstIndex(of: "-debugEnd"), i + 1 < args.count else { return }
            try? await Task.sleep(nanoseconds: 700_000_000)
            game.debugEnd(won: args[i + 1] == "win")
        }
        #endif
        .onChange(of: game.reviewPending) { _, pending in
            guard pending else { return }
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 3_100_000_000)
                guard game.reviewPending else { return }
                game.consumeReviewRequest()
                requestReview()
            }
        }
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
