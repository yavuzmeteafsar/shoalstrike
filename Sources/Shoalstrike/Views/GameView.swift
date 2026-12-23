import SwiftUI
#if canImport(FleetCore)
import FleetCore
#endif

struct GameView: View {
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            if Platform.isPhone && geo.size.height > geo.size.width {
                SingleBoardGame(size: geo.size)
            } else if Platform.isPhone {
                PhoneLandscapeGame(size: geo.size)
            } else if Platform.isPad {
                switch PadLayout.choose(geo.size) {
                case .single: SingleBoardGame(size: geo.size)
                case .landscape: PhoneLandscapeGame(size: geo.size)
                case .focus: PadFocusGame(size: geo.size)
                case .split: splitLayout(geo)
                }
            } else {
                splitLayout(geo)
            }
        }
        .overlay {
            if let result = game.result, !game.reviewingBoard {
                ResultOverlay(result: result)
                    .transition(.opacity)
            }
        }
        .overlay {
            if game.isPlacement && !settings.tutorialSeen && game.handoff == nil {
                TutorialOverlay()
                    .transition(.opacity)
            }
        }
        .overlay {
            if let handoff = game.handoff {
                HandoffCover(handoff: handoff)
                    .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    private func splitLayout(_ geo: GeometryProxy) -> some View {
        let t = settings.t
        let w = geo.size.width
        let h = geo.size.height
        let narrow = w < 700 || h < 500
        let horizontalPadding: CGFloat = narrow ? 16 : 36
        let gap: CGFloat = narrow ? 18 : 32
        let topBar: CGFloat = narrow ? 62 : 70
        let header: CGFloat = 78
        let bottomSpace: CGFloat = narrow ? 20 : 36
        let rowSide = min((w - horizontalPadding * 2 - gap) / 2, h - topBar - header - bottomSpace - 16)
        let columnSide = min(w - horizontalPadding * 2, (h - topBar - header * 2 - gap - bottomSpace - 16) / 2)
        let vertical = Platform.isTouch && columnSide > rowSide
        let side = max(Platform.isTouch ? 160 : 260, vertical ? columnSide : rowSide)
        let scale = min(max(side / 480, Platform.isTouch ? 0.6 : 0.9), 1.6)
        let layout = vertical
            ? AnyLayout(VStackLayout(spacing: gap))
            : AnyLayout(HStackLayout(alignment: .top, spacing: gap))
        let panelEdge: Edge = vertical ? .bottom : .trailing

        VStack(spacing: 0) {
            TopBar(compact: w < 640)
                .frame(height: topBar)
            Spacer(minLength: 8)
            layout {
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
                ZStack {
                    if game.isPlacement {
                        PlacementPanel(side: side, scale: scale)
                            .transition(.move(edge: panelEdge).combined(with: .opacity))
                    } else {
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
                        .transition(.move(edge: panelEdge).combined(with: .opacity))
                    }
                }
                .frame(width: side)
            }
            .padding(.horizontal, horizontalPadding)
            .overlay(alignment: vertical ? .center : .top) {
                if let toast = game.toast {
                    ToastBadge(toast: toast, scale: scale)
                        .padding(.top, vertical ? 0 : FleetHeader.height(scale) + 14 + 22 * scale)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                        .id(toast.id)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: game.toast?.id)
            .animation(.spring(response: 0.55, dampingFraction: 0.88), value: game.isPlacement)
            .animation(.spring(response: 0.5, dampingFraction: 0.86), value: vertical)
            Spacer(minLength: bottomSpace)
        }
        .frame(maxWidth: .infinity)
    }
}

struct TopBar: View {
    var compact = false
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if compact {
                HStack(spacing: 10) {
                    backButton
                    Spacer(minLength: 4)
                    TurnPill(compact: true)
                    Spacer(minLength: 4)
                    SoundToggleButton()
                    SettingsButton()
                }
                .padding(.horizontal, 14)
            } else {
                ZStack {
                    HStack(spacing: 10) {
                        backButton
                        BrandSymbol(size: 30)
                        Spacer()
                        SoundToggleButton()
                        SettingsButton()
                    }
                    .padding(.leading, Platform.isTouch ? 20 : 82)
                    .padding(.trailing, 20)
                    TurnPill()
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
    }

    private var backButton: some View {
        let t = settings.t
        return Button {
            SoundPlayer.shared.play(.back)
            game.goHome()
        } label: {
            if compact {
                Image(systemName: "chevron.left")
            } else {
                Label(t.menu, systemImage: "chevron.left")
                    .labelStyle(.titleAndIcon)
                    .padding(.horizontal, 8)
            }
        }
        .buttonStyle(IconButtonStyle())
        .accessibilityLabel(t.menu)
    }
}

struct TurnPill: View {
    var compact = false
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        let (text, symbol, color): (String, String, Color) = {
            if game.isPlacement { return (game.placeStatus(t), "square.grid.3x3.fill", p.accent) }
            if reviewing { return (t.backToResult, "flag.checkered", p.gold) }
            if game.result != nil || game.phase == .finished { return (t.statusFinished, "flag.checkered", p.gold) }
            if game.phase == .handoff { return (t.statusHandoff, "arrow.left.arrow.right", p.accent) }
            if game.isPlayerTurn { return (game.turnStatus(t), "scope", p.accent) }
            return (t.statusEnemyTurn, "eye.fill", p.coral)
        }()
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: compact ? 14 : 16, weight: .bold))
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.pulse, isActive: game.isBotTurn || reviewing)
            ZStack {
                Text(text)
                    .font(.display(compact ? 16 : 20))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .id(text)
                    .transition(.asymmetric(
                        insertion: .opacity.animation(.easeOut(duration: 0.18).delay(0.1)),
                        removal: .opacity.animation(.easeIn(duration: 0.1))
                    ))
            }
        }
        .foregroundStyle(color)
        .padding(.horizontal, compact ? 14 : 22)
        .frame(height: compact ? 40 : 46)
        .glassPanel(cornerRadius: compact ? 20 : 23, tint: color.opacity(reviewing ? 0.24 : 0.12))
        .contentShape(Capsule())
        .onTapGesture {
            guard reviewing else { return }
            SoundPlayer.shared.play(.uiClick)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                game.reviewingBoard = false
            }
        }
        .accessibilityAddTraits(reviewing ? .isButton : [])
        .accessibilityAction {
            guard reviewing else { return }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                game.reviewingBoard = false
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: text)
    }

    private var reviewing: Bool {
        game.result != nil && game.reviewingBoard
    }
}

