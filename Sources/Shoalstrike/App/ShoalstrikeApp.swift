import SwiftUI
#if os(macOS)
import AppKit
#endif

@main
struct ShoalstrikeApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif
    @State private var settings: AppSettings
    @State private var game: GameController

    init() {
        Assets.registerFonts()
        let settings = AppSettings.shared
        _settings = State(initialValue: settings)
        _game = State(initialValue: GameController(settings: settings))
    }

    var body: some Scene {
        #if os(macOS)
        Window("Shoalstrike", id: "main") {
            RootView()
                .environment(settings)
                .environment(game)
                .frame(minWidth: 1000, minHeight: 680)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1240, height: 820)
        .commands { GameCommands(settings: settings, game: game) }

        Settings {
            SettingsView()
                .environment(settings)
                .environment(game)
        }
        #else
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(game)
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .onAppear {
                    settings.applyAppearance()
                    settings.updateAmbience()
                }
        }
        .commands { GameCommands(settings: settings, game: game) }
        #endif
    }
}

struct GameCommands: Commands {
    let settings: AppSettings
    let game: GameController

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(settings.t.newGame) {
                game.play()
            }
            .keyboardShortcut("n")
        }
        CommandMenu(settings.t.game) {
            Button(settings.t.shuffle) {
                game.shuffle()
            }
            .keyboardShortcut("r")
            .disabled(game.screen != .game || !game.isPlacement)
            Button(settings.t.ready) {
                game.ready()
            }
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(game.screen != .game || !game.isPlacement)
            Divider()
            Button(settings.t.backToMenu) {
                game.goHome()
            }
            .keyboardShortcut(.escape, modifiers: [])
            .disabled(game.screen != .game)
        }
    }
}

#if os(macOS)
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        Task { @MainActor in
            AppSettings.shared.applyAppearance()
            AppSettings.shared.updateAmbience()
        }
        if Bundle.main.bundleIdentifier == nil, let icon = Assets.appIcon {
            NSApp.applicationIconImage = icon
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
#endif
