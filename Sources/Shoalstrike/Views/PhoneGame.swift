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
        let controlWidth = min(size.width - padding * 2, max(side, 360))

        VStack(spacing: 0) {
            TopBar(compact: true)
                .frame(height: topBar)
            Spacer(minLength: 8)
            ZStack {
                if showingEnemy {
                    BoardColumn(
                        title: game.foeName(t),
                        sunk: game.enemySunk,
                        isEnemy: true,
                        active: game.isPlayerTurn,
                        scene: game.enemyScene,
                        side: side,
                        scale: scale,
                        shake: game.enemyShake
                    )
                    .transition(.offset(x: 36).combined(with: .opacity).combined(with: .scale(scale: 0.97)))
                } else {
                    BoardColumn(
                        title: game.ownName(t),
                        sunk: game.playerSunk,
                        isEnemy: false,
                        active: game.isPlacement || game.isBotTurn,
                        scene: game.playerScene,
                        side: side,
                        scale: scale,
                        shake: game.playerShake
                    )
                    .transition(.offset(x: -36).combined(with: .opacity).combined(with: .scale(scale: 0.97)))
                }
            }
            .frame(width: side)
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
                    PhonePlacementBar(width: controlWidth)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    BoardSwitcher(focus: $focus, width: controlWidth)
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
        .onChange(of: game.defeated) { _, lost in
            guard lost else { return }
            focus = .enemy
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
            segment(.player, title: game.ownName(t), remaining: total - game.playerSunk.count, alert: game.isBotTurn, p: p)
            segment(.enemy, title: game.foeName(t), remaining: total - game.enemySunk.count, alert: game.isPlayerTurn, p: p)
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
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SecondaryButtonStyle())

                Button {
                    game.ready()
                } label: {
                    Label(t.ready, systemImage: "checkmark")
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .frame(width: width)
    }
}

struct PhoneLandscapeGame: View {
    let size: CGSize
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings

    var body: some View {
        let t = settings.t
        let rail: CGFloat = 52
        let gap: CGFloat = 14
        let header: CGFloat = 22
        let headerGap: CGFloat = 8
        let verticalPadding: CGFloat = 10
        let side = max(150, min((size.width - rail - gap * 3) / 2, size.height - header - headerGap - verticalPadding * 2))
        let scale = min(max(side / 480, 0.6), 1.6)

        HStack(spacing: gap) {
            LandscapeRail()
                .frame(width: rail)
            HStack(alignment: .top, spacing: gap) {
                BoardColumn(
                    title: game.ownName(t),
                    sunk: game.playerSunk,
                    isEnemy: false,
                    active: game.isPlacement || game.isBotTurn,
                    scene: game.playerScene,
                    side: side,
                    scale: scale,
                    shake: game.playerShake,
                    slimHeaderHeight: header
                )
                ZStack {
                    if game.isPlacement {
                        PlacementPanel(side: side, scale: scale, slimHeaderHeight: header)
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                    } else {
                        BoardColumn(
                            title: game.foeName(t),
                            sunk: game.enemySunk,
                            isEnemy: true,
                            active: game.isPlayerTurn,
                            scene: game.enemyScene,
                            side: side,
                            scale: scale,
                            shake: game.enemyShake,
                            slimHeaderHeight: header
                        )
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                    }
                }
                .frame(width: side)
            }
            .overlay(alignment: .top) {
                if let toast = game.toast {
                    ToastBadge(toast: toast, scale: max(scale * 0.8, 0.6))
                        .padding(.top, header + headerGap + 10)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                        .id(toast.id)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: game.toast?.id)
            .animation(.spring(response: 0.55, dampingFraction: 0.88), value: game.isPlacement)
        }
        .padding(.vertical, verticalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct LandscapeRail: View {
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let (symbol, color): (String, Color) = {
            if game.isPlacement { return ("square.grid.3x3.fill", p.accent) }
            if game.result != nil || game.phase == .finished { return ("flag.checkered", p.gold) }
            if game.phase == .handoff { return ("arrow.left.arrow.right", p.accent) }
            if game.isPlayerTurn { return ("scope", p.accent) }
            return ("eye.fill", p.coral)
        }()
        VStack(spacing: 12) {
            Button {
                SoundPlayer.shared.play(.back)
                game.goHome()
            } label: {
                Image(systemName: "chevron.left")
            }
            .buttonStyle(IconButtonStyle())
            .accessibilityLabel(settings.t.menu)

            Spacer(minLength: 8)

            Image(systemName: symbol)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(color)
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.pulse, isActive: game.isBotTurn || reviewing)
                .frame(width: 46, height: 46)
                .glassPanel(cornerRadius: 23, tint: color.opacity(reviewing ? 0.3 : 0.14))
                .contentShape(Circle())
                .onTapGesture {
                    guard reviewing else { return }
                    SoundPlayer.shared.play(.uiClick)
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        game.reviewingBoard = false
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: symbol)
                .accessibilityLabel(statusText)
                .accessibilityAddTraits(reviewing ? .isButton : [])
                .accessibilityAction {
                    guard reviewing else { return }
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        game.reviewingBoard = false
                    }
                }

            Spacer(minLength: 8)

            SoundToggleButton()
            SettingsButton()
        }
    }

    private var reviewing: Bool {
        game.result != nil && game.reviewingBoard
    }

    private var statusText: String {
        let t = settings.t
        if game.isPlacement { return game.placeStatus(t) }
        if reviewing { return t.backToResult }
        if game.result != nil || game.phase == .finished { return t.statusFinished }
        if game.phase == .handoff { return t.statusHandoff }
        if game.isPlayerTurn { return game.turnStatus(t) }
        return t.statusEnemyTurn
    }
}
