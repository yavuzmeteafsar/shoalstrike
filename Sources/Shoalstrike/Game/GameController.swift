import SwiftUI
import SpriteKit
import Observation
#if canImport(FleetCore)
import FleetCore
#endif

@MainActor
@Observable
final class GameController {
    enum Screen {
        case home
        case game
    }

    enum Phase {
        case placement
        case playerTurn
        case botTurn
        case resolving
        case handoff
        case finished
    }

    struct Handoff: Equatable {
        let player: Int
        let placing: Bool
    }

    enum ToastKind: Equatable {
        case hit
        case miss
        case sunk(ShipKind)
    }

    struct Toast: Identifiable, Equatable {
        let id = UUID()
        let kind: ToastKind
        let onEnemyBoard: Bool
    }

    struct MatchResult: Equatable {
        let won: Bool
        let shots: Int
        let accuracy: Int
        let shipsLost: Int
        let newRecord: Bool
        var winner: Int? = nil
    }

    private struct DragState {
        let kind: ShipKind
        let original: Ship
        let grabIndex: Int
        let start: CGPoint
        var moved: Bool
        var current: Ship
    }

    var screen: Screen = .home
    private(set) var phase: Phase = .placement
    private(set) var turnOwnerIsPlayer = true
    private(set) var playerSunk: Set<ShipKind> = []
    private(set) var enemySunk: Set<ShipKind> = []
    private(set) var toast: Toast?
    private(set) var result: MatchResult?
    private(set) var defeated = false
    var reviewingBoard = false
    private(set) var draggingKind: ShipKind?
    private(set) var playerShake = 0
    private(set) var enemyShake = 0
    private(set) var shotsFired = 0
    private(set) var hits = 0
    private(set) var isDuo = false
    private(set) var current = 0
    private(set) var handoff: Handoff?
    private(set) var handoffReady = false
    private(set) var reviewPending = false

    @ObservationIgnored private let shotFlight = 0.42
    @ObservationIgnored private let duoCardDelay = 1.5
    @ObservationIgnored let settings: AppSettings
    @ObservationIgnored let playerScene = BoardScene(role: .player)
    @ObservationIgnored let enemyScene = BoardScene(role: .enemy)
    @ObservationIgnored private var rng = SystemRandomNumberGenerator()
    @ObservationIgnored private var map = SeaMap(size: 10, islands: [], rocks: [])
    @ObservationIgnored private var playerShips: [Ship] = []
    @ObservationIgnored private var playerBoard = Board(map: SeaMap(size: 10, islands: [], rocks: []), ships: [])
    @ObservationIgnored private var enemyBoard = Board(map: SeaMap(size: 10, islands: [], rocks: []), ships: [])
    @ObservationIgnored private var bot = Bot(difficulty: .normal)
    @ObservationIgnored private var matchID = 0
    @ObservationIgnored private var drag: DragState?
    @ObservationIgnored private var firstFleet: [Ship] = []
    @ObservationIgnored private var tallies: [Int: (shots: Int, hits: Int)] = [:]
    @ObservationIgnored private var matchDifficulty: Difficulty = .normal

    init(settings: AppSettings) {
        self.settings = settings
        playerScene.controller = self
        enemyScene.controller = self
        newMatch()
    }

    var isPlacement: Bool { phase == .placement }
    var isPlayerTurn: Bool { phase == .playerTurn || (phase == .resolving && turnOwnerIsPlayer) }
    var isBotTurn: Bool { phase == .botTurn || (phase == .resolving && !turnOwnerIsPlayer) }

    func ownName(_ t: Strings) -> String {
        isDuo ? t.player(current) : t.you
    }

    func foeName(_ t: Strings) -> String {
        isDuo ? t.player(1 - current) : t.enemy
    }

    func placeStatus(_ t: Strings) -> String {
        isDuo ? t.statusPlacing(t.player(current)) : t.statusPlace
    }

    func turnStatus(_ t: Strings) -> String {
        isDuo ? t.statusTurnOf(t.player(current)) : t.statusYourTurn
    }

    func deployTitle(_ t: Strings) -> String {
        isDuo ? t.deployTitleFor(t.player(current)) : t.deployTitle
    }

    func consumeReviewRequest() {
        reviewPending = false
    }

