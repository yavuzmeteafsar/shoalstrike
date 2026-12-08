import Foundation

public struct Coord: Hashable, Codable, Sendable, Comparable {
    public let row: Int
    public let col: Int

    public init(_ row: Int, _ col: Int) {
        self.row = row
        self.col = col
    }

    public var orthogonalNeighbors: [Coord] {
        [Coord(row - 1, col), Coord(row + 1, col), Coord(row, col - 1), Coord(row, col + 1)]
    }

    public var allNeighbors: [Coord] {
        var out: [Coord] = []
        for dr in -1...1 {
            for dc in -1...1 where !(dr == 0 && dc == 0) {
                out.append(Coord(row + dr, col + dc))
            }
        }
        return out
    }

    public static func < (lhs: Coord, rhs: Coord) -> Bool {
        lhs.row == rhs.row ? lhs.col < rhs.col : lhs.row < rhs.row
    }
}

public enum Orientation: String, Codable, Sendable, CaseIterable {
    case horizontal
    case vertical

    public var toggled: Orientation {
        self == .horizontal ? .vertical : .horizontal
    }
}

public enum ShipKind: String, CaseIterable, Codable, Sendable {
    case carrier
    case battleship
    case cruiser
    case submarine
    case destroyer

    public var length: Int {
        switch self {
        case .carrier: return 5
        case .battleship: return 4
        case .cruiser, .submarine: return 3
        case .destroyer: return 2
        }
    }
}

public struct Ship: Hashable, Codable, Sendable {
    public let kind: ShipKind
    public var origin: Coord
    public var orientation: Orientation

    public init(kind: ShipKind, origin: Coord, orientation: Orientation) {
        self.kind = kind
        self.origin = origin
        self.orientation = orientation
    }

    public var length: Int { kind.length }

    public var cells: [Coord] {
        (0..<kind.length).map { i in
            orientation == .horizontal
                ? Coord(origin.row, origin.col + i)
                : Coord(origin.row + i, origin.col)
        }
    }
}

public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
