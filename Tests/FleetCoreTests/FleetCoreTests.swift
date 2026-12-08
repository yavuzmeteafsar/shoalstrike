import XCTest
@testable import FleetCore

final class FleetCoreTests: XCTestCase {
    func testShipCells() {
        let ship = Ship(kind: .cruiser, origin: Coord(2, 3), orientation: .vertical)
        XCTAssertEqual(ship.cells, [Coord(2, 3), Coord(3, 3), Coord(4, 3)])
    }

    func testShipsCannotTouch() {
        let map = SeaMap(size: 10, islands: [], rocks: [])
        let a = Ship(kind: .destroyer, origin: Coord(0, 0), orientation: .horizontal)
        let diagonal = Ship(kind: .cruiser, origin: Coord(1, 2), orientation: .horizontal)
        let apart = Ship(kind: .cruiser, origin: Coord(2, 0), orientation: .horizontal)
        XCTAssertFalse(FleetRules.canPlace(diagonal, on: map, with: [a]))
        XCTAssertTrue(FleetRules.canPlace(apart, on: map, with: [a]))
    }

    func testShipsCannotSitOnLand() {
        let map = SeaMap(size: 10, islands: [Island(origin: Coord(4, 4), rows: 2, cols: 2)], rocks: [])
        let ship = Ship(kind: .battleship, origin: Coord(5, 2), orientation: .horizontal)
        XCTAssertFalse(FleetRules.canPlace(ship, on: map, with: []))
    }

    func testSinkingRevealsNeighbors() {
        let map = SeaMap(size: 10, islands: [], rocks: [])
        let ship = Ship(kind: .destroyer, origin: Coord(0, 0), orientation: .horizontal)
        var board = Board(map: map, ships: [ship])
        let first = board.fire(at: Coord(0, 0))
        XCTAssertEqual(first, .hit(.destroyer))
        let second = board.fire(at: Coord(0, 1))
        guard case let .sunk(kind, revealed) = second else {
            return XCTFail("expected sunk")
        }
        XCTAssertEqual(kind, .destroyer)
        XCTAssertEqual(Set(revealed), [Coord(0, 2), Coord(1, 0), Coord(1, 1), Coord(1, 2)])
        let repeatShot = board.fire(at: Coord(1, 1))
        XCTAssertEqual(repeatShot, .invalid)
        XCTAssertTrue(board.allSunk)
    }

    func testGeneratedMapsAlwaysFitFleet() {
        for seed in 0..<200 {
            var rng = SeededRandom(seed: UInt64(seed))
            let map = MapGenerator.make(using: &rng)
            let fleet = FleetPlacer.random(on: map, using: &rng)
            XCTAssertNotNil(fleet, "seed \(seed)")
            XCTAssertEqual(fleet?.count, 5)
        }
    }

    func testBotsFinishGames() {
        for difficulty in Difficulty.allCases {
            var total = 0
            for seed in 0..<40 {
                var rng = SeededRandom(seed: UInt64(seed) &* 7919)
                let map = MapGenerator.make(using: &rng)
                var board = Board(map: map, ships: FleetPlacer.random(on: map, using: &rng)!)
                let bot = Bot(difficulty: difficulty)
                var shots = 0
                while !board.allSunk {
                    let target = bot.chooseTarget(on: board.shotView, using: &rng)!
                    let outcome = board.fire(at: target)
                    XCTAssertNotEqual(outcome, .invalid)
                    shots += 1
                    XCTAssertLessThanOrEqual(shots, 100)
                }
                total += shots
            }
            print("\(difficulty): average \(Double(total) / 40) shots")
        }
    }
}
