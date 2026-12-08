import SwiftUI
import FleetCore

struct GameView: View {
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = settings.t
        GeometryReader { geo in
            let horizontalPadding: CGFloat = 36
            let gap: CGFloat = 32
            let topBar: CGFloat = 70
            let header: CGFloat = 78
            let bottomSpace: CGFloat = 36
            let byWidth = (geo.size.width - horizontalPadding * 2 - gap) / 2
            let byHeight = geo.size.height - topBar - header - bottomSpace - 16
            let side = max(260, min(byWidth, byHeight))

            let scale = min(max(side / 480, 0.9), 1.6)

            VStack(spacing: 0) {
                TopBar()
                    .frame(height: topBar)
                Spacer(minLength: 8)
                HStack(alignment: .top, spacing: gap) {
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
                    ZStack {
                        if game.isPlacement {
                            PlacementPanel(side: side, scale: scale)
                                .transition(.move(edge: .trailing).combined(with: .opacity))
                        } else {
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
                        }
                    }
                    .frame(width: side)
                }
                .padding(.horizontal, horizontalPadding)
                .overlay(alignment: .top) {
                    if let toast = game.toast {
                        ToastBadge(toast: toast, scale: scale)
                            .padding(.top, FleetHeader.height(scale) + 14 + 22 * scale)
                            .transition(.scale(scale: 0.8).combined(with: .opacity))
                            .id(toast.id)
                    }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.75), value: game.toast?.id)
                .animation(.spring(response: 0.55, dampingFraction: 0.88), value: game.isPlacement)
                Spacer(minLength: bottomSpace)
            }
            .frame(maxWidth: .infinity)
        }
        .overlay {
            if let result = game.result {
                ResultOverlay(result: result)
                    .transition(.opacity)
            }
        }
    }
}

struct TopBar: View {
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings

    var body: some View {
        let t = settings.t
        ZStack {
            HStack(spacing: 10) {
                Button {
                    SoundPlayer.shared.play(.back)
                    game.goHome()
                } label: {
                    Label(t.menu, systemImage: "chevron.left")
                        .labelStyle(.titleAndIcon)
                        .padding(.horizontal, 8)
                }
                .buttonStyle(IconButtonStyle())
                BrandSymbol(size: 30)
                Spacer()
                SoundToggleButton()
                SettingsLink {
                    Image(systemName: "gearshape.fill")
                }
                .buttonStyle(IconButtonStyle())
                .help(t.settings)
            }
            .padding(.leading, 82)
            .padding(.trailing, 20)
            TurnPill()
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
    }
}

struct TurnPill: View {
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        let (text, symbol, color): (String, String, Color) = {
            if game.isPlacement { return (t.statusPlace, "square.grid.3x3.fill", p.accent) }
            if game.result != nil || game.phase == .finished { return (t.statusFinished, "flag.checkered", p.gold) }
            if game.isPlayerTurn { return (t.statusYourTurn, "scope", p.accent) }
            return (t.statusEnemyTurn, "eye.fill", p.coral)
        }()
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .bold))
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.pulse, isActive: game.isBotTurn)
            Text(text)
                .font(.display(20))
                .contentTransition(.opacity)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 22)
        .frame(height: 46)
        .glassPanel(cornerRadius: 23, tint: color.opacity(0.12))
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: text)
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
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let p = Palette.resolve(scheme)
        VStack(spacing: 14) {
            FleetHeader(title: title, sunk: sunk, isEnemy: isEnemy, active: active, scale: scale)
            BoardView(scene: scene)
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
            HStack(spacing: 8 * k) {
                ForEach(ShipKind.allCases, id: \.self) { kind in
                    ShipIcon(kind: kind, sunk: sunk.contains(kind), height: 16 * k)
                        .scaleEffect(sunk.contains(kind) ? 0.92 : 1)
                        .animation(.spring(response: 0.35, dampingFraction: 0.6), value: sunk.contains(kind))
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
