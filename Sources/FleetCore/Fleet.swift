import Foundation

public enum FleetRules {
    public static let standardFleet: [ShipKind] = ShipKind.allCases

    public static func canPlace(_ ship: Ship, on map: SeaMap, with others: [Ship]) -> Bool {
        let cells = ship.cells
        guard cells.allSatisfy({ map.isWater($0) }) else { return false }
        let blocked = Set(
            others
                .filter { $0.kind != ship.kind }
                .flatMap { other in other.cells.flatMap { [$0] + $0.allNeighbors } }
        )
        return blocked.isDisjoint(with: cells)
    }

    public static func validPlacements(for kind: ShipKind, on map: SeaMap, with others: [Ship]) -> [Ship] {
        var out: [Ship] = []
        for r in 0..<map.size {
            for c in 0..<map.size {
                for o in Orientation.allCases {
                    let ship = Ship(kind: kind, origin: Coord(r, c), orientation: o)
                    if canPlace(ship, on: map, with: others) {
                        out.append(ship)
                    }
                }
            }
        }
        return out
    }
}

public enum FleetPlacer {
    public static func random<R: RandomNumberGenerator>(
        on map: SeaMap,
        kinds: [ShipKind] = FleetRules.standardFleet,
        using rng: inout R
    ) -> [Ship]? {
        let ordered = kinds.sorted { $0.length > $1.length }
        for _ in 0..<100 {
            var placed: [Ship] = []
            var failed = false
            for kind in ordered {
                let options = FleetRules.validPlacements(for: kind, on: map, with: placed)
                guard let pick = options.randomElement(using: &rng) else {
                    failed = true
                    break
                }
                placed.append(pick)
            }
            if !failed {
                return placed
            }
        }
        return nil
    }
}