struct BoardColumn: View {
    let title: String
    let sunk: Set<ShipKind>
    let isEnemy: Bool
    let active: Bool
    let scene: BoardScene
    let side: CGFloat
    let scale: CGFloat
    let shake: Int
    var slimHeaderHeight: CGFloat? = nil
    @Environment(GameController.self) private var game
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let p = Palette.resolve(scheme)
        VStack(spacing: slimHeaderHeight == nil ? 14 : 8) {
            if let slimHeaderHeight {
                SlimFleetHeader(title: title, sunk: sunk, active: active)
                    .frame(height: slimHeaderHeight)
            } else {
                FleetHeader(title: title, sunk: sunk, isEnemy: isEnemy, active: active, scale: scale, showsIcons: side >= 300)
            }
            BoardView(scene: scene, paused: game.handoff != nil, reducedRate: game.result != nil && !game.reviewingBoard)
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: side / 48 * 1.2, style: .continuous))
                .shadow(color: p.shadow.opacity(active ? 1 : 0.45), radius: active ? 26 : 10, y: active ? 14 : 4)
                .scaleEffect(reduceMotion ? 1 : (active ? 1 : 0.975))
                .modifier(Shake(animatableData: CGFloat(shake)))
                .animation(.easeOut(duration: 0.4), value: shake)
                .animation(.spring(response: 0.45, dampingFraction: 0.85), value: active)
        }
        .frame(width: side)
    }
}

