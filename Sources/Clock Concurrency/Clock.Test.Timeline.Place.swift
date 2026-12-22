extension Clock.Test.Timeline {
    @frozen public struct Place: Hashable {
        let rawValue: UInt64
    }
}

extension Clock.Test.Timeline.Place: Comparable {
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
