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

enum GameMode: String, CaseIterable, Identifiable {
    case solo
    case duo

    var id: String { rawValue }
}

struct DifficultyStats: Equatable {
    var wins = 0
    var losses = 0
    var bestAccuracy = 0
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

    var mode: GameMode {
        didSet { defaults.set(mode.rawValue, forKey: "mode") }
    }

    var hapticsOn: Bool {
        didSet { defaults.set(hapticsOn, forKey: "hapticsOn") }
    }

    var tutorialSeen: Bool {
        didSet { defaults.set(tutorialSeen, forKey: "tutorialSeen") }
    }

    var showingSettings = false

    private(set) var stats: [Difficulty: DifficultyStats]

    var wins: Int { stats[difficulty]?.wins ?? 0 }
    var losses: Int { stats[difficulty]?.losses ?? 0 }
    var bestAccuracy: Int { stats[difficulty]?.bestAccuracy ?? 0 }
    var totalWins: Int { stats.values.reduce(0) { $0 + $1.wins } }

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
        let savedDifficulty = Difficulty(rawValue: d.string(forKey: "difficulty") ?? "") ?? .normal
        difficulty = savedDifficulty
        mode = GameMode(rawValue: d.string(forKey: "mode") ?? "") ?? .solo
        hapticsOn = d.object(forKey: "hapticsOn") as? Bool ?? true
        tutorialSeen = d.bool(forKey: "tutorialSeen")
        stats = Self.loadStats(from: d, migrateTo: savedDifficulty)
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

    private static func key(_ name: String, _ d: Difficulty) -> String {
        "stats.\(d.rawValue).\(name)"
    }

    private static func loadStats(from d: UserDefaults, migrateTo current: Difficulty) -> [Difficulty: DifficultyStats] {
        if !d.bool(forKey: "stats.migrated") {
            let legacy = DifficultyStats(
                wins: d.integer(forKey: "wins"),
                losses: d.integer(forKey: "losses"),
                bestAccuracy: d.integer(forKey: "bestAccuracy")
            )
            if legacy != DifficultyStats() {
                d.set(legacy.wins, forKey: key("wins", current))
                d.set(legacy.losses, forKey: key("losses", current))
                d.set(legacy.bestAccuracy, forKey: key("bestAccuracy", current))
            }
            for name in ["wins", "losses", "bestAccuracy"] {
                d.removeObject(forKey: name)
            }
            d.set(true, forKey: "stats.migrated")
        }
        var result: [Difficulty: DifficultyStats] = [:]
        for diff in Difficulty.allCases {
            result[diff] = DifficultyStats(
                wins: d.integer(forKey: key("wins", diff)),
                losses: d.integer(forKey: key("losses", diff)),
                bestAccuracy: d.integer(forKey: key("bestAccuracy", diff))
            )
        }
        return result
    }

    private func store(_ entry: DifficultyStats, for d: Difficulty) {
        stats[d] = entry
        defaults.set(entry.wins, forKey: Self.key("wins", d))
        defaults.set(entry.losses, forKey: Self.key("losses", d))
        defaults.set(entry.bestAccuracy, forKey: Self.key("bestAccuracy", d))
    }

    func recordResult(won: Bool, accuracy: Int, difficulty d: Difficulty) -> Bool {
        var entry = stats[d] ?? DifficultyStats()
        var record = false
        if won {
            entry.wins += 1
            if accuracy > entry.bestAccuracy {
                record = entry.bestAccuracy > 0 || entry.wins == 1
                entry.bestAccuracy = accuracy
            }
        } else {
            entry.losses += 1
        }
        store(entry, for: d)
        return record
    }

    func resetStats() {
        for d in Difficulty.allCases {
            store(DifficultyStats(), for: d)
        }
    }

    func claimReviewRequest() -> Bool {
        guard totalWins >= 3 else { return false }
        let version = AppInfo.version
        guard defaults.string(forKey: "reviewRequestedVersion") != version else { return false }
        defaults.set(version, forKey: "reviewRequestedVersion")
        return true
    }
}
