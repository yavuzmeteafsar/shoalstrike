import SwiftUI
#if canImport(FleetCore)
import FleetCore
#endif

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @State private var confirmReset = false
    @State private var tutorialQueued = false

    var body: some View {
        @Bindable var settings = settings
        let t = settings.t
        Form {
            Section(t.gameplay) {
                Picker(t.appearance, selection: $settings.appearance) {
                    Text(t.appearanceSystem).tag(AppAppearance.system)
                    Text(t.appearanceLight).tag(AppAppearance.light)
                    Text(t.appearanceDark).tag(AppAppearance.dark)
                }
                .pickerStyle(.segmented)
                Picker(t.language, selection: $settings.language) {
                    Text(t.systemLanguage).tag(AppLanguage.system)
                    Text("Türkçe").tag(AppLanguage.tr)
                    Text("English").tag(AppLanguage.en)
                }
                Picker(t.difficulty, selection: $settings.difficulty) {
                    ForEach(Difficulty.allCases, id: \.self) { d in
                        Text(t.difficultyName(d)).tag(d)
                    }
                }
                .pickerStyle(.segmented)
                Button {
                    settings.tutorialSeen = false
                    tutorialQueued = true
                } label: {
                    Label(t.howToPlay, systemImage: "lightbulb")
                }
                .disabled(tutorialQueued)
                if tutorialQueued {
                    Text(t.howToPlayNote)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Section(t.audio) {
                if Platform.isPhone {
                    Toggle(t.haptics, isOn: $settings.hapticsOn)
                }
                Toggle(t.sound, isOn: $settings.soundOn)
                Toggle(t.ambience, isOn: $settings.ambienceOn)
                    .disabled(!settings.soundOn)
                VolumeRow(category: .combat, value: $settings.combatVolume, title: t.categoryName(.combat), percent: t.percent)
                VolumeRow(category: .interface, value: $settings.interfaceVolume, title: t.categoryName(.interface), percent: t.percent)
                VolumeRow(category: .music, value: $settings.musicVolume, title: t.categoryName(.music), percent: t.percent)
                VolumeRow(category: .ambience, value: $settings.ambienceVolume, title: t.categoryName(.ambience), percent: t.percent)
                    .disabled(!settings.ambienceOn)
            }

            Section(t.statisticsFor(settings.difficulty)) {
                LabeledContent(t.wins, value: "\(settings.wins)")
                LabeledContent(t.losses, value: "\(settings.losses)")
                LabeledContent(t.bestAccuracy, value: settings.bestAccuracy > 0 ? t.percent(settings.bestAccuracy) : "–")
                Button(t.resetStats, role: .destructive) {
                    confirmReset = true
                }
            }

            Section(t.about) {
                LabeledContent(t.version, value: AppInfo.version)
                Link(destination: AppInfo.privacyURL) {
                    Label(t.privacyPolicy, systemImage: "hand.raised")
                }
                Link(destination: AppInfo.supportURL) {
                    Label(t.support, systemImage: "questionmark.bubble")
                }
                DisclosureGroup(t.credits) {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(AppInfo.credits, id: \.self) { line in
                            Text(line)
                        }
                        Text(t.creditsNote)
                            .padding(.top, 4)
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .formStyle(.grouped)
        #if os(macOS)
        .frame(width: 540)
        .fixedSize(horizontal: false, vertical: true)
        #endif
        .confirmationDialog(t.resetConfirmTitle, isPresented: $confirmReset) {
            Button(t.reset, role: .destructive) {
                settings.resetStats()
            }
            Button(t.cancel, role: .cancel) {}
        } message: {
            Text(t.resetConfirmMessage)
        }
        .navigationTitle(t.settings)
    }
}

private struct VolumeRow: View {
    let category: SoundCategory
    @Binding var value: Double
    let title: String
    let percent: (Int) -> String
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Group {
            if Platform.isPhone {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                    controls
                }
            } else {
                LabeledContent {
                    controls
                } label: {
                    Text(title)
                }
            }
        }
        .opacity(isEnabled ? 1 : 0.5)
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            Slider(value: $value, in: 0...1, onEditingChanged: { editing in
                if !editing, let sound = category.preview {
                    SoundPlayer.shared.play(sound, volume: 0.9)
                }
            })
            .frame(width: Platform.isPhone ? nil : (Platform.isTouch ? 200 : 170))
            .frame(maxWidth: Platform.isPhone ? .infinity : nil)
            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            Text(percent(Int((value * 100).rounded())))
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 40, alignment: .trailing)
        }
    }
}

enum AppInfo {
    static var version: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return short ?? "1.0.0"
    }

    static let privacyURL = URL(string: "https://yavuzmeteafsar.github.io/shoalstrike/privacy.html")!
    static let supportURL = URL(string: "https://github.com/yavuzmeteafsar/shoalstrike/issues")!

    static let credits = [
        "Pirate Pack, Interface Sounds, Music Jingles · Kenney · CC0",
        "Battle at Sea · Thimras · CC0",
        "Beach Ocean Waves · jasinski · CC0",
        "Black Ops One · Sorkin Type · SIL OFL 1.1"
    ]
}
