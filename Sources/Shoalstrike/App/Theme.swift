import SwiftUI
import SpriteKit

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

struct Palette {
    let isDark: Bool
    let background: Color
    let surface: Color
    let border: Color
    let ink: Color
    let inkSecondary: Color
    let accent: Color
    let onAccent: Color
    let accentSoft: Color
    let sea: Color
    let coral: Color
    let gold: Color
    let shadow: Color

    static let light = Palette(
        isDark: false,
        background: Color(hex: 0xFBF8F2),
        surface: Color(hex: 0xFFFFFF),
        border: Color(hex: 0xECE4D6),
        ink: Color(hex: 0x1D2A33),
        inkSecondary: Color(hex: 0x5E6B73),
        accent: Color(hex: 0x0F8B8D),
        onAccent: Color(hex: 0xFFFFFF),
        accentSoft: Color(hex: 0x0F8B8D, alpha: 0.10),
        sea: Color(hex: 0x3BA3C7),
        coral: Color(hex: 0xE4572E),
        gold: Color(hex: 0xC9921F),
        shadow: Color(hex: 0x1D2A33, alpha: 0.14)
    )

    static let dark = Palette(
        isDark: true,
        background: Color(hex: 0x0B5E60),
        surface: Color(hex: 0x0A4F51),
        border: Color(hex: 0xFFFFFF, alpha: 0.12),
        ink: Color(hex: 0xFBF8F2),
        inkSecondary: Color(hex: 0xCFE5E1),
        accent: Color(hex: 0xFBF8F2),
        onAccent: Color(hex: 0x0B5E60),
        accentSoft: Color(hex: 0xFFFFFF, alpha: 0.10),
        sea: Color(hex: 0x3BA3C7),
        coral: Color(hex: 0xFF7A55),
        gold: Color(hex: 0xF2C45A),
        shadow: Color(hex: 0x021F20, alpha: 0.35)
    )

    static func resolve(_ scheme: ColorScheme) -> Palette {
        scheme == .dark ? .dark : .light
    }

    var skAccent: SKColor { SKColor(accent) }
}

extension Font {
    static func display(_ size: CGFloat) -> Font {
        .custom("BlackOpsOne-Regular", size: size)
    }
}

struct GlassPanel: ViewModifier {
    var cornerRadius: CGFloat = 20
    var tint: Color? = nil

    func body(content: Content) -> some View {
        if #available(macOS 26.0, iOS 26.0, *) {
            content.glassEffect(tint.map { Glass.regular.tint($0) } ?? Glass.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .background(tint ?? .clear, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
                )
        }
    }
}

struct Card: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    var cornerRadius: CGFloat = 18

    func body(content: Content) -> some View {
        let p = Palette.resolve(scheme)
        content
            .background(p.surface, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(p.border, lineWidth: 1)
            )
            .shadow(color: p.shadow.opacity(0.5), radius: 12, y: 4)
    }
}

extension View {
    func glassPanel(cornerRadius: CGFloat = 20, tint: Color? = nil) -> some View {
        modifier(GlassPanel(cornerRadius: cornerRadius, tint: tint))
    }

    func card(cornerRadius: CGFloat = 18) -> some View {
        modifier(Card(cornerRadius: cornerRadius))
    }
}

struct HoverLift<Content: View>: View {
    let pressed: Bool
    @ViewBuilder let content: () -> Content
    @State private var hovering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        content()
            .scaleEffect(reduceMotion ? 1 : (pressed ? 0.96 : (hovering ? 1.02 : 1)))
            .brightness(hovering && !pressed ? 0.03 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.9), value: pressed)
            .animation(.spring(response: 0.3, dampingFraction: 0.9), value: hovering)
            .onHover { hovering = $0 }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme
    var large = false
    var scale: CGFloat = 1

    func makeBody(configuration: Configuration) -> some View {
        let p = Palette.resolve(scheme)
        HoverLift(pressed: configuration.isPressed) {
            configuration.label
                .font(.system(size: (large ? 19 : 15) * scale, weight: .bold))
                .foregroundStyle(p.onAccent)
                .padding(.horizontal, (large ? 40 : 22) * scale)
                .frame(minHeight: (large ? 56 : 44) * scale)
                .background(p.accent, in: RoundedRectangle(cornerRadius: (large ? 18 : 14) * scale, style: .continuous))
                .shadow(color: p.shadow, radius: large ? 16 : 8, y: large ? 8 : 4)
        }
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme
    var scale: CGFloat = 1

    func makeBody(configuration: Configuration) -> some View {
        let p = Palette.resolve(scheme)
        HoverLift(pressed: configuration.isPressed) {
            configuration.label
                .font(.system(size: 15 * scale, weight: .semibold))
                .foregroundStyle(p.ink)
                .padding(.horizontal, 20 * scale)
                .frame(minHeight: 44 * scale)
                .background(p.accentSoft, in: RoundedRectangle(cornerRadius: 14 * scale, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14 * scale, style: .continuous)
                        .strokeBorder(p.border, lineWidth: 1)
                )
        }
    }
}

struct IconButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        let p = Palette.resolve(scheme)
        HoverLift(pressed: configuration.isPressed) {
            configuration.label
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(p.ink)
                .frame(minWidth: 40, minHeight: 40)
                .padding(.horizontal, 4)
                .glassPanel(cornerRadius: 20)
        }
    }
}

struct Shake: GeometryEffect {
    var amount: CGFloat = 7
    var shakes: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(animatableData * .pi * shakes * 2), y: 0))
    }
}