struct FleetHeader: View {
    let title: String
    let sunk: Set<ShipKind>
    let isEnemy: Bool
    let active: Bool
    var scale: CGFloat = 1
    var showsIcons = true

    static func height(_ scale: CGFloat) -> CGFloat {
        58 * min(scale, 1.3)
    }
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let remaining = ShipKind.allCases.count - sunk.count
        let k = min(scale, 1.3)
        HStack(spacing: 12 * k) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased(with: Locale(identifier: settings.lang == .tr ? "tr" : "en")))
                    .font(.display(18 * k))
                    .foregroundStyle(active ? p.ink : p.inkSecondary)
                Text(settings.t.shipsLeft(remaining))
                    .font(.system(size: 12 * k, weight: .semibold))
                    .foregroundStyle(p.inkSecondary)
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 8)
            if showsIcons {
                HStack(spacing: 8 * k) {
                    ForEach(ShipKind.allCases, id: \.self) { kind in
                        ShipIcon(kind: kind, sunk: sunk.contains(kind), height: 16 * k)
                            .scaleEffect(sunk.contains(kind) ? 0.92 : 1)
                            .animation(.spring(response: 0.35, dampingFraction: 0.6), value: sunk.contains(kind))
                    }
                }
            }
        }
        .padding(.horizontal, 16 * k)
        .frame(height: FleetHeader.height(scale))
        .card(cornerRadius: 16)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(active ? (isEnemy ? p.accent : p.accent).opacity(0.55) : .clear, lineWidth: 2)
        )
        .animation(.easeInOut(duration: 0.25), value: active)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: remaining)
    }
}

struct SlimFleetHeader: View {
    let title: String
    let sunk: Set<ShipKind>
    let active: Bool
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let remaining = ShipKind.allCases.count - sunk.count
        HStack(spacing: 8) {
            Text(title.uppercased(with: Locale(identifier: settings.lang == .tr ? "tr" : "en")))
                .font(.display(14))
                .foregroundStyle(active ? p.ink : p.inkSecondary)
            Text("\(remaining)")
                .font(.system(size: 11, weight: .bold).monospacedDigit())
                .foregroundStyle(active ? p.onAccent : p.inkSecondary)
                .contentTransition(.numericText())
                .padding(.horizontal, 6)
                .frame(height: 18)
                .background(Capsule().fill(active ? p.accent : p.accentSoft))
            Spacer(minLength: 6)
            HStack(spacing: 5) {
                ForEach(ShipKind.allCases, id: \.self) { kind in
                    ShipIcon(kind: kind, sunk: sunk.contains(kind), height: 10)
                }
            }
        }
        .lineLimit(1)
        .animation(.easeInOut(duration: 0.25), value: active)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: remaining)
    }
}

struct ToastBadge: View {
    let toast: GameController.Toast
    var scale: CGFloat = 1
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        let (text, symbol, color): (String, String, Color) = {
            switch toast.kind {
            case .hit: return (t.hit, "flame.fill", p.coral)
            case .miss: return (t.miss, "drop.fill", p.sea)
            case let .sunk(kind): return (t.sunk(kind), "water.waves", p.coral)
            }
        }()
        let k = min(scale, 1.4)
        HStack(spacing: 12 * k) {
            Image(systemName: symbol)
                .font(.system(size: 24 * k, weight: .bold))
                .symbolEffect(.bounce, value: toast.id)
            Text(text)
                .font(.display(30 * k))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 30 * k)
        .frame(height: 64 * k)
        .glassPanel(cornerRadius: 32 * k, tint: Color.white.opacity(p.isDark ? 0.10 : 0.6))
        .shadow(color: p.shadow, radius: 18, y: 8)
    }
}
