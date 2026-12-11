import Foundation
#if os(macOS)
import AppKit
#else
import UIKit
#endif
import Observation
#if canImport(FleetCore)
import FleetCore
#endif

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    #if os(macOS)
    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
    #else
    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
    #endif
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case tr
    case en

    var id: String { rawValue }
}

@MainActor
@Observable
final class AppSettings {
    static let shared = AppSettings()

    @ObservationIgnored private let defaults = UserDefaults.standard

    var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: "language") }
    }

    var appearance: AppAppearance {
        didSet {
            defaults.set(appearance.rawValue, forKey: "appearance")
            applyAppearance()
        }
    }

    var soundOn: Bool {
        didSet {
            defaults.set(soundOn, forKey: "soundOn")
            SoundPlayer.shared.isEnabled = soundOn
            updateAmbience()
        }
    }

    var ambienceOn: Bool {
        didSet {
            defaults.set(ambienceOn, forKey: "ambienceOn")
            updateAmbience()
        }
    }

    var combatVolume: Double {
        didSet { storeVolume(combatVolume, .combat) }
    }

    var interfaceVolume: Double {
        didSet { storeVolume(interfaceVolume, .interface) }
    }

    var musicVolume: Double {
        didSet { storeVolume(musicVolume, .music) }
    }

    var ambienceVolume: Double {
        didSet { storeVolume(ambienceVolume, .ambience) }
    }

    private func storeVolume(_ value: Double, _ category: SoundCategory) {
        defaults.set(value, forKey: "volume." + category.rawValue)
        SoundPlayer.shared.setVolume(value, for: category)
    }

    var difficulty: Difficulty {
        didSet { defaults.set(difficulty.rawValue, forKey: "difficulty") }
    }

    var showingSettings = false

    private(set) var wins: Int
    private(set) var losses: Int
    private(set) var bestAccuracy: Int

    init() {
        let d = UserDefaults.standard
        language = AppLanguage(rawValue: d.string(forKey: "language") ?? "") ?? .system
        appearance = AppAppearance(rawValue: d.string(forKey: "appearance") ?? "") ?? .system
        soundOn = d.object(forKey: "soundOn") as? Bool ?? true
        ambienceOn = d.object(forKey: "ambienceOn") as? Bool ?? true
        combatVolume = d.object(forKey: "volume.combat") as? Double ?? 1
        interfaceVolume = d.object(forKey: "volume.interface") as? Double ?? 0.8
        musicVolume = d.object(forKey: "volume.music") as? Double ?? 1
        ambienceVolume = d.object(forKey: "volume.ambience") as? Double ?? 0.8
        difficulty = Difficulty(rawValue: d.string(forKey: "difficulty") ?? "") ?? .normal
        wins = d.integer(forKey: "wins")
        losses = d.integer(forKey: "losses")
        bestAccuracy = d.integer(forKey: "bestAccuracy")
        SoundPlayer.shared.isEnabled = soundOn
        SoundPlayer.shared.setVolume(combatVolume, for: .combat)
        SoundPlayer.shared.setVolume(interfaceVolume, for: .interface)
        SoundPlayer.shared.setVolume(musicVolume, for: .music)
        SoundPlayer.shared.setVolume(ambienceVolume, for: .ambience)
    }

    func updateAmbience() {
        SoundPlayer.shared.setAmbience(soundOn && ambienceOn)
    }

    func applyAppearance() {
        #if os(macOS)
        NSApp?.appearance = appearance.nsAppearance
        #else
        let style = appearance.interfaceStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = style
            }
        }
        #endif
    }

    var lang: Lang {
        switch language {
        case .tr: return .tr
        case .en: return .en
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            return preferred.hasPrefix("tr") ? .tr : .en
        }
    }

    var t: Strings { Strings(lang: lang) }

    func recordResult(won: Bool, accuracy: Int) -> Bool {
        var record = false
        if won {
            wins += 1
            if accuracy > bestAccuracy {
                record = bestAccuracy > 0 || wins == 1
                bestAccuracy = accuracy
            }
        } else {
            losses += 1
        }
        defaults.set(wins, forKey: "wins")
        defaults.set(losses, forKey: "losses")
        defaults.set(bestAccuracy, forKey: "bestAccuracy")
        return record
    }

    func resetStats() {
        wins = 0
        losses = 0
        bestAccuracy = 0
        defaults.set(0, forKey: "wins")
        defaults.set(0, forKey: "losses")
        defaults.set(0, forKey: "bestAccuracy")
    }
}
