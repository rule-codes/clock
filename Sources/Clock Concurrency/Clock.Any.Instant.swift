extension Clock.`Any` {
    @frozen public struct Instant: Sendable {
        let offset: D
    }
}

extension Clock.`Any`.Instant: InstantProtocol {
    public func advanced(by duration: D) -> Self {
        Self(offset: offset + duration)
    }

    public func duration(to other: Self) -> D {
        other.offset - offset
    }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.offset < rhs.offset
    }
}
