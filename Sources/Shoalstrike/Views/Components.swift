import SwiftUI
#if canImport(FleetCore)
import FleetCore
#endif

struct DifficultySelector: View {
    var scale: CGFloat = 1
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        SegmentedSelector(
            selection: $settings.difficulty,
            options: Difficulty.allCases.map { ($0, settings.t.difficultyName($0)) },
            itemWidth: 112,
            scale: scale
        )
    }
}

struct ModeSelector: View {
    var scale: CGFloat = 1
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        SegmentedSelector(
            selection: $settings.mode,
            options: GameMode.allCases.map { ($0, settings.t.modeName($0)) },
            itemWidth: 170,
            scale: scale
        )
    }
}

struct SegmentedSelector<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [(Value, String)]
    let itemWidth: CGFloat
    var scale: CGFloat = 1
    @Environment(\.colorScheme) private var scheme
    @Namespace private var namespace

    var body: some View {
        let p = Palette.resolve(scheme)
        let k = scale
        HStack(spacing: 4 * k) {
            ForEach(options.indices, id: \.self) { index in
                let option = options[index]
                let selected = selection == option.0
                Button {
                    SoundPlayer.shared.play(.uiClick)
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        selection = option.0
                    }
                } label: {
                    Text(option.1)
                        .font(.system(size: 15 * k, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(selected ? p.onAccent : p.ink)
                        .padding(.horizontal, 6 * k)
                        .frame(width: itemWidth * k, height: 38 * k)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: 11 * k, style: .continuous)
                                    .fill(p.accent)
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4 * k)
        .background(p.surface, in: RoundedRectangle(cornerRadius: 15 * k, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 15 * k, style: .continuous)
                .strokeBorder(p.border, lineWidth: 1)
        )
    }
}

struct StatTile: View {
    let value: String
    let label: String
    var symbol: String
    var highlight = false
    var scale: CGFloat = 1
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = Palette.resolve(scheme)
        let k = scale
        VStack(spacing: 6 * k) {
            Image(systemName: symbol)
                .font(.system(size: 15 * k, weight: .semibold))
                .foregroundStyle(highlight ? p.gold : p.accent)
            Text(value)
                .font(.system(size: 26 * k, weight: .bold, design: .rounded))
                .foregroundStyle(p.ink)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 12 * k, weight: .semibold))
                .foregroundStyle(p.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(width: 132 * k, height: 112 * k)
        .card(cornerRadius: 18 * k)
    }
}

struct ShipIcon: View {
    let kind: ShipKind
    var sunk = false
    var height: CGFloat = 18

    var body: some View {
        let image = Assets.shipImage(kind, state: sunk ? 3 : 0)
        let ratio = image.size.height > 0 ? image.size.width / image.size.height : 4
        Image(platform: image)
            .resizable()
            .interpolation(.high)
            .frame(width: height * ratio * 0.86, height: height)
            .opacity(sunk ? 0.45 : 1)
            .saturation(sunk ? 0 : 1)
    }
}

struct BrandLockup: View {
    var height: CGFloat = 64
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let image = Assets.brand(scheme == .dark ? "Lockup-dark" : "Lockup-light")
        let ratio = image.size.height > 0 ? image.size.width / image.size.height : 8
        Image(platform: image)
            .resizable()
            .interpolation(.high)
            .frame(width: height * ratio, height: height)
            .accessibilityLabel("Shoalstrike")
    }
}

struct BrandSymbol: View {
    var size: CGFloat = 32
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Image(platform: Assets.brand(scheme == .dark ? "Symbol-dark" : "Symbol-light"))
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct WaveBackground: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let p = Palette.resolve(scheme)
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let layers: [(CGFloat, CGFloat, Double, Double)] = [
                    (0.74, 18, 0.10, 0.35),
                    (0.80, 14, 0.16, 0.55),
                    (0.87, 10, 0.24, 0.8)
                ]
                for (i, layer) in layers.enumerated() {
                    let (base, amp, alpha, speed) = layer
                    var path = Path()
                    let y0 = size.height * base
                    path.move(to: CGPoint(x: 0, y: size.height))
                    path.addLine(to: CGPoint(x: 0, y: y0))
                    var x: CGFloat = 0
                    while x <= size.width {
                        let phase = t * speed + Double(i) * 1.7
                        let y = y0 + amp * CGFloat(sin(Double(x) / 120 + phase))
                        path.addLine(to: CGPoint(x: x, y: y))
                        x += 8
                    }
                    path.addLine(to: CGPoint(x: size.width, y: size.height))
                    path.closeSubpath()
                    ctx.fill(path, with: .color(p.sea.opacity(alpha)))
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
