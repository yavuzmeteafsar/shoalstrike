import SpriteKit
import AVFoundation
import CoreText
#if os(macOS)
import AppKit
#else
import UIKit
#endif
#if canImport(FleetCore)
import FleetCore
#endif

enum Assets {
    static let root: URL = {
        if let resources = Bundle.main.resourceURL {
            if FileManager.default.fileExists(atPath: resources.appendingPathComponent("Sprites").path) {
                return resources
            }
            let nested = resources.appendingPathComponent("GameAssets")
            if FileManager.default.fileExists(atPath: nested.appendingPathComponent("Sprites").path) {
                return nested
            }
        }
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources")
    }()

    private static var textures: [String: SKTexture] = [:]
    private static var images: [String: PlatformImage] = [:]

    static func texture(_ path: String) -> SKTexture {
        if let cached = textures[path] { return cached }
        let texture: SKTexture
        if let image = image(path) {
            texture = SKTexture(image: image)
        } else {
            texture = SKTexture()
        }
        texture.filteringMode = .linear
        textures[path] = texture
        return texture
    }

    static func tile(_ index: Int) -> SKTexture {
        texture(String(format: "Tiles/tile_%02d", index))
    }

    static func image(_ spritePath: String) -> PlatformImage? {
        let key = "sprite:" + spritePath
        if let cached = images[key] { return cached }
        let url = root.appendingPathComponent("Sprites").appendingPathComponent(spritePath + ".png")
        #if os(macOS)
        guard let image = NSImage(contentsOf: url) else { return nil }
        #else
        guard let image = UIImage(contentsOfFile: url.path) else { return nil }
        #endif
        images[key] = image
        return image
    }

    static func shipImage(_ kind: ShipKind, state: Int) -> PlatformImage {
        let key = "ship-h:\(kind.rawValue):\(state)"
        if let cached = images[key] { return cached }
        guard let source = image(ShipArt.name(for: kind, state: state)) else { return PlatformImage() }
        let size = source.size
        #if os(macOS)
        let rotated = NSImage(size: NSSize(width: size.height, height: size.width), flipped: false) { rect in
            let transform = NSAffineTransform()
            transform.translateX(by: rect.width, yBy: 0)
            transform.rotate(byDegrees: 90)
            transform.concat()
            source.draw(in: NSRect(origin: .zero, size: size))
            return true
        }
        #else
        let format = UIGraphicsImageRendererFormat()
        format.scale = source.scale
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size.height, height: size.width), format: format)
        let rotated = renderer.image { context in
            let cg = context.cgContext
            cg.translateBy(x: 0, y: size.width)
            cg.rotate(by: -.pi / 2)
            source.draw(in: CGRect(origin: .zero, size: size))
        }
        #endif
        images[key] = rotated
        return rotated
    }

    static func brand(_ name: String) -> PlatformImage {
        let key = "brand:" + name
        if let cached = images[key] { return cached }
        let url = root.appendingPathComponent("Brand").appendingPathComponent(name + ".pdf")
        #if os(macOS)
        let image = NSImage(contentsOf: url) ?? NSImage()
        #else
        let image = renderPDF(url, targetHeight: 600) ?? UIImage()
        #endif
        images[key] = image
        return image
    }

    #if os(iOS)
    private static func renderPDF(_ url: URL, targetHeight: CGFloat) -> UIImage? {
        guard let document = CGPDFDocument(url as CFURL), let page = document.page(at: 1) else { return nil }
        let box = page.getBoxRect(.mediaBox)
        guard box.height > 0 else { return nil }
        let factor = targetHeight / box.height
        let size = CGSize(width: box.width * factor, height: box.height * factor)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            let cg = context.cgContext
            cg.translateBy(x: 0, y: size.height)
            cg.scaleBy(x: factor, y: -factor)
            cg.translateBy(x: -box.minX, y: -box.minY)
            cg.drawPDFPage(page)
        }
    }
    #endif

    static func registerFonts() {
        let url = root.appendingPathComponent("Fonts").appendingPathComponent("BlackOpsOne-Regular.ttf")
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }

    #if os(macOS)
    static var appIcon: NSImage? {
        NSImage(contentsOf: root.appendingPathComponent("AppIcon.icns"))
    }
    #endif

    static func soundURL(_ name: String) -> URL {
        root.appendingPathComponent("Sounds").appendingPathComponent(name + ".m4a")
    }
}

