extension Clock {

    @frozen public enum Deadline<Instant> {
        case at(Instant)
        case never
    }
}
extension Clock.Deadline {
    @inlinable public init(_ instant: Instant) { self = .at(instant) }
    @inlinable public var instant: Instant? {
        switch self {
        case .at(let instant): instant

        case .never: nil
        }
    }
}
extension Clock.Deadline: Sendable where Instant: Sendable {}
extension Clock.Deadline: Equatable where Instant: Equatable {}
extension Clock.Deadline: Hashable where Instant: Hashable {}

extension Clock.Deadline where Instant: Comparable {
    @inlinable public func hasExpired(at instant: Instant) -> Bool {
        switch self {
        case .at(let deadline): instant >= deadline
        case .never: false
        }
    }
}
extension Clock.Deadline: Comparable where Instant: Comparable {
    @inlinable public static func < (lhs: Self, rhs: Self) -> Bool {
        switch (lhs, rhs) {
        case (.at(let lhs), .at(let rhs)): lhs < rhs
        case (.at, .never): true
        case (.never, _): false
        }
    }
}
extension Clock.Deadline where Instant: Swift::InstantProtocol {
    public typealias Duration = Instant.Duration

    @inlinable public static func after(_ duration: Duration, from instant: Instant) -> Self {
        .at(instant.advanced(by: duration))
    }
    @inlinable public func remaining(at instant: Instant) -> Duration? {
        switch self {
        case .at(let deadline):
            instant < deadline ? instant.duration(to: deadline) : .zero

        case .never: nil
        }
    }
}

extension Clock.Deadline {

    @inlinable public static func after<Domain: ~Copyable & ~Escapable>(
        _ duration: Swift::Duration,
        from instant: Instant
    ) -> Self where Instant == Clock.Instant<Domain> {
        let sum = instant.offset.attoseconds.addingReportingOverflow(duration.attoseconds)
        guard !sum.overflow else {
            return duration > .zero ? .never : .at(Instant(offset: Swift::Duration(attoseconds: .min)))
        }
        return .at(Instant(offset: Swift::Duration(attoseconds: sum.partialValue)))
    }

    @inlinable public func remaining<Domain: ~Copyable & ~Escapable>(
        at instant: Instant
    ) -> Swift::Duration? where Instant == Clock.Instant<Domain> {
        switch self {
        case .at(let deadline):
            guard instant.offset < deadline.offset else { return .zero }
            let left = deadline.offset.attoseconds.subtractingReportingOverflow(instant.offset.attoseconds)
            return left.overflow ? nil : Swift::Duration(attoseconds: left.partialValue)

        case .never: return nil
        }
    }
}
