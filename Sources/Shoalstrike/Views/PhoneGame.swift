import SwiftUI
#if canImport(FleetCore)
import FleetCore
#endif

struct SingleBoardGame: View {
    enum Side { case player, enemy }

    let size: CGSize
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @State private var focus: Side = .enemy

    var body: some View {
        let t = settings.t
        let padding: CGFloat = 16
        let topBar: CGFloat = 62
        let header: CGFloat = 78
        let controls: CGFloat = game.isPlacement ? 132 : 64
        let side = max(160, min(size.width - padding * 2, size.height - topBar - header - controls - 28))
        let scale = min(max(side / 480, 0.6), 1.6)
        let showingEnemy = !game.isPlacement && focus == .enemy

        VStack(spacing: 0) {
            TopBar(compact: true)
                .frame(height: topBar)
            Spacer(minLength: 8)
            ZStack {
                if showingEnemy {
                    BoardColumn(
                        title: t.enemy,
                        sunk: game.enemySunk,
                        isEnemy: true,
                        active: game.isPlayerTurn,
                        scene: game.enemyScene,
                        side: side,
                        scale: scale,
                        shake: game.enemyShake
                    )
                    .transition(.move(edge: .trailing).combined(with: .opacity))
                } else {
                    BoardColumn(
                        title: t.you,
                        sunk: game.playerSunk,
                        isEnemy: false,
                        active: game.isPlacement || game.isBotTurn,
                        scene: game.playerScene,
                        side: side,
                        scale: scale,
                        shake: game.playerShake
                    )
                    .transition(.move(edge: .leading).combined(with: .opacity))
                }
            }
            .frame(width: side)
            .clipped()
            .overlay(alignment: .center) {
                if let toast = game.toast {
                    ToastBadge(toast: toast, scale: max(scale, 0.75))
                        .padding(.top, FleetHeader.height(scale))
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                        .id(toast.id)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: game.toast?.id)
            .animation(.spring(response: 0.42, dampingFraction: 0.88), value: showingEnemy)

            Group {
                if game.isPlacement {
                    PhonePlacementBar(width: side)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    BoardSwitcher(focus: $focus, width: side)
                        .transition(.opacity)
                }
            }
            .padding(.top, 18)
            .animation(.spring(response: 0.5, dampingFraction: 0.88), value: game.isPlacement)

            Spacer(minLength: 20)
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            focus = game.isBotTurn ? .player : .enemy
        }
        .onChange(of: game.isPlayerTurn) { _, mine in
            guard !game.isPlacement, game.result == nil else { return }
            focus = mine ? .enemy : .player
        }
        .onChange(of: game.isBotTurn) { _, theirs in
            guard theirs else { return }
            focus = .player
        }
    }
}

struct BoardSwitcher: View {
    @Binding var focus: SingleBoardGame.Side
    let width: CGFloat
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme
    @Namespace private var namespace

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        let total = ShipKind.allCases.count
        HStack(spacing: 4) {
            segment(.player, title: t.you, remaining: total - game.playerSunk.count, alert: game.isBotTurn, p: p)
            segment(.enemy, title: t.enemy, remaining: total - game.enemySunk.count, alert: game.isPlayerTurn, p: p)
        }
        .padding(4)
        .frame(width: width, height: 50)
        .glassPanel(cornerRadius: 25, tint: p.surface.opacity(p.isDark ? 0.25 : 0.6))
    }

    private func segment(_ side: SingleBoardGame.Side, title: String, remaining: Int, alert: Bool, p: Palette) -> some View {
        let selected = focus == side
        return Button {
            guard focus != side else { return }
            SoundPlayer.shared.play(.uiClick)
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                focus = side
            }
        } label: {
            HStack(spacing: 8) {
                if alert {
                    Circle()
                        .fill(p.coral)
                        .frame(width: 7, height: 7)
                }
                Text(title.uppercased(with: Locale(identifier: settings.lang == .tr ? "tr" : "en")))
                    .font(.display(15))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("\(remaining)")
                    .font(.system(size: 12, weight: .bold).monospacedDigit())
                    .contentTransition(.numericText())
                    .padding(.horizontal, 7)
                    .frame(height: 20)
                    .background(Capsule().fill(selected ? p.onAccent.opacity(0.2) : p.accentSoft))
            }
            .foregroundStyle(selected ? p.onAccent : p.ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                if selected {
                    Capsule()
                        .fill(p.accent)
                        .matchedGeometryEffect(id: "selection", in: namespace)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct PhonePlacementBar: View {
    let width: CGFloat
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                Label(t.ruleDrag, systemImage: "arrow.up.and.down.and.arrow.left.and.right")
                Label(t.ruleRotate, systemImage: "arrow.triangle.2.circlepath")
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(p.inkSecondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)

            HStack(spacing: 12) {
                Button {
                    game.shuffle()
                } label: {
                    Label(t.shuffle, systemImage: "shuffle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButtonStyle())

                Button {
                    game.ready()
                } label: {
                    Label(t.ready, systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .frame(width: width)
    }
}