    func applyScheme(_ scheme: ColorScheme) {
        let p = Palette.resolve(scheme)
        let dim = p.isDark
            ? SKColor(red: 0.04, green: 0.31, blue: 0.32, alpha: 0.45)
            : SKColor(red: 0.98, green: 0.97, blue: 0.95, alpha: 0.42)
        for scene in [playerScene, enemyScene] {
            scene.highlightColor = p.skAccent
            scene.dimColor = dim
        }
        refreshActiveBoards()
    }

    func play() {
        newMatch()
        screen = .game
        refreshActiveBoards()
    }

    func goHome() {
        newMatch()
        screen = .home
    }

    func newMatch() {
        matchID += 1
        drag = nil
        draggingKind = nil
        toast = nil
        result = nil
        defeated = false
        reviewingBoard = false
        reviewPending = false
        isDuo = settings.mode == .duo
        current = 0
        handoff = nil
        handoffReady = false
        firstFleet = []
        tallies = [:]
        playerSunk = []
        enemySunk = []
        shotsFired = 0
        hits = 0
        turnOwnerIsPlayer = true
        phase = .placement
        map = MapGenerator.make(using: &rng)
        playerShips = FleetPlacer.random(on: map, using: &rng) ?? []
        playerBoard = Board(map: map, ships: playerShips)
        enemyBoard = Board(map: map, ships: FleetPlacer.random(on: map, using: &rng) ?? [])
        playerScene.load(map: map)
        enemyScene.load(map: map)
        for ship in playerShips {
            playerScene.board?.show(ship, state: 0)
        }
        refreshActiveBoards()
    }

    func shuffle() {
        guard phase == .placement, screen == .game,
              let fleet = FleetPlacer.random(on: map, using: &rng) else { return }
        playerShips = fleet
        for ship in fleet {
            playerScene.board?.show(ship, state: 0)
        }
        SoundPlayer.shared.play(.rotate)
    }

    func ready() {
        guard phase == .placement else { return }
        SoundPlayer.shared.play(.ready)
        if isDuo {
            readyDuo()
            return
        }
        playerBoard = Board(map: map, ships: playerShips)
        matchDifficulty = settings.difficulty
        bot = Bot(difficulty: matchDifficulty)
        startPlayerTurn()
    }

    private func readyDuo() {
        if current == 0 {
            firstFleet = playerShips
            beginHandoff(to: 1, placing: true) { [weak self] in
                guard let self else { return }
                self.current = 1
                self.playerShips = FleetPlacer.random(on: self.map, using: &self.rng) ?? []
                self.playerScene.load(map: self.map)
                self.enemyScene.load(map: self.map)
                for ship in self.playerShips {
                    self.playerScene.board?.show(ship, state: 0)
                }
            }
        } else {
            let secondFleet = playerShips
            beginHandoff(to: 0, placing: false) { [weak self] in
                guard let self else { return }
                self.current = 0
                self.playerShips = self.firstFleet
                self.playerBoard = Board(map: self.map, ships: self.firstFleet)
                self.enemyBoard = Board(map: self.map, ships: secondFleet)
                self.rebuildScenes()
            }
        }
    }

    private func beginHandoff(to player: Int, placing: Bool, change: @escaping () -> Void) {
        phase = .handoff
        enemyScene.board?.setHover(nil)
        refreshActiveBoards()
        handoffReady = false
        withAnimation(.easeInOut(duration: 0.3)) {
            handoff = Handoff(player: player, placing: placing)
        }
        trace("handoff to \(player + 1)")
        after(0.4) { [weak self] in
            change()
            self?.handoffReady = true
            self?.trace("handoff ready")
        }
    }

    func dismissHandoff() {
        guard handoffReady, let h = handoff else { return }
        SoundPlayer.shared.play(.uiClick)
        withAnimation(.easeInOut(duration: 0.3)) {
            handoff = nil
        }
        handoffReady = false
        if h.placing {
            phase = .placement
            refreshActiveBoards()
        } else {
            startPlayerTurn()
        }
    }

    private func passTurn() {
        let next = 1 - current
        beginHandoff(to: next, placing: false) { [weak self] in
            guard let self else { return }
            self.tallies[self.current] = (self.shotsFired, self.hits)
            let ownBoard = self.playerBoard
            self.playerBoard = self.enemyBoard
            self.enemyBoard = ownBoard
            let ownSunk = self.playerSunk
            self.playerSunk = self.enemySunk
            self.enemySunk = ownSunk
            self.current = next
            let tally = self.tallies[next] ?? (0, 0)
            self.shotsFired = tally.shots
            self.hits = tally.hits
            self.playerShips = self.playerBoard.ships
            self.rebuildScenes()
        }
    }

