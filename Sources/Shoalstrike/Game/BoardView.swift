import SwiftUI
import SpriteKit

#if os(macOS)

final class BoardSKView: SKView {
    private var trackingArea: NSTrackingArea?

    override var acceptsFirstResponder: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.acceptsMouseMovedEvents = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea {
            removeTrackingArea(trackingArea)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }
}

struct BoardView: NSViewRepresentable {
    let scene: BoardScene
    var paused = false
    var reducedRate = false

    func makeNSView(context: Context) -> BoardSKView {
        let view = BoardSKView(frame: .zero)
        view.allowsTransparency = true
        view.ignoresSiblingOrder = true
        BoardRendering.configure(view, paused: paused, reducedRate: reducedRate)
        BoardRendering.attachStats(view)
        view.presentScene(scene)
        return view
    }

    func updateNSView(_ nsView: BoardSKView, context: Context) {
        if nsView.scene !== scene {
            nsView.presentScene(scene)
        }
        BoardRendering.configure(nsView, paused: paused, reducedRate: reducedRate)
    }

    static func dismantleNSView(_ nsView: BoardSKView, coordinator: ()) {
        nsView.presentScene(nil)
    }
}
#else
final class BoardSKView: SKView {}

struct BoardView: UIViewRepresentable {
    let scene: BoardScene
    var paused = false
    var reducedRate = false

    func makeUIView(context: Context) -> BoardSKView {
        let view = BoardSKView(frame: .zero)
        view.allowsTransparency = true
        view.backgroundColor = .clear
        view.isOpaque = false
        view.isMultipleTouchEnabled = false
        view.ignoresSiblingOrder = true
        BoardRendering.configure(view, paused: paused, reducedRate: reducedRate)
        BoardRendering.attachStats(view)
        view.presentScene(scene)
        return view
    }

    func updateUIView(_ uiView: BoardSKView, context: Context) {
        if uiView.scene !== scene {
            uiView.presentScene(scene)
        }
        BoardRendering.configure(uiView, paused: paused, reducedRate: reducedRate)
    }

    static func dismantleUIView(_ uiView: BoardSKView, coordinator: ()) {
        uiView.presentScene(nil)
    }
}
#endif

enum BoardRendering {
    static func configure(_ view: SKView, paused: Bool, reducedRate: Bool) {
        let slow = reducedRate || ProcessInfo.processInfo.isLowPowerModeEnabled
        let fps = slow ? 30 : 60
        if view.preferredFramesPerSecond != fps {
            view.preferredFramesPerSecond = fps
        }
        if view.isPaused != paused {
            view.isPaused = paused
        }
    }

    static func attachStats(_ view: SKView) {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-showStats") else { return }
        view.showsFPS = true
        view.showsNodeCount = true
        view.showsDrawCount = true
        #endif
    }
}
