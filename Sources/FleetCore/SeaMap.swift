import Foundation

public struct Island: Hashable, Codable, Sendable {
    public let origin: Coord
    public let rows: Int
    public let cols: Int

    public init(origin: Coord, rows: Int, cols: Int) {
        self.origin = origin
        self.rows = rows
        self.cols = cols
    }

    public var cells: [Coord] {
        var out: [Coord] = []
        for r in 0..<rows {
            for c in 0..<cols {
                out.append(Coord(origin.row + r, origin.col + c))
            }
        }
        return out
    }
}

public struct SeaMap: Codable, Sendable {
    public let size: Int
    public let islands: [Island]
    public let rocks: Set<Coord>
    public let land: Set<Coord>

    public init(size: Int, islands: [Island], rocks: Set<Coord>) {
        self.size = size
        self.islands = islands
        self.rocks = rocks
        self.land = Set(islands.flatMap(\.cells)).union(rocks)
    }

    public func contains(_ c: Coord) -> Bool {
        c.row >= 0 && c.col >= 0 && c.row < size && c.col < size
    }

    public func isWater(_ c: Coord) -> Bool {
        contains(c) && !land.contains(c)
    }

    public var waterCells: [Coord] {
        var out: [Coord] = []
        for r in 0..<size {
            for c in 0..<size where !land.contains(Coord(r, c)) {
                out.append(Coord(r, c))
            }
        }
        return out
    }
}

public enum MapGenerator {
    public static func make<R: RandomNumberGenerator>(size: Int = 10, using rng: inout R) -> SeaMap {
        for _ in 0..<200 {
            var islands: [Island] = []
            var land = Set<Coord>()
            let islandCount = Int.random(in: 1...3, using: &rng)
            var attempts = 0
            while islands.count < islandCount && attempts < 100 {
                attempts += 1
                let rows = Int.random(in: 2...3, using: &rng)
                let cols = Int.random(in: 2...3, using: &rng)
                let origin = Coord(
                    Int.random(in: 0...(size - rows), using: &rng),
                    Int.random(in: 0...(size - cols), using: &rng)
                )
                let island = Island(origin: origin, rows: rows, cols: cols)
                let halo = Set(island.cells.flatMap { [$0] + $0.allNeighbors })
                guard halo.isDisjoint(with: land) else { continue }
                islands.append(island)
                land.formUnion(island.cells)
            }

            var rocks = Set<Coord>()
            let rockCount = Int.random(in: 0...2, using: &rng)
            attempts = 0
            while rocks.count < rockCount && attempts < 100 {
                attempts += 1
                let c = Coord(Int.random(in: 0..<size, using: &rng), Int.random(in: 0..<size, using: &rng))
                let halo = Set([c] + c.allNeighbors)
                guard halo.isDisjoint(with: land) else { continue }
                rocks.insert(c)
                land.insert(c)
            }

            let map = SeaMap(size: size, islands: islands, rocks: rocks)
            if FleetPlacer.random(on: map, using: &rng) != nil {
                return map
            }
        }
        return SeaMap(size: size, islands: [], rocks: [])
    }
}
