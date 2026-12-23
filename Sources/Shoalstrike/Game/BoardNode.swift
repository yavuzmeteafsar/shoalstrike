import SpriteKit
#if canImport(FleetCore)
import FleetCore
#endif

final class BoardNode: SKNode {
    let map: SeaMap
    let cell: CGFloat
    private let waterNode: SKSpriteNode
    private let frameNode: SKShapeNode
    private let dimNode: SKShapeNode
    private let landLayer = SKNode()
    private let shipLayer = SKNode()
    private let markLayer = SKNode()
    private let hoverNode: SKShapeNode
    private var shipNodes: [ShipKind: SKSpriteNode] = [:]
    private var fireNodes: [Coord: SKNode] = [:]

    var boardSize: CGFloat { CGFloat(map.size) * cell }
    var fullSize: CGFloat { CGFloat(map.size + 2) * cell }

    init(map: SeaMap, cell: CGFloat) {
        self.map = map
        self.cell = cell
        let full = CGFloat(map.size + 2) * cell
        waterNode = SKSpriteNode(color: .blue, size: CGSize(width: full, height: full))
        frameNode = SKShapeNode(rectOf: CGSize(width: full, height: full), cornerRadius: 10)
        dimNode = SKShapeNode(rectOf: CGSize(width: full, height: full), cornerRadius: 10)
        hoverNode = SKShapeNode(rectOf: CGSize(width: cell - 4, height: cell - 4), cornerRadius: 6)
        super.init()

        waterNode.shader = BoardNode.waterShader(scale: Float(map.size + 2))
        waterNode.zPosition = 0
        addChild(waterNode)

        addChild(makeGrid())
        landLayer.zPosition = 3
        shipLayer.zPosition = 4
        markLayer.zPosition = 5
        addChild(landLayer)
        addChild(shipLayer)
        addChild(markLayer)

        hoverNode.strokeColor = SKColor(white: 1, alpha: 0.9)
        hoverNode.fillColor = SKColor(white: 1, alpha: 0.08)
        hoverNode.lineWidth = 3
        hoverNode.zPosition = 7
        hoverNode.isHidden = true
        addChild(hoverNode)

        dimNode.fillColor = SKColor(red: 0.98, green: 0.97, blue: 0.95, alpha: 0.38)
        dimNode.strokeColor = .clear
        dimNode.zPosition = 8
        dimNode.alpha = 0
        addChild(dimNode)

        frameNode.strokeColor = SKColor(white: 1, alpha: 0.15)
        frameNode.lineWidth = 2
        frameNode.zPosition = 9
        addChild(frameNode)

        drawLand()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func point(for c: Coord) -> CGPoint {
        let half = CGFloat(map.size) / 2
        return CGPoint(x: (CGFloat(c.col) + 0.5 - half) * cell, y: (half - CGFloat(c.row) - 0.5) * cell)
    }

    func rawCoord(at p: CGPoint) -> Coord {
        let half = CGFloat(map.size) / 2
        return Coord(Int(floor(half - p.y / cell)), Int(floor(p.x / cell + half)))
    }

    func coord(at p: CGPoint) -> Coord? {
        let c = rawCoord(at: p)
        return map.contains(c) ? c : nil
    }

    func setActive(_ active: Bool, highlight: Bool, color: SKColor) {
        dimNode.removeAllActions()
        dimNode.run(.fadeAlpha(to: active ? 0 : 1, duration: 0.3))
        frameNode.strokeColor = highlight ? color : SKColor(white: 1, alpha: 0.18)
        frameNode.lineWidth = highlight ? 5 : 2
    }

    func setDimColor(_ color: SKColor) {
        dimNode.fillColor = color
    }

    func setHover(_ c: Coord?) {
        guard let c else {
            hoverNode.isHidden = true
            return
        }
        hoverNode.isHidden = false
        hoverNode.position = point(for: c)
    }

    private func node(for kind: ShipKind) -> SKSpriteNode {
        if let existing = shipNodes[kind] { return existing }
        let n = SKSpriteNode(texture: nil)
        n.color = SKColor(red: 0.95, green: 0.2, blue: 0.2, alpha: 1)
        shipLayer.addChild(n)
        shipNodes[kind] = n
        return n
    }

    private func layout(_ node: SKSpriteNode, for ship: Ship) {
        node.size = CGSize(width: cell, height: cell * CGFloat(ship.length))
        node.zRotation = ship.orientation == .horizontal ? .pi / 2 : 0
        let cells = ship.cells
        let a = point(for: cells.first!)
        let b = point(for: cells.last!)
        node.position = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
    }

    func show(_ ship: Ship, state: Int, alpha: CGFloat = 1) {
        let n = node(for: ship.kind)
        n.isHidden = false
        n.texture = Assets.texture(ShipArt.name(for: ship.kind, state: state))
        n.colorBlendFactor = 0
        n.alpha = alpha
        layout(n, for: ship)
    }

    func preview(_ ship: Ship, valid: Bool) {
        let n = node(for: ship.kind)
        n.colorBlendFactor = valid ? 0 : 0.55
        n.alpha = valid ? 1 : 0.85
        layout(n, for: ship)
    }

    func lift(_ kind: ShipKind, _ lifted: Bool) {
        guard let n = shipNodes[kind] else { return }
        n.zPosition = lifted ? 10 : 0
        n.run(.scale(to: lifted ? 1.06 : 1, duration: 0.1))
    }

    func wiggle(_ kind: ShipKind) {
        guard let n = shipNodes[kind] else { return }
        let r = n.zRotation
        n.run(.sequence([
            .rotate(toAngle: r + 0.08, duration: 0.05),
            .rotate(toAngle: r - 0.08, duration: 0.08),
            .rotate(toAngle: r, duration: 0.05)
        ]))
    }

    func addMark(_ mark: CellMark, at c: Coord, animated: Bool) {
        let p = point(for: c)
        switch mark {
        case .miss, .revealed:
            let shadeAlpha: CGFloat = mark == .miss ? 0.45 : 0.3
            let shade = SKSpriteNode(color: SKColor(red: 0.05, green: 0.18, blue: 0.32, alpha: 1), size: CGSize(width: cell, height: cell))
            shade.position = p
            shade.alpha = shadeAlpha
            markLayer.addChild(shade)
            if animated {
                shade.alpha = 0
                shade.run(.fadeAlpha(to: shadeAlpha, duration: 0.3))
            }
            guard mark == .miss else { return }
            let ringDiameter = cell * 0.32 + 3
            let ring = SKSpriteNode(texture: FXTextures.missRing, size: CGSize(width: ringDiameter, height: ringDiameter))
            ring.color = SKColor(red: 0.86, green: 0.94, blue: 1, alpha: 1)
            ring.colorBlendFactor = 1
            ring.alpha = 0.95
            ring.position = p
            markLayer.addChild(ring)
            if animated {
                ring.setScale(0.2)
                ring.run(.scale(to: 1, duration: 0.25))
                let splashDiameter = cell * 0.4 + 2
                let splash = SKSpriteNode(texture: FXTextures.splashRing, size: CGSize(width: splashDiameter, height: splashDiameter))
                splash.alpha = 0.8
                splash.position = p
                splash.zPosition = 2
                markLayer.addChild(splash)
                splash.run(.sequence([
                    .group([.scale(to: 2.4, duration: 0.5), .fadeOut(withDuration: 0.5)]),
                    .removeFromParent()
                ]))
            }
        case .hit:
            let fire = SKSpriteNode(texture: Assets.texture("FX/fire1"))
            fire.size = CGSize(width: cell * 0.34, height: cell * 0.72)
            fire.anchorPoint = CGPoint(x: 0.5, y: 0.2)
            fire.position = CGPoint(x: p.x, y: p.y - cell * 0.12)
            fire.zPosition = 2
            markLayer.addChild(fire)
            fireNodes[c] = fire
            fire.run(.repeatForever(.animate(
                with: [Assets.texture("FX/fire1"), Assets.texture("FX/fire2")],
                timePerFrame: 0.14, resize: false, restore: false
            )))
            if animated {
                explode(at: p)
            }
        }
    }

    private func explode(at p: CGPoint) {
        let boom = SKSpriteNode(texture: Assets.texture("FX/explosion3"))
        boom.size = CGSize(width: cell * 1.2, height: cell * 1.2)
        boom.position = p
        boom.zPosition = 3
        markLayer.addChild(boom)
        let frames = ["FX/explosion3", "FX/explosion2", "FX/explosion1"].map(Assets.texture)
        boom.run(.sequence([
            .animate(with: frames, timePerFrame: 0.07, resize: false, restore: false),
            .group([.fadeOut(withDuration: 0.25), .scale(to: 1.3, duration: 0.25)]),
            .removeFromParent()
        ]))
    }

    func sink(_ ship: Ship, revealShip: Bool) {
        for c in ship.cells {
            if let fire = fireNodes.removeValue(forKey: c) {
                fire.run(.sequence([.group([.fadeOut(withDuration: 0.4), .scale(to: 0.3, duration: 0.4)]), .removeFromParent()]))
            }
            let emberSize = cell * 0.14 + 8
            let ember = SKSpriteNode(texture: FXTextures.glow, size: CGSize(width: emberSize, height: emberSize))
            ember.color = SKColor(red: 1, green: 0.45, blue: 0.15, alpha: 1)
            ember.colorBlendFactor = 1
            ember.alpha = 0.85
            ember.position = point(for: c)
            ember.zPosition = 2
            markLayer.addChild(ember)
            ember.run(.repeatForever(.sequence([
                .fadeAlpha(to: 0.35, duration: Double.random(in: 0.4...0.8)),
                .fadeAlpha(to: 0.9, duration: Double.random(in: 0.4...0.8))
            ])))
        }
        if revealShip {
            show(ship, state: 3)
        }
        let cells = ship.cells
        let a = point(for: cells.first!)
        let b = point(for: cells.last!)
        let smoke = SKNode()
        smoke.position = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        smoke.zPosition = 6
        markLayer.addChild(smoke)
        let spread = (ship.orientation == .horizontal ? abs(b.x - a.x) : abs(b.y - a.y)) / 2
        let horizontal = ship.orientation == .horizontal
        let puff = SKAction.run { [weak smoke] in
            guard let smoke else { return }
            let c = SKSpriteNode(texture: FXTextures.disc, size: CGSize(width: 10, height: 10))
            c.color = SKColor(white: 0.22, alpha: 1)
            c.colorBlendFactor = 1
            c.alpha = 0.45
            let offset = CGFloat.random(in: -spread...spread)
            c.position = horizontal ? CGPoint(x: offset, y: 0) : CGPoint(x: 0, y: offset)
            smoke.addChild(c)
            c.run(.sequence([
                .group([
                    .moveBy(x: CGFloat.random(in: -6...6), y: 26, duration: 1.8),
                    .scale(to: 2.6, duration: 1.8),
                    .fadeOut(withDuration: 1.8)
                ]),
                .removeFromParent()
            ]))
        }
        smoke.run(.repeatForever(.sequence([puff, .wait(forDuration: 0.45)])))
    }

    private func makeGrid() -> SKNode {
        let path = CGMutablePath()
        let half = boardSize / 2
        for i in 0...map.size {
            let v = -half + CGFloat(i) * cell
            path.move(to: CGPoint(x: v, y: -half))
            path.addLine(to: CGPoint(x: v, y: half))
            path.move(to: CGPoint(x: -half, y: v))
            path.addLine(to: CGPoint(x: half, y: v))
        }
        let grid = SKShapeNode(path: path)
        grid.strokeColor = SKColor(white: 1, alpha: 0.12)
        grid.lineWidth = 1
        grid.zPosition = 2
        return grid
    }

    private func drawLand() {
        let pattern = [[1, 2, 3], [17, 68, 19], [33, 34, 35]]
        for island in map.islands {
            for r in 0..<island.rows {
                for c in 0..<island.cols {
                    let tr = r == 0 ? 0 : (r == island.rows - 1 ? 2 : 1)
                    let tc = c == 0 ? 0 : (c == island.cols - 1 ? 2 : 1)
                    addTile(pattern[tr][tc], at: Coord(island.origin.row + r, island.origin.col + c))
                }
            }
            let deco = [70, 71, 72, 49, 51][abs(island.origin.row * 7 + island.origin.col * 3) % 5]
            let spot = Coord(island.origin.row + island.rows / 2, island.origin.col + island.cols / 2)
            addTile(deco, at: spot, scale: 0.8)
        }
        for rock in map.rocks {
            addTile(50, at: rock, scale: 0.9)
        }
    }

    private func addTile(_ index: Int, at c: Coord, scale: CGFloat = 1) {
        let node = SKSpriteNode(texture: Assets.tile(index))
        node.size = CGSize(width: cell * scale, height: cell * scale)
        node.position = point(for: c)
        landLayer.addChild(node)
    }

    private static func waterShader(scale: Float) -> SKShader {
        let source = """
        void main() {
            vec2 uv = v_tex_coord * u_scale;
            float t = u_time;
            float w1 = sin(uv.x * 1.3 + uv.y * 0.4 + t * 0.8);
            float w2 = sin(uv.x * 0.7 - uv.y * 1.1 - t * 0.6);
            float w3 = sin(uv.x * 2.3 + uv.y * 1.9 + t * 1.1);
            float w = (w1 + w2) * 0.35 + w3 * 0.15;
            vec3 deep = vec3(0.13, 0.42, 0.68);
            vec3 light = vec3(0.17, 0.49, 0.75);
            vec3 col = mix(deep, light, w * 0.5 + 0.5);
            float ripple = smoothstep(0.86, 0.99, sin(uv.y * 3.2 + sin(uv.x * 1.6 + t * 0.9) * 0.9 + t * 0.4));
            col += vec3(0.06, 0.08, 0.09) * ripple * 0.6;
            gl_FragColor = vec4(col, 1.0);
        }
        """
        let shader = SKShader(source: source)
        shader.uniforms = [SKUniform(name: "u_scale", float: scale)]
        return shader
    }
}

enum FXTextures {
    static let glow = make { ctx, size in
        let colors = [
            CGColor(red: 1, green: 1, blue: 1, alpha: 1),
            CGColor(red: 1, green: 1, blue: 1, alpha: 1),
            CGColor(red: 1, green: 1, blue: 1, alpha: 0.35),
            CGColor(red: 1, green: 1, blue: 1, alpha: 0)
        ] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.38, 0.55, 1]) else { return }
        let center = CGPoint(x: size / 2, y: size / 2)
        ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: size / 2, options: [])
    }

    static let disc = make { ctx, size in
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: 1, y: 1, width: size - 2, height: size - 2))
    }

    static let missRing = ring(radius: 6.4, lineWidth: 3)
    static let splashRing = ring(radius: 8, lineWidth: 2)

    private static func ring(radius: CGFloat, lineWidth: CGFloat) -> SKTexture {
        make { ctx, size in
            let scale = size / (radius * 2 + lineWidth)
            let width = lineWidth * scale
            ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
            ctx.setLineWidth(width)
            ctx.strokeEllipse(in: CGRect(x: width / 2, y: width / 2, width: size - width, height: size - width))
        }
    }

    private static func make(size: Int = 96, draw: (CGContext, CGFloat) -> Void) -> SKTexture {
        guard let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return SKTexture() }
        ctx.setShouldAntialias(true)
        draw(ctx, CGFloat(size))
        guard let image = ctx.makeImage() else { return SKTexture() }
        return SKTexture(cgImage: image)
    }
}
