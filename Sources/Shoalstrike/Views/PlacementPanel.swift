import SwiftUI
#if canImport(FleetCore)
import FleetCore
#endif

struct PlacementPanel: View {
    let side: CGFloat
    var scale: CGFloat = 1
    var slimHeaderHeight: CGFloat? = nil
    @Environment(GameController.self) private var game
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let t = settings.t
        let compact = side < 420
        let k = scale
        VStack(spacing: slimHeaderHeight == nil ? 14 : 8) {
            if let slimHeaderHeight {
                Text(game.deployTitle(t))
                    .font(.display(14))
                    .foregroundStyle(p.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: slimHeaderHeight)
            } else {
                Color.clear.frame(height: FleetHeader.height(scale))
                    .overlay(alignment: .leading) {
                        VStack(alignment: .leading, spacing: 3 * k) {
                            Text(game.deployTitle(t))
                                .font(.display((compact ? 20 : 24) * min(k, 1.3)))
                                .foregroundStyle(p.ink)
                            Text(t.deploySubtitle)
                                .font(.system(size: 13 * min(k, 1.3), weight: .medium))
                                .foregroundStyle(p.inkSecondary)
                                .lineLimit(2)
                        }
                    }
            }

            VStack(spacing: 0) {
                VStack(spacing: (compact ? 4 : 6) * k) {
                    ForEach(ShipKind.allCases, id: \.self) { kind in
                        ShipRow(kind: kind, highlighted: game.draggingKind == kind, compact: compact, scale: k)
                    }
                }
                .padding(.vertical, 10 * k)
                .padding(.horizontal, 10 * k)

                Divider().overlay(p.border)

                if side >= 250 {
                    VStack(alignment: .leading, spacing: (compact ? 8 : 11) * k) {
                        RuleRow(symbol: "arrow.up.and.down.and.arrow.left.and.right", text: t.ruleDrag, scale: k)
                        RuleRow(symbol: "arrow.triangle.2.circlepath", text: t.ruleRotate, scale: k)
                        RuleRow(symbol: "square.dashed", text: t.ruleNoTouch, scale: k)
                        RuleRow(symbol: "scope", text: t.ruleExtraShot, scale: k)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16 * k)
                }

                Spacer(minLength: 0)

                HStack(spacing: 12 * k) {
                    Button {
                        game.shuffle()
                    } label: {
                        Label(t.shuffle, systemImage: "shuffle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(SecondaryButtonStyle(scale: k))

                    Button {
                        game.ready()
                    } label: {
                        Label(t.ready, systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle(scale: k))
                    .keyboardShortcut(.defaultAction)
                }
                .padding(16 * k)
            }
            .frame(width: side, height: side)
            .card(cornerRadius: 22)
        }
        .frame(width: side)
    }
}

private struct ShipRow: View {
    let kind: ShipKind
    let highlighted: Bool
    let compact: Bool
    var scale: CGFloat = 1
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let k = scale
        HStack(spacing: 12 * k) {
            ShipIcon(kind: kind, height: (compact ? 15 : 18) * k)
                .frame(width: (compact ? 82 : 100) * k, alignment: .leading)
            Text(settings.t.shipName(kind))
                .font(.system(size: (compact ? 13 : 14) * k, weight: .semibold))
                .foregroundStyle(p.ink)
            Spacer()
            HStack(spacing: 4 * k) {
                ForEach(0..<kind.length, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 2 * k, style: .continuous)
                        .fill(highlighted ? p.accent : p.sea.opacity(0.75))
                        .frame(width: 10 * k, height: 10 * k)
                }
            }
        }
        .padding(.horizontal, 10 * k)
        .frame(height: (compact ? 30 : 36) * k)
        .background(
            RoundedRectangle(cornerRadius: 10 * k, style: .continuous)
                .fill(highlighted ? p.accentSoft : .clear)
        )
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: highlighted)
    }
}

private struct RuleRow: View {
    let symbol: String
    let text: String
    var scale: CGFloat = 1
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let k = scale
        HStack(spacing: 12 * k) {
            Image(systemName: symbol)
                .font(.system(size: 13 * k, weight: .bold))
                .foregroundStyle(p.accent)
                .frame(width: 28 * k, height: 28 * k)
                .background(p.accentSoft, in: RoundedRectangle(cornerRadius: 8 * k, style: .continuous))
            Text(text)
                .font(.system(size: 14 * k, weight: .medium))
                .foregroundStyle(p.ink)
        }
    }
}
