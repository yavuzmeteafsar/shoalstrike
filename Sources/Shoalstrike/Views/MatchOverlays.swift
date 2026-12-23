import SwiftUI

struct HandoffCover: View {
    let handoff: GameController.Handoff
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        GeometryReader { geo in
            let k = min(max(min(geo.size.width / 520, geo.size.height / 640), 0.7), 1.3)
            ZStack {
                p.background.ignoresSafeArea()
                WaveBackground()
                    .ignoresSafeArea()

                VStack(spacing: 16 * k) {
                    Image(systemName: handoff.placing ? "square.grid.3x3.fill" : "scope")
                        .font(.system(size: 30 * k, weight: .bold))
                        .foregroundStyle(p.accent)
                        .frame(width: 72 * k, height: 72 * k)
                        .glassPanel(cornerRadius: 36 * k, tint: p.accent.opacity(0.14))

                    Text(t.player(handoff.player).uppercased(with: Locale(identifier: settings.lang == .tr ? "tr" : "en")))
                        .font(.display(52 * k))
                        .foregroundStyle(p.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)

                    Text(handoff.placing ? t.handoffPlacing : t.handoffFiring)
                        .font(.system(size: 20 * k, weight: .semibold))
                        .foregroundStyle(p.accent)

                    VStack(spacing: 6 * k) {
                        Text(t.passDevice(to: handoff.player))
                        Text(t.handoffNoPeeking)
                    }
                    .font(.system(size: 15 * k, weight: .medium))
                    .foregroundStyle(p.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4 * k)

                    Button {
                        game.dismissHandoff()
                    } label: {
                        Label(t.handoffStart, systemImage: "hand.tap.fill")
                            .frame(width: 260 * k)
                    }
                    .buttonStyle(PrimaryButtonStyle(large: true, scale: k))
                    .keyboardShortcut(.defaultAction)
                    .disabled(!game.handoffReady)
                    .opacity(game.handoffReady ? 1 : 0.6)
                    .padding(.top, 18 * k)

                    Button {
                        SoundPlayer.shared.play(.back)
                        game.goHome()
                    } label: {
                        Text(t.backToMenu)
                            .font(.system(size: 14 * k, weight: .semibold))
                            .foregroundStyle(p.inkSecondary)
                            .frame(minHeight: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 28)
                .frame(maxWidth: 560)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear { game.trace("handoff card visible") }
    }
}

struct TutorialOverlay: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme
    @State private var step = 0
    @State private var appeared = false

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        let tips: [(symbol: String, title: String, body: String)] = [
            ("arrow.up.and.down.and.arrow.left.and.right", t.tipDragTitle, t.tipDragBody),
            ("arrow.triangle.2.circlepath", t.tipRotateTitle, t.tipRotateBody),
            ("scope", t.tipShotTitle, t.tipShotBody)
        ]
        let tip = tips[step]
        let last = step == tips.count - 1
        GeometryReader { geo in
            let fit = min(1, (geo.size.width - 32) / 420)
            ZStack {
                Color.black.opacity(p.isDark ? 0.35 : 0.22)
                    .ignoresSafeArea()

                VStack(spacing: 14) {
                    Text("\(t.tipCounterPrefix) \(step + 1)/\(tips.count)")
                        .font(.system(size: 13, weight: .heavy))
                        .tracking(1.6)
                        .foregroundStyle(p.inkSecondary)

                    Image(systemName: tip.symbol)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(step == 2 ? p.gold : p.accent)
                        .frame(height: 40)
                        .id(step)
                        .transition(.scale(scale: 0.7).combined(with: .opacity))

                    Text(tip.title)
                        .font(.display(28))
                        .foregroundStyle(p.ink)
                        .multilineTextAlignment(.center)

                    Text(tip.body)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(p.inkSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        ForEach(0..<tips.count, id: \.self) { i in
                            Capsule()
                                .fill(i == step ? p.accent : p.border)
                                .frame(width: i == step ? 18 : 7, height: 7)
                        }
                    }
                    .padding(.top, 4)

                    HStack(spacing: 12) {
                        if !last {
                            Button {
                                finish()
                            } label: {
                                Text(t.skip).frame(maxWidth: .infinity)
                            }
                            .buttonStyle(SecondaryButtonStyle())
                        }

                        Button {
                            SoundPlayer.shared.play(.uiClick)
                            if last {
                                finish()
                            } else {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                    step += 1
                                }
                            }
                        } label: {
                            Text(last ? t.gotIt : t.next).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .keyboardShortcut(.defaultAction)
                    }
                    .padding(.top, 6)
                }
                .padding(28)
                .frame(width: 420)
                .glassPanel(cornerRadius: 28, tint: p.surface.opacity(p.isDark ? 0.55 : 0.8))
                .shadow(color: p.shadow, radius: 30, y: 14)
                .scaleEffect((appeared ? 1 : 0.92) * fit)
                .opacity(appeared ? 1 : 0)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.82).delay(0.35)) {
                appeared = true
            }
        }
    }

    private func finish() {
        SoundPlayer.shared.play(.uiClick)
        withAnimation(.easeInOut(duration: 0.25)) {
            settings.tutorialSeen = true
        }
    }
}
