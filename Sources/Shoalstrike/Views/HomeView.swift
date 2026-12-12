import SwiftUI

struct HomeView: View {
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        GeometryReader { geo in
            let k = min(max(min(geo.size.width / 1240, geo.size.height / 820), Platform.isPhone ? 0.45 : (Platform.isTouch ? 0.6 : 0.85)), 1.7)
            let tall = geo.size.height > geo.size.width * 1.1
            ZStack {
                WaveBackground()

                VStack(spacing: 0) {
                    Spacer(minLength: 60 * k)

                    BrandLockup(height: min(96 * k, (geo.size.width - 48) / 10.2))
                        .shadow(color: p.shadow.opacity(0.4), radius: 22 * k, y: 10 * k)
                        .modifier(Entrance(appeared: appeared, delay: 0.0, reduceMotion: reduceMotion))

                    Text(t.tagline)
                        .font(.system(size: 21 * k, weight: .semibold))
                        .foregroundStyle(p.inkSecondary)
                        .padding(.top, 18 * k)
                        .modifier(Entrance(appeared: appeared, delay: 0.05, reduceMotion: reduceMotion))

                    if tall {
                        Color.clear.frame(height: 80 * k)
                    } else {
                        Spacer(minLength: 36 * k)
                    }

                    VStack(spacing: 14 * k) {
                        Text(t.difficulty.uppercased(with: Locale(identifier: settings.lang == .tr ? "tr" : "en")))
                            .font(.system(size: 14 * k, weight: .heavy))
                            .tracking(2.4 * k)
                            .foregroundStyle(p.inkSecondary)
                        DifficultySelector(scale: 1.45 * k)
                    }
                    .modifier(Entrance(appeared: appeared, delay: 0.1, reduceMotion: reduceMotion))

                    Button {
                        SoundPlayer.shared.play(.uiClick)
                        game.play()
                    } label: {
                        HStack(spacing: 16 * k) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 28 * k, weight: .bold))
                            Text(t.play.uppercased(with: Locale(identifier: settings.lang == .tr ? "tr" : "en")))
                                .font(.display(40 * k))
                        }
                        .frame(width: 430 * k, height: 92 * k)
                    }
                    .buttonStyle(PrimaryButtonStyle(large: true, scale: k))
                    .keyboardShortcut(.defaultAction)
                    .padding(.top, 34 * k)
                    .modifier(Entrance(appeared: appeared, delay: 0.15, reduceMotion: reduceMotion))

                    Spacer(minLength: 40 * k)

                    HStack(spacing: 18 * k) {
                        StatTile(value: "\(settings.wins)", label: t.wins, symbol: "trophy.fill", highlight: true, scale: 1.15 * k)
                        StatTile(value: "\(settings.losses)", label: t.losses, symbol: "flag.fill", scale: 1.15 * k)
                        StatTile(
                            value: settings.bestAccuracy > 0 ? t.percent(settings.bestAccuracy) : "–",
                            label: t.bestAccuracy,
                            symbol: "scope",
                            scale: 1.15 * k
                        )
                    }
                    .padding(.bottom, 36 * k)
                    .modifier(Entrance(appeared: appeared, delay: 0.2, reduceMotion: reduceMotion))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                VStack {
                    HStack(spacing: 10) {
                        Spacer()
                        SoundToggleButton()
                        SettingsButton()
                    }
                    .padding(.top, 14)
                    .padding(.horizontal, 20)
                    Spacer()
                }
            }
        }
        .onAppear {
            appeared = true
        }
    }
}

struct Entrance: ViewModifier {
    let appeared: Bool
    let delay: Double
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        content
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : 14)
            .animation(.spring(response: 0.55, dampingFraction: 0.9).delay(delay), value: appeared)
    }
}

struct SoundToggleButton: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Button {
            settings.soundOn.toggle()
            SoundPlayer.shared.play(.uiClick)
        } label: {
            Image(systemName: settings.soundOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(IconButtonStyle())
        .help(settings.soundOn ? settings.t.soundOn : settings.t.soundOff)
    }
}

struct SettingsButton: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        #if os(macOS)
        SettingsLink {
            Image(systemName: "gearshape.fill")
        }
        .buttonStyle(IconButtonStyle())
        .help(settings.t.settings)
        #else
        Button {
            SoundPlayer.shared.play(.uiClick)
            settings.showingSettings = true
        } label: {
            Image(systemName: "gearshape.fill")
        }
        .buttonStyle(IconButtonStyle())
        .accessibilityLabel(settings.t.settings)
        #endif
    }
}
