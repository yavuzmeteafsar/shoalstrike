import Foundation

public enum CellMark: String, Codable, Sendable, Equatable {
    case miss
    case hit
    case revealed
}

public enum ShotOutcome: Equatable, Sendable {
    case invalid
    case miss
    case hit(ShipKind)
    case sunk(ShipKind, revealed: [Coord])
}

public struct ShotView: Sendable {
    public let map: SeaMap
    public let marks: [Coord: CellMark]
    public let openHits: Set<Coord>
    public let sunkCells: Set<Coord>
    public let remainingLengths: [Int]

    public func canFire(at c: Coord) -> Bool {
        map.isWater(c) && marks[c] == nil
    }

    public var candidates: [Coord] {
        map.waterCells.filter { marks[$0] == nil }
    }
}

public struct Board: Sendable {
    public let map: SeaMap
    public private(set) var ships: [Ship]
    public private(set) var marks: [Coord: CellMark] = [:]
    public private(set) var shotsFired = 0

    public init(map: SeaMap, ships: [Ship]) {
        self.map = map
        self.ships = ships
    }

    public func ship(at c: Coord) -> Ship? {
        ships.first { $0.cells.contains(c) }
    }

    public func isSunk(_ ship: Ship) -> Bool {
        ship.cells.allSatisfy { marks[$0] == .hit }
    }

    public var sunkShips: [Ship] {
        ships.filter(isSunk)
    }

    public var allSunk: Bool {
        !ships.isEmpty && ships.allSatisfy(isSunk)
    }

    public func canFire(at c: Coord) -> Bool {
        map.isWater(c) && marks[c] == nil
    }

    @discardableResult
    public mutating func fire(at c: Coord) -> ShotOutcome {
        guard canFire(at: c) else { return .invalid }
        shotsFired += 1
        guard let target = ship(at: c) else {
            marks[c] = .miss
            return .miss
        }
        marks[c] = .hit
        guard isSunk(target) else { return .hit(target.kind) }
        var revealed: [Coord] = []
        for n in Set(target.cells.flatMap(\.allNeighbors)) where map.isWater(n) && marks[n] == nil {
            marks[n] = .revealed
            revealed.append(n)
        }
        return .sunk(target.kind, revealed: revealed.sorted())
    }

    public var shotView: ShotView {
        let sunk = sunkShips
        let sunkCells = Set(sunk.flatMap(\.cells))
        let hits = Set(marks.filter { $0.value == .hit }.map(\.key))
        let sunkKinds = Set(sunk.map(\.kind))
        let remaining = ships.filter { !sunkKinds.contains($0.kind) }.map(\.length)
        return ShotView(
            map: map,
            marks: marks,
            openHits: hits.subtracting(sunkCells),
            sunkCells: sunkCells,
            remainingLengths: remaining
        )
    }
}
