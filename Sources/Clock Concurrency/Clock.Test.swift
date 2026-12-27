public import Cardinal
public import Tagged
public import Time
import _Concurrency

extension Clock {
    public final class Test: Clock.`Protocol`, Sendable {
        private let suspensions: Suspensions<Instant>

        public init(now: Instant = .init(Time.Instant(secondsSinceUnixEpoch: 0))) {
            self.suspensions = Suspensions(now: now)
        }
    }
}

extension Clock.Test {
    public typealias Duration = Swift::Duration
    public typealias Instant = Tagged<Clock.Test, Time.Instant>
}

extension Clock.Test {
    public var now: Instant {
        suspensions.now
    }

    nonisolated(nonsending)
        public func sleep(
            until deadline: Instant,
            tolerance: Duration? = nil
        ) async throws
    {
        try await suspensions.wait(until: deadline) { now in deadline <= now }
    }

    nonisolated(nonsending)
        public func asleep(_ count: Cardinal = .one, until deadline: Instant? = nil) async throws(CancellationError)
    {
        try await suspensions.asleep(count, until: deadline)
    }

    public func advance(by duration: Duration = .zero) async {
        await advance(to: now.advanced(by: duration))
    }

    public func advance(to deadline: Instant) async {
        await suspensions.advance(to: deadline)
    }

    public func run() async {
        while let deadline = suspensions.next {
            await advance(to: deadline)
        }
    }

    public func check() throws(Suspension.Error) {
        try suspensions.check()
    }
}