    private func rebuildScenes() {
        playerScene.load(map: map)
        enemyScene.load(map: map)
        if let own = playerScene.board {
            for (c, mark) in playerBoard.marks {
                own.addMark(mark, at: c, animated: false)
            }
            for ship in playerBoard.ships {
                if playerBoard.isSunk(ship) {
                    own.sink(ship, revealShip: true)
                } else {
                    own.show(ship, state: damageState(of: ship, on: playerBoard))
                }
            }
        }
        if let foe = enemyScene.board {
            for (c, mark) in enemyBoard.marks {
                foe.addMark(mark, at: c, animated: false)
            }
            for ship in enemyBoard.ships where enemyBoard.isSunk(ship) {
                foe.sink(ship, revealShip: true)
            }
        }
        refreshActiveBoards()
    }

    private func refreshActiveBoards() {
        switch phase {
        case .placement:
            playerScene.setActive(true, highlight: true)
            enemyScene.setActive(true, highlight: false)
        case .playerTurn, .botTurn, .resolving:
            playerScene.setActive(!turnOwnerIsPlayer, highlight: !turnOwnerIsPlayer)
            enemyScene.setActive(turnOwnerIsPlayer, highlight: turnOwnerIsPlayer)
        case .handoff:
            playerScene.setActive(false, highlight: false)
            enemyScene.setActive(false, highlight: false)
        case .finished:
            playerScene.setActive(true, highlight: false)
            enemyScene.setActive(true, highlight: false)
        }
    }

    func trace(_ message: @autoclosure () -> String) {
        #if DEBUG
        print("[turn] \(message())")
        #endif
    }

