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

    func makeNSView(context: Context) -> BoardSKView {
        let view = BoardSKView(frame: .zero)
        view.allowsTransparency = true
        view.preferredFramesPerSecond = 60
        view.ignoresSiblingOrder = true
        view.presentScene(scene)
        return view
    }

    func updateNSView(_ nsView: BoardSKView, context: Context) {
        if nsView.scene !== scene {
            nsView.presentScene(scene)
        }
    }

    static func dismantleNSView(_ nsView: BoardSKView, coordinator: ()) {
        nsView.presentScene(nil)
    }
}
#else
final class BoardSKView: SKView {}

struct BoardView: UIViewRepresentable {
    let scene: BoardScene

    func makeUIView(context: Context) -> BoardSKView {
        let view = BoardSKView(frame: .zero)
        view.allowsTransparency = true
        view.backgroundColor = .clear
        view.isOpaque = false
        view.isMultipleTouchEnabled = false
        view.preferredFramesPerSecond = 60
        view.ignoresSiblingOrder = true
        view.presentScene(scene)
        return view
    }

    func updateUIView(_ uiView: BoardSKView, context: Context) {
        if uiView.scene !== scene {
            uiView.presentScene(scene)
        }
    }

    static func dismantleUIView(_ uiView: BoardSKView, coordinator: ()) {
        uiView.presentScene(nil)
    }
}
#endif
