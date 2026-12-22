import SwiftUI

struct ResultOverlay: View {
    let result: GameController.MatchResult
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme
    @State private var appeared = false

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        let titleColor = result.won ? p.gold : p.coral
        let title = result.winner.map(t.winnerTitle) ?? (result.won ? t.victory : t.defeat)
        let subtitle = result.winner != nil ? t.duoSubtitle : (result.won ? t.victorySubtitle : t.defeatSubtitle)
        GeometryReader { geo in
            let fit = min(1, (geo.size.width - 32) / 540, (geo.size.height - 32) / 530)
            ZStack {
                Color.black.opacity(p.isDark ? 0.35 : 0.22)
                    .ignoresSafeArea()

                VStack(spacing: 18) {
                    Image(systemName: result.won ? "trophy.fill" : "water.waves")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(titleColor)
                        .symbolEffect(.bounce, value: appeared)
                    Text(title)
                        .font(.display(58))
                        .foregroundStyle(titleColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(subtitle)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(p.inkSecondary)
                        .multilineTextAlignment(.center)

                    if result.newRecord && result.won {
                        Label(t.newRecord, systemImage: "star.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(p.gold)
                            .padding(.horizontal, 14)
                            .frame(height: 30)
                            .background(p.gold.opacity(0.14), in: Capsule())
                    }

                    HStack(spacing: 12) {
                        StatTile(value: "\(result.shots)", label: t.shots, symbol: "target")
                        StatTile(value: t.percent(result.accuracy), label: t.accuracy, symbol: "scope", highlight: result.newRecord)
                        StatTile(value: "\(result.shipsLost)", label: t.shipsLost, symbol: "lifepreserver")
                    }
                    .padding(.top, 6)

                    VStack(spacing: 12) {
                        Button {
                            SoundPlayer.shared.play(.uiClick)
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.88)) {
                                game.reviewingBoard = true
                            }
                        } label: {
                            Label(t.viewBoard, systemImage: "eye").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(SecondaryButtonStyle())

                        HStack(spacing: 12) {
                            Button {
                                SoundPlayer.shared.play(.uiClick)
                                game.goHome()
                            } label: {
                                Text(t.menu).frame(maxWidth: .infinity)
                            }
                            .buttonStyle(SecondaryButtonStyle())

                            Button {
                                SoundPlayer.shared.play(.uiClick)
                                game.play()
                            } label: {
                                Label(t.playAgain, systemImage: "arrow.clockwise").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(PrimaryButtonStyle())
                            .keyboardShortcut(.defaultAction)
                        }
                    }
                    .padding(.top, 8)
                }
                .padding(36)
                .frame(width: 540)
                .glassPanel(cornerRadius: 30, tint: p.surface.opacity(p.isDark ? 0.55 : 0.75))
                .shadow(color: p.shadow, radius: 40, y: 20)
                .scaleEffect((appeared ? 1 : 0.92) * fit)
                .opacity(appeared ? 1 : 0)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                appeared = true
            }
        }
    }
}

#Preview("Defeat") {
    let _ = Assets.registerFonts()
    let settings = AppSettings.shared
    ResultOverlay(result: .init(won: false, shots: 35, accuracy: 43, shipsLost: 5, newRecord: false))
        .environment(settings)
        .environment(GameController(settings: settings))
}

#Preview("Victory, new record") {
    let _ = Assets.registerFonts()
    let settings = AppSettings.shared
    ResultOverlay(result: .init(won: true, shots: 41, accuracy: 51, shipsLost: 2, newRecord: true))
        .environment(settings)
        .environment(GameController(settings: settings))
}

#if os(iOS)
#Preview("Defeat, landscape", traits: .landscapeLeft) {
    let _ = Assets.registerFonts()
    let settings = AppSettings.shared
    ResultOverlay(result: .init(won: false, shots: 35, accuracy: 43, shipsLost: 5, newRecord: false))
        .environment(settings)
        .environment(GameController(settings: settings))
}
#endif

#Preview("Two players") {
    let _ = Assets.registerFonts()
    let settings = AppSettings.shared
    ResultOverlay(result: .init(won: true, shots: 38, accuracy: 47, shipsLost: 3, newRecord: false, winner: 1))
        .environment(settings)
        .environment(GameController(settings: settings))
}
