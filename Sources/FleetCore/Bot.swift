import Foundation

public enum Difficulty: String, CaseIterable, Codable, Sendable {
    case easy
    case normal
    case hard
}

public struct Bot: Sendable {
    public let difficulty: Difficulty

    public init(difficulty: Difficulty) {
        self.difficulty = difficulty
    }

    public func chooseTarget<R: RandomNumberGenerator>(on view: ShotView, using rng: inout R) -> Coord? {
        let candidates = view.candidates
        guard !candidates.isEmpty else { return nil }
        switch difficulty {
        case .easy:
            if !view.openHits.isEmpty, Bool.random(using: &rng),
               let pick = targetCells(view).randomElement(using: &rng) {
                return pick
            }
            return candidates.randomElement(using: &rng)
        case .normal:
            if let pick = targetCells(view).randomElement(using: &rng) {
                return pick
            }
            let parity = candidates.filter { ($0.row + $0.col) % 2 == 0 }
            return (parity.isEmpty ? candidates : parity).randomElement(using: &rng)
        case .hard:
            return densityPick(view, using: &rng) ?? candidates.randomElement(using: &rng)
        }
    }

    func targetCells(_ view: ShotView) -> [Coord] {
        let hits = view.openHits
        guard !hits.isEmpty else { return [] }
        let rows = Set(hits.map(\.row))
        let cols = Set(hits.map(\.col))
        if hits.count >= 2 && (rows.count == 1 || cols.count == 1) {
            let sorted = hits.sorted()
            let first = sorted.first!
            let last = sorted.last!
            let ends: [Coord] = rows.count == 1
                ? [Coord(first.row, first.col - 1), Coord(last.row, last.col + 1)]
                : [Coord(first.row - 1, first.col), Coord(last.row + 1, last.col)]
            let open = ends.filter(view.canFire)
            if !open.isEmpty { return open }
        }
        return Array(Set(hits.flatMap(\.orthogonalNeighbors).filter(view.canFire)))
    }

    func densityPick<R: RandomNumberGenerator>(_ view: ShotView, using rng: inout R) -> Coord? {
        var score: [Coord: Double] = [:]
        let size = view.map.size
        let hunting = view.openHits.isEmpty
        for length in view.remainingLengths {
            for r in 0..<size {
                for c in 0..<size {
                    for o in Orientation.allCases {
                        let cells = (0..<length).map { i in
                            o == .horizontal ? Coord(r, c + i) : Coord(r + i, c)
                        }
                        guard cells.allSatisfy({ view.map.isWater($0) }) else { continue }
                        guard cells.allSatisfy({ view.marks[$0] == nil || view.openHits.contains($0) }) else { continue }
                        let covered = cells.filter { view.openHits.contains($0) }.count
                        if !hunting && covered == 0 { continue }
                        let weight = hunting ? 1.0 : Double(covered * covered) * 10.0
                        for cell in cells where view.marks[cell] == nil {
                            score[cell, default: 0] += weight
                        }
                    }
                }
            }
        }
        guard let best = score.values.max() else { return nil }
        let top = score.filter { $0.value >= best - 0.0001 }.map(\.key)
        return top.randomElement(using: &rng)
    }
}
