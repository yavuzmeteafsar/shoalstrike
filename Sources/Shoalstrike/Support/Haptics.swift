import Foundation
#if os(iOS)
import UIKit
#endif

enum Haptic {
    case hit
    case sunk
    case damaged
    case victory
    case defeat
}

@MainActor
enum Haptics {
    static func play(_ haptic: Haptic) {
        #if os(iOS)
        guard Platform.isPhone, AppSettings.shared.hapticsOn else { return }
        switch haptic {
        case .hit:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .sunk:
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        case .damaged:
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.8)
        case .victory:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .defeat:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
        #endif
    }
}
