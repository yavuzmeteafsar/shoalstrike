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
        let spare = size.height - topBar - header - 28 - (size.width - padding * 2)
        let allRules = spare >= PhonePlacementBar.fullHeight + 18
        let placementBar = allRules ? PhonePlacementBar.fullHeight : PhonePlacementBar.compactHeight
        let controls: CGFloat = game.isPlacement ? placementBar + 18 : 64
        let side = max(160, min(size.width - padding * 2, size.height - topBar - header - controls - 28))
        let scale = min(max(side / 480, 0.6), 1.6)
        let showingEnemy = !game.isPlacement && focus == .enemy
        let controlWidth = min(size.width - padding * 2, max(side, 360))

        VStack(spacing: 0) {
            TopBar(compact: true)
                .frame(height: topBar)
            Spacer(minLength: 8)
            ZStack {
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
                .modifier(BoardSwap(visible: !showingEnemy, offset: -36))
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
                .modifier(BoardSwap(visible: showingEnemy, offset: 36))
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
                    PhonePlacementBar(width: controlWidth, showsAllRules: allRules)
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
            guard !game.isPlacement, game.phase != .handoff, game.result == nil else { return }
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

struct BoardSwap: ViewModifier {
    let visible: Bool
    let offset: CGFloat

    func body(content: Content) -> some View {
        content
            .scaleEffect(visible ? 1 : 0.97)
            .offset(x: visible ? 0 : offset)
            .opacity(visible ? 1 : 0)
            .zIndex(visible ? 1 : 0)
            .allowsHitTesting(visible)
            .accessibilityHidden(!visible)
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
    static let cardHeight: CGFloat = 48
    static let cardGap: CGFloat = 8
    static let columnGap: CGFloat = 12
    static let sectionGap: CGFloat = 14
    static let buttonHeight: CGFloat = 44
    static let compactHeight = cardHeight + sectionGap + buttonHeight
    static let fullHeight = compactHeight + cardGap + cardHeight

    let width: CGFloat
    var showsAllRules = true
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings

    var body: some View {
        let t = settings.t
        VStack(spacing: Self.sectionGap) {
            VStack(spacing: Self.cardGap) {
                HStack(spacing: Self.columnGap) {
                    RuleCard(symbol: "arrow.up.and.down.and.arrow.left.and.right", text: t.ruleDrag)
                    RuleCard(symbol: "arrow.triangle.2.circlepath", text: t.ruleRotate)
                }
                if showsAllRules {
                    HStack(spacing: Self.columnGap) {
                        RuleCard(symbol: "square.dashed", text: t.ruleNoTouch)
                        RuleCard(symbol: "scope", text: t.ruleExtraShot)
                    }
                }
            }

            HStack(spacing: Self.columnGap) {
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

private struct RuleCard: View {
    let symbol: String
    let text: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        HStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(p.accent)
                .frame(width: 30, height: 30)
                .background(p.accentSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)
            Text(text)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(p.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .frame(maxWidth: .infinity)
        .frame(height: PhonePlacementBar.cardHeight)
        .background(p.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(p.border, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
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
