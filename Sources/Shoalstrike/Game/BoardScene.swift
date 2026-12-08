import SpriteKit
import AppKit
import FleetCore

final class BoardScene: SKScene {
    enum Role {
        case player
        case enemy
    }

    let role: Role
    weak var controller: GameController?
    private(set) var board: BoardNode?
    var highlightColor = SKColor(red: 0.06, green: 0.55, blue: 0.55, alpha: 1)
    var dimColor = SKColor(red: 0.98, green: 0.97, blue: 0.95, alpha: 0.38) {
        didSet { board?.setDimColor(dimColor) }
    }

    init(role: Role) {
        self.role = role
        super.init(size: CGSize(width: 480, height: 480))
        scaleMode = .resizeFill
        backgroundColor = .clear
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func load(map: SeaMap) {
        board?.removeFromParent()
        let node = BoardNode(map: map, cell: 40)
        node.setDimColor(dimColor)
        addChild(node)
        board = node
        layoutBoard()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        layoutBoard()
    }

    private func layoutBoard() {
        guard let board else { return }
        let side = min(size.width, size.height)
        guard side > 0 else { return }
        board.setScale(side / board.fullSize)
        board.position = CGPoint(x: size.width / 2, y: size.height / 2)
    }

    func setActive(_ active: Bool, highlight: Bool) {
        board?.setActive(active, highlight: highlight, color: highlightColor)
    }

    private func coords(for event: NSEvent) -> (raw: Coord, valid: Coord?)? {
        guard let board else { return nil }
        let raw = board.rawCoord(at: event.location(in: board))
        return (raw, board.map.contains(raw) ? raw : nil)
    }

    override func mouseMoved(with event: NSEvent) {
        controller?.hover(role, coords(for: event)?.valid)
    }

    override func mouseExited(with event: NSEvent) {
        controller?.hover(role, nil)
    }

    override func mouseDown(with event: NSEvent) {
        guard let c = coords(for: event) else { return }
        controller?.mouseDown(role, raw: c.raw, valid: c.valid, point: event.location(in: self))
    }

    override func mouseDragged(with event: NSEvent) {
        guard let c = coords(for: event) else { return }
        controller?.mouseDragged(role, raw: c.raw, point: event.location(in: self))
    }

    override func mouseUp(with event: NSEvent) {
        controller?.mouseUp(role)
    }

    func animateShot(at c: Coord, completion: @escaping () -> Void) {
        guard let board else {
            completion()
            return
        }
        let target = board.point(for: c)
        let ball = SKShapeNode(circleOfRadius: 6)
        ball.fillColor = SKColor(white: 0.15, alpha: 1)
        ball.strokeColor = SKColor(white: 0, alpha: 0.6)
        ball.lineWidth = 1.5
        ball.zPosition = 20
        ball.position = CGPoint(x: target.x + CGFloat.random(in: -40...40), y: target.y + 230)
        ball.setScale(1.9)
        board.addChild(ball)
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 14, height: 6))
        shadow.fillColor = SKColor(white: 0, alpha: 0.35)
        shadow.strokeColor = .clear
        shadow.position = target
        shadow.zPosition = 19
        shadow.setScale(0.3)
        board.addChild(shadow)
        let fly = SKAction.group([.move(to: target, duration: 0.42), .scale(to: 0.7, duration: 0.42)])
        fly.timingMode = .easeIn
        ball.run(.sequence([fly, .removeFromParent()]))
        shadow.run(.sequence([.scale(to: 1, duration: 0.42), .removeFromParent()]))
        run(.wait(forDuration: 0.42), completion: completion)
    }
}
