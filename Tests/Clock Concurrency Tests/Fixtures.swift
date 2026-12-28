import Clock_Concurrency
import Time

extension Clock.Immediate {
    static var ending: Clock.Immediate {
        Clock.Immediate(now: Instant(Time.Instant(secondsSinceUnixEpoch: .max)))
    }
}

struct Ending: _Concurrency.Clock {
    let clock = Clock.Immediate.ending

    var now: Clock.Immediate.Instant { clock.now }
    var minimumResolution: Swift.Duration { .zero }

    func sleep(until deadline: Clock.Immediate.Instant, tolerance: Swift.Duration?) async throws {
        try await clock.sleep(until: deadline, tolerance: tolerance)
    }
}

struct Breaking: Clock.`Protocol` {
    struct Broken: Swift.Error {}

    var now: Clock.Immediate.Instant { Clock.Immediate.Instant(Time.Instant(secondsSinceUnixEpoch: 0)) }

    @concurrent
    func sleep(until deadline: Clock.Immediate.Instant, tolerance: Swift.Duration?) async throws {
        throw Broken()
    }
}

struct Ticking: Clock.`Protocol` {
    struct Span: DurationProtocol, Hashable {
        let count: Int
    }

    struct Instant: InstantProtocol {
        let tick: Int
    }

    static var ending: Ticking { Ticking(now: Instant(tick: .max)) }

    let now: Instant

    func sleep(until deadline: Instant, tolerance: Span?) async throws {
        guard now <= deadline else { throw CancellationError() }
    }
}

extension Ticking.Span {
    static let zero = Self(count: 0)
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.count < rhs.count }
    static func + (lhs: Self, rhs: Self) -> Self { Self(count: lhs.count + rhs.count) }
    static func - (lhs: Self, rhs: Self) -> Self { Self(count: lhs.count - rhs.count) }
    static func / (lhs: Self, rhs: Int) -> Self { Self(count: lhs.count / rhs) }
    static func * (lhs: Self, rhs: Int) -> Self { Self(count: lhs.count * rhs) }
    static func / (lhs: Self, rhs: Self) -> Double { Double(lhs.count) / Double(rhs.count) }
}

extension Ticking.Instant {
    func advanced(by duration: Ticking.Span) -> Self { Self(tick: tick + duration.count) }
    func duration(to other: Self) -> Ticking.Span { Ticking.Span(count: other.tick - tick) }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.tick < rhs.tick }
}