enum ShipArt {
    static func name(for kind: ShipKind, state: Int) -> String {
        "Ships/\(kind.rawValue)_\(min(max(state, 0), 3))"
    }
}

enum SoundCategory: String, CaseIterable, Identifiable {
    case combat
    case interface
    case music
    case ambience

    var id: String { rawValue }

    var preview: Sound? {
        switch self {
        case .combat: return .hit
        case .interface: return .place
        case .music: return .victory
        case .ambience: return nil
        }
    }
}

enum Sound: String, CaseIterable {
    case fire, miss, hit, sink
    case uiClick = "ui_click"
    case uiHover = "ui_hover"
    case place, rotate, invalid, ready, back
    case victory, defeat

    var category: SoundCategory {
        switch self {
        case .fire, .miss, .hit, .sink: return .combat
        case .victory, .defeat: return .music
        default: return .interface
        }
    }
}

final class SoundPlayer {
    static let shared = SoundPlayer()

    var isEnabled = true
    private var pools: [Sound: [AVAudioPlayer]] = [:]
    private var volumes: [SoundCategory: Float] = [:]

    func setVolume(_ volume: Double, for category: SoundCategory) {
        volumes[category] = Float(max(0, min(1, volume)))
        if category == .ambience, let ambience, ambience.isPlaying {
            ambience.setVolume(ambienceVolume * (volumes[.ambience] ?? 1), fadeDuration: 0.2)
        }
    }

    private init() {
        Task.detached(priority: .userInitiated) { [weak self] in
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            try? session.setCategory(.ambient, mode: .default)
            try? session.setActive(true)
            #endif
            let built = Self.buildPools()
            await MainActor.run {
                self?.pools = built
            }
        }
    }

    private static func buildPools() -> [Sound: [AVAudioPlayer]] {
        var result: [Sound: [AVAudioPlayer]] = [:]
        for sound in Sound.allCases {
            let count = [.fire, .hit, .miss, .uiHover].contains(sound) ? 3 : 1
            result[sound] = (0..<count).compactMap { _ in
                let player = try? AVAudioPlayer(contentsOf: Assets.soundURL(sound.rawValue))
                player?.prepareToPlay()
                return player
            }
        }
        return result
    }

    private var ambience: AVAudioPlayer?
    private let ambienceVolume: Float = 0.22

    func setAmbience(_ on: Bool) {
        if on {
            if ambience == nil {
                let url = Assets.root.appendingPathComponent("Sounds").appendingPathComponent("ambience.caf")
                ambience = try? AVAudioPlayer(contentsOf: url)
                ambience?.numberOfLoops = -1
                ambience?.volume = 0
                ambience?.prepareToPlay()
            }
            guard let ambience else { return }
            if !ambience.isPlaying {
                ambience.volume = 0
                ambience.play()
            }
            ambience.setVolume(ambienceVolume * (volumes[.ambience] ?? 1), fadeDuration: 1.5)
        } else if let ambience, ambience.isPlaying {
            ambience.setVolume(0, fadeDuration: 0.6)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { [weak self] in
                guard let player = self?.ambience, player.volume < 0.01 else { return }
                player.pause()
            }
        }
    }

    func play(_ sound: Sound, volume: Float = 1) {
        guard isEnabled, let pool = pools[sound], !pool.isEmpty else { return }
        let level = volume * (volumes[sound.category] ?? 1)
        guard level > 0.001 else { return }
        let player = pool.first { !$0.isPlaying } ?? pool[0]
        player.currentTime = 0
        player.volume = level
        player.play()
    }
}