    private func after(_ seconds: Double, _ body: @escaping () -> Void) {
        let id = matchID
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard let self, self.matchID == id else { return }
            body()
        }
    }

    private func showToast(_ kind: ToastKind, onEnemyBoard: Bool) {
        let item = Toast(kind: kind, onEnemyBoard: onEnemyBoard)
        toast = item
        after(1.3) { [weak self] in
            if self?.toast?.id == item.id {
                self?.toast = nil
            }
        }
    }

    private func startPlayerTurn() {
        turnOwnerIsPlayer = true
        phase = .playerTurn
        refreshActiveBoards()
        trace("turn of \(current + 1)")
    }

    private func startBotTurn() {
        turnOwnerIsPlayer = false
        phase = .botTurn
        enemyScene.board?.setHover(nil)
        refreshActiveBoards()
        after(Double.random(in: 0.75...1.15)) { [weak self] in
            self?.botFire()
        }
    }

    func hover(_ role: BoardScene.Role, _ c: Coord?) {
        guard role == .enemy else { return }
        guard phase == .playerTurn, result == nil, let c, enemyBoard.canFire(at: c) else {
            enemyScene.board?.setHover(nil)
            return
        }
        enemyScene.board?.setHover(c)
    }

    func mouseDown(_ role: BoardScene.Role, raw: Coord, valid: Coord?, point: CGPoint) {
        switch (role, phase) {
        case (.enemy, .playerTurn):
            guard let c = valid else { return }
            playerFire(at: c)
        case (.player, .placement):
            guard let c = valid else { return }
            beginDrag(at: c, point: point)
        default:
            break
        }
    }

    func mouseDragged(_ role: BoardScene.Role, raw: Coord, point: CGPoint) {
        guard role == .player, phase == .placement else { return }
        updateDrag(raw: raw, point: point)
    }

    func mouseUp(_ role: BoardScene.Role) {
        guard role == .player else { return }
        endDrag()
    }

    private func playerFire(at c: Coord) {
        guard enemyBoard.canFire(at: c) else {
            SoundPlayer.shared.play(.invalid, volume: 0.6)
            return
        }
        phase = .resolving
        enemyScene.board?.setHover(nil)
        let outcome = enemyBoard.fire(at: c)
        shotsFired += 1
        SoundPlayer.shared.play(.fire, volume: 0.7)
        trace("shot \(c.row),\(c.col)")
        enemyScene.animateShot(at: c, duration: shotFlight)
        after(shotFlight) { [weak self] in
            self?.resolvePlayerShot(outcome, at: c)
        }
    }

    private func resolvePlayerShot(_ outcome: ShotOutcome, at c: Coord) {
        guard let board = enemyScene.board else { return }
        switch outcome {
        case .invalid:
            startPlayerTurn()
        case .miss:
            SoundPlayer.shared.play(.miss)
            board.addMark(.miss, at: c, animated: true)
            showToast(.miss, onEnemyBoard: true)
            trace("miss")
            after(isDuo ? duoCardDelay : 0.6) { [weak self] in
                guard let self else { return }
                self.isDuo ? self.passTurn() : self.startBotTurn()
            }
        case .hit:
            hits += 1
            SoundPlayer.shared.play(.hit)
            Haptics.play(.hit)
            board.addMark(.hit, at: c, animated: true)
            enemyShake += 1
            showToast(.hit, onEnemyBoard: true)
            after(0.45) { [weak self] in self?.startPlayerTurn() }
        case let .sunk(kind, revealed):
            hits += 1
            SoundPlayer.shared.play(.hit)
            Haptics.play(.sunk)
            board.addMark(.hit, at: c, animated: true)
            for r in revealed {
                board.addMark(.revealed, at: r, animated: true)
            }
            if let ship = enemyBoard.ships.first(where: { $0.kind == kind }) {
                board.sink(ship, revealShip: true)
            }
            enemyShake += 1
            enemySunk.insert(kind)
            showToast(.sunk(kind), onEnemyBoard: true)
            after(0.35) { SoundPlayer.shared.play(.sink, volume: 0.9) }
            after(1.2) { [weak self] in
                guard let self else { return }
                self.enemyBoard.allSunk ? self.finish(won: true) : self.startPlayerTurn()
            }
        }
    }

    private func botFire() {
        guard phase == .botTurn,
              let target = bot.chooseTarget(on: playerBoard.shotView, using: &rng) else { return }
        phase = .resolving
        let outcome = playerBoard.fire(at: target)
        SoundPlayer.shared.play(.fire, volume: 0.55)
        playerScene.animateShot(at: target, duration: shotFlight)
        after(shotFlight) { [weak self] in
            self?.resolveBotShot(outcome, at: target)
        }
    }

    private func damageState(of ship: Ship, on board: Board) -> Int {
        let count = ship.cells.filter { board.marks[$0] == .hit }.count
        if count == ship.length { return 3 }
        if count == 0 { return 0 }
        return count * 2 >= ship.length ? 2 : 1
    }

    private func resolveBotShot(_ outcome: ShotOutcome, at c: Coord) {
        guard let board = playerScene.board else { return }
        switch outcome {
        case .invalid:
            startPlayerTurn()
        case .miss:
            SoundPlayer.shared.play(.miss)
            board.addMark(.miss, at: c, animated: true)
            showToast(.miss, onEnemyBoard: false)
            after(0.6) { [weak self] in self?.startPlayerTurn() }
        case let .hit(kind):
            SoundPlayer.shared.play(.hit)
            Haptics.play(.damaged)
            board.addMark(.hit, at: c, animated: true)
            if let ship = playerBoard.ships.first(where: { $0.kind == kind }) {
                board.show(ship, state: damageState(of: ship, on: playerBoard))
            }
            playerShake += 1
            showToast(.hit, onEnemyBoard: false)
            after(0.6) { [weak self] in self?.startBotTurn() }
        case let .sunk(kind, revealed):
            SoundPlayer.shared.play(.hit)
            Haptics.play(.sunk)
            board.addMark(.hit, at: c, animated: true)
            for r in revealed {
                board.addMark(.revealed, at: r, animated: true)
            }
            if let ship = playerBoard.ships.first(where: { $0.kind == kind }) {
                board.sink(ship, revealShip: true)
            }
            playerShake += 1
            playerSunk.insert(kind)
            showToast(.sunk(kind), onEnemyBoard: false)
            after(0.35) { SoundPlayer.shared.play(.sink, volume: 0.9) }
            after(1.2) { [weak self] in
                guard let self else { return }
                self.playerBoard.allSunk ? self.finish(won: false) : self.startBotTurn()
            }
        }
    }

    private func finish(won: Bool, record: Bool = true) {
        phase = .finished
        defeated = !won
        enemyScene.board?.setHover(nil)
        refreshActiveBoards()
        let accuracy = shotsFired > 0 ? Int((Double(hits) / Double(shotsFired) * 100).rounded()) : 0
        let counts = record && !isDuo
        let newRecord = counts ? settings.recordResult(won: won, accuracy: accuracy, difficulty: matchDifficulty) : false
        if won {
            SoundPlayer.shared.play(.victory, volume: 0.9)
            Haptics.play(.victory)
            if counts && settings.claimReviewRequest() {
                reviewPending = true
            }
        } else {
            SoundPlayer.shared.play(.defeat, volume: 0.9)
            Haptics.play(.defeat)
            for ship in enemyBoard.ships where !enemyBoard.isSunk(ship) {
                enemyScene.board?.show(ship, state: damageState(of: ship, on: enemyBoard), alpha: 0.8)
            }
        }
        let summary = MatchResult(won: won, shots: shotsFired, accuracy: accuracy, shipsLost: playerSunk.count, newRecord: newRecord, winner: isDuo ? current : nil)
        after(won ? 1.1 : 1.8) { [weak self] in
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                self?.result = summary
            }
        }
    }

    #if DEBUG
    func debugEnd(won: Bool) {
        play()
        isDuo = false
        ready()
        shotsFired = 34
        hits = 15
        if won {
            for ship in enemyBoard.ships {
                enemyScene.board?.sink(ship, revealShip: true)
            }
            enemySunk = Set(enemyBoard.ships.map(\.kind))
        } else {
            for ship in playerShips {
                playerScene.board?.sink(ship, revealShip: true)
            }
            playerSunk = Set(playerShips.map(\.kind))
        }
        finish(won: won, record: false)
    }
    #endif

    private func beginDrag(at c: Coord, point: CGPoint) {
        guard let ship = playerShips.first(where: { $0.cells.contains(c) }),
              let index = ship.cells.firstIndex(of: c) else { return }
        drag = DragState(kind: ship.kind, original: ship, grabIndex: index, start: point, moved: false, current: ship)
        draggingKind = ship.kind
        playerScene.board?.lift(ship.kind, true)
    }

    private func updateDrag(raw c: Coord, point: CGPoint) {
        guard var d = drag, let board = playerScene.board else { return }
        if !d.moved && hypot(point.x - d.start.x, point.y - d.start.y) < 5 { return }
        d.moved = true
        let origin = d.original.orientation == .horizontal
            ? Coord(c.row, c.col - d.grabIndex)
            : Coord(c.row - d.grabIndex, c.col)
        let candidate = Ship(kind: d.kind, origin: origin, orientation: d.original.orientation)
        if candidate != d.current {
            d.current = candidate
            board.preview(candidate, valid: FleetRules.canPlace(candidate, on: map, with: playerShips))
        }
        drag = d
    }

    private func endDrag() {
        guard let d = drag, let board = playerScene.board else { return }
        drag = nil
        draggingKind = nil
        board.lift(d.kind, false)
        if d.moved {
            if FleetRules.canPlace(d.current, on: map, with: playerShips) {
                replace(d.current)
                SoundPlayer.shared.play(.place)
            } else {
                board.show(d.original, state: 0)
                board.wiggle(d.kind)
                SoundPlayer.shared.play(.invalid)
            }
            return
        }
        if let rotated = rotation(of: d.original, around: d.grabIndex) {
            replace(rotated)
            SoundPlayer.shared.play(.rotate)
        } else {
            board.show(d.original, state: 0)
            board.wiggle(d.kind)
            SoundPlayer.shared.play(.invalid)
        }
    }

    private func rotation(of ship: Ship, around index: Int) -> Ship? {
        let pivot = ship.cells[index]
        let orientation = ship.orientation.toggled
        for shift in 0..<ship.length {
            let offset = (index + shift) % ship.length
            let origin = orientation == .horizontal
                ? Coord(pivot.row, pivot.col - offset)
                : Coord(pivot.row - offset, pivot.col)
            let candidate = Ship(kind: ship.kind, origin: origin, orientation: orientation)
            if FleetRules.canPlace(candidate, on: map, with: playerShips) {
                return candidate
            }
        }
        return nil
    }

    private func replace(_ ship: Ship) {
        if let i = playerShips.firstIndex(where: { $0.kind == ship.kind }) {
            playerShips[i] = ship
        }
        playerScene.board?.show(ship, state: 0)
    }
}
