import SwiftUI
#if canImport(FleetCore)
import FleetCore
#endif

enum PadLayout {
    case split, focus, single, landscape

    static let header: CGFloat = 90
    static let padding: CGFloat = 36
    static let topBar: CGFloat = 70
    static let bottom: CGFloat = 36
    static let gap: CGFloat = 28
    static let barHeight = PhonePlacementBar.fullHeight

    static func splitSide(_ size: CGSize) -> CGFloat {
        let w = size.width
        let h = size.height
        let narrow = w < 700 || h < 500
        let horizontalPadding: CGFloat = narrow ? 16 : 36
        let gap: CGFloat = narrow ? 18 : 32
        let topBar: CGFloat = narrow ? 62 : 70
        let header: CGFloat = 78
        let bottomSpace: CGFloat = narrow ? 20 : 36
        let rowSide = min((w - horizontalPadding * 2 - gap) / 2, h - topBar - header - bottomSpace - 16)
        let columnSide = min(w - horizontalPadding * 2, (h - topBar - header * 2 - gap - bottomSpace - 16) / 2)
        return max(rowSide, columnSide)
    }

    static func focusSides(_ size: CGSize) -> (big: CGFloat, small: CGFloat) {
        let available = size.height - topBar - bottom - 24 - header * 2 - gap
        let big = min(size.width - padding * 2, available * 0.62)
        return (big, available - big)
    }

    static func placementSide(_ size: CGSize) -> CGFloat {
        min(size.width - padding * 2, size.height - topBar - bottom - 24 - header - 18 - barHeight)
    }

    static func choose(_ size: CGSize) -> PadLayout {
        let split = splitSide(size)
        if split < 280 {
            let single = min(size.width - 32, size.height - 62 - 78 - 64 - 28)
            let landscape = min((size.width - 52 - 42) / 2, size.height - 22 - 8 - 20)
            return single >= landscape ? .single : .landscape
        }
        let tall = size.height > size.width
        let focus = focusSides(size)
        if tall && focus.big > split * 1.15 && focus.small >= 220 {
            return .focus
        }
        return .split
    }
}

struct PadFocusGame: View {
    let size: CGSize
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings

    var body: some View {
        let t = settings.t
        let sides = PadLayout.focusSides(size)
        let placementSide = PadLayout.placementSide(size)
        let enemyBig = !game.isBotTurn
        let playerSide = game.isPlacement ? placementSide : (enemyBig ? sides.small : sides.big)
        let enemySide = enemyBig ? sides.big : sides.small
        let bigScale = scale(for: game.isPlacement ? placementSide : sides.big)

        VStack(spacing: 0) {
            TopBar(compact: size.width < 640)
                .frame(height: PadLayout.topBar)
            Spacer(minLength: 8)
            VStack(spacing: PadLayout.gap) {
                BoardColumn(
                    title: game.ownName(t),
                    sunk: game.playerSunk,
                    isEnemy: false,
                    active: game.isPlacement || game.isBotTurn,
                    scene: game.playerScene,
                    side: playerSide,
                    scale: scale(for: playerSide),
                    shake: game.playerShake
                )
                if game.isPlacement {
                    PhonePlacementBar(width: min(placementSide, 560))
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    BoardColumn(
                        title: game.foeName(t),
                        sunk: game.enemySunk,
                        isEnemy: true,
                        active: game.isPlayerTurn,
                        scene: game.enemyScene,
                        side: enemySide,
                        scale: scale(for: enemySide),
                        shake: game.enemyShake
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .overlay(alignment: .center) {
                if let toast = game.toast {
                    ToastBadge(toast: toast, scale: bigScale)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                        .id(toast.id)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: game.toast?.id)
            .animation(.spring(response: 0.55, dampingFraction: 0.88), value: game.isPlacement)
            .animation(.spring(response: 0.5, dampingFraction: 0.9), value: enemyBig)
            Spacer(minLength: PadLayout.bottom)
        }
        .frame(maxWidth: .infinity)
    }

    private func scale(for side: CGFloat) -> CGFloat {
        min(max(side / 480, 0.6), 1.6)
    }
}
