import SwiftUI

#if os(macOS)
import AppKit
typealias PlatformImage = NSImage

extension Image {
    init(platform image: PlatformImage) {
        self.init(nsImage: image)
    }
}
#else
import UIKit
typealias PlatformImage = UIImage

extension Image {
    init(platform image: PlatformImage) {
        self.init(uiImage: image)
    }
}
#endif

enum Platform {
    #if os(macOS)
    static let isTouch = false
    static let isPhone = false
    #else
    static let isTouch = true
    static let isPhone = UIDevice.current.userInterfaceIdiom == .phone
    #endif
    static let isPad = isTouch && !isPhone
}
