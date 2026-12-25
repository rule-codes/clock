extension Clock.Test.Timeline {
    @frozen public struct Place: Hashable {
        @usableFromInline let rawValue: UInt64

        @inlinable
        init(rawValue: UInt64) { self.rawValue = rawValue }
    }
}

extension Clock.Test.Timeline.Place: Comparable {
    @inlinable
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
