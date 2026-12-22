import SwiftUI

struct HomeView: View {
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        GeometryReader { geo in
            let k = min(max(min(geo.size.width / 1240, geo.size.height / 820), Platform.isPhone ? 0.45 : (Platform.isTouch ? 0.6 : 0.85)), 1.7)
            let tall = geo.size.height > geo.size.width * 1.1
            let u = tall ? min((geo.size.width - 48) / 510, 1) : k
            ZStack {
                WaveBackground()

                if tall {
                    HomeColumnLayout(minGaps: (44 * u + 12, 36 * u + 12)) {
                        brand(width: geo.size.width, u: u)
                        controls(u: u * 0.85)
                        stats(u: u * 0.85)
                            .padding(.bottom, 30)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 0) {
                        Spacer(minLength: geo.size.height < 500 ? 12 : 60 * k)
                        brand(width: geo.size.width, u: k)
                        Spacer(minLength: 36 * k)
                        controls(u: k)
                        Spacer(minLength: 40 * k)
                        stats(u: k)
                            .padding(.bottom, max(36 * k, 28))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                VStack {
                    Spacer()
                    Text("v\(AppInfo.version)")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(Palette.resolve(scheme).inkSecondary.opacity(0.7))
                        .padding(.bottom, 6)
                        .accessibilityLabel("\(settings.t.version) \(AppInfo.version)")
                }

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

    private func brand(width: CGFloat, u: CGFloat) -> some View {
        let p = Palette.resolve(scheme)
        return VStack(spacing: 0) {
            BrandLockup(height: min(96 * u, (width - 48) / 10.2))
                .shadow(color: p.shadow.opacity(0.4), radius: 22 * u, y: 10 * u)
                .modifier(Entrance(appeared: appeared, delay: 0.0, reduceMotion: reduceMotion))

            Text(settings.t.tagline)
                .font(.system(size: max(21 * u, 14), weight: .semibold))
                .foregroundStyle(p.inkSecondary)
                .padding(.top, 18 * u)
                .modifier(Entrance(appeared: appeared, delay: 0.05, reduceMotion: reduceMotion))
        }
    }

    private func controls(u: CGFloat) -> some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        let locale = Locale(identifier: settings.lang == .tr ? "tr" : "en")
        let duo = settings.mode == .duo
        return VStack(spacing: 0) {
            VStack(spacing: 14 * u) {
                ModeSelector(scale: 1.45 * u)
                    .padding(.bottom, 6 * u)
                Group {
                    Text(t.difficulty.uppercased(with: locale))
                        .font(.system(size: max(14 * u, 11), weight: .heavy))
                        .tracking(2.4 * u)
                        .foregroundStyle(p.inkSecondary)
                    DifficultySelector(scale: 1.45 * u)
                }
                .opacity(duo ? 0.35 : 1)
                .disabled(duo)
                .animation(.easeInOut(duration: 0.2), value: duo)
            }
            .modifier(Entrance(appeared: appeared, delay: 0.1, reduceMotion: reduceMotion))

            Button {
                SoundPlayer.shared.play(.uiClick)
                game.play()
            } label: {
                HStack(spacing: 16 * u) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 28 * u, weight: .bold))
                    Text(t.play.uppercased(with: locale))
                        .font(.display(40 * u))
                }
                .frame(width: 430 * u, height: 92 * u)
            }
            .buttonStyle(PrimaryButtonStyle(large: true, scale: u))
            .keyboardShortcut(.defaultAction)
            .padding(.top, 30 * u)
            .modifier(Entrance(appeared: appeared, delay: 0.15, reduceMotion: reduceMotion))
        }
    }

    private func stats(u: CGFloat) -> some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        let s = 1.15 * u
        let locale = Locale(identifier: settings.lang == .tr ? "tr" : "en")
        return VStack(spacing: 10 * u) {
            Text(t.statisticsFor(settings.difficulty).uppercased(with: locale))
                .font(.system(size: max(14 * u, 11), weight: .heavy))
                .tracking(2.4 * u)
                .foregroundStyle(p.inkSecondary)
                .contentTransition(.opacity)
            HStack(spacing: 18 * u) {
            StatTile(value: "\(settings.wins)", label: t.wins, symbol: "trophy.fill", highlight: true, scale: s)
            StatTile(value: "\(settings.losses)", label: t.losses, symbol: "flag.fill", scale: s)
            StatTile(
                value: settings.bestAccuracy > 0 ? t.percent(settings.bestAccuracy) : "–",
                label: t.bestAccuracy,
                symbol: "scope",
                scale: s
            )
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: settings.difficulty)
        .opacity(settings.mode == .duo ? 0.5 : 1)
        .modifier(Entrance(appeared: appeared, delay: 0.2, reduceMotion: reduceMotion))
    }
}

struct HomeColumnLayout: Layout {
    var minGaps: (CGFloat, CGFloat)
    var weights: (CGFloat, CGFloat) = (124, 164)

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let sizes = subviews.map { $0.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)) }
        let content = sizes.reduce(0) { $0 + $1.height }
        let free = max(bounds.height - content, 0)
        let top = min(max(bounds.height * 0.15, 72), max(72, free / 3))
        let rest = max(free - top, 0)
        let total = weights.0 + weights.1
        let gaps = [
            max(minGaps.0, rest * weights.0 / total),
            max(minGaps.1, rest * weights.1 / total)
        ]
        var y = bounds.minY + top
        for (index, subview) in subviews.enumerated() {
            subview.place(
                at: CGPoint(x: bounds.midX, y: y),
                anchor: .top,
                proposal: ProposedViewSize(width: bounds.width, height: sizes[index].height)
            )
            y += sizes[index].height
            if index < gaps.count {
                y += gaps[index]
            }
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

#if os(iOS)
#Preview("iPhone SE", traits: .fixedLayout(width: 375, height: 667)) {
    HomePreviewHost()
}

#Preview("iPhone 17", traits: .fixedLayout(width: 402, height: 874)) {
    HomePreviewHost()
}

#Preview("iPhone 17 yatay", traits: .fixedLayout(width: 874, height: 402)) {
    HomePreviewHost()
}

#Preview("iPad dar pencere", traits: .fixedLayout(width: 375, height: 1024)) {
    HomePreviewHost()
}

#Preview("iPad dikey", traits: .fixedLayout(width: 820, height: 1180)) {
    HomePreviewHost()
}

private struct HomePreviewHost: View {
    let settings: AppSettings
    let game: GameController

    init() {
        Assets.registerFonts()
        settings = AppSettings.shared
        game = GameController(settings: AppSettings.shared)
    }

    var body: some View {
        HomeView()
            .environment(settings)
            .environment(game)
    }
}
#endif
