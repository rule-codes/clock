import Lock
public import Tagged
public import Time
public import _Concurrency

extension Clock {
    public final class Immediate: _Concurrency::Clock, Sendable {
        // SAFETY: `now` is synchronous by `_Concurrency.Clock`, so no actor can hold it, and an instant is wider than an atomic of the standard library.
        private let current: Lock<Instant>

        public init(now: Instant = .init(Time.Instant(secondsSinceUnixEpoch: 0))) {
            self.current = Lock(now)
        }
    }
}

extension Clock.Immediate {
    public typealias Instant = Tagged<Clock.Immediate, Time.Instant>

    public var now: Instant {
        current.withLock { $0 }
    }

    nonisolated(nonsending)
        public func sleep(
            until deadline: Instant,
            tolerance: Duration? = nil
        ) async throws
    {
        if Task.isCancelled { throw CancellationError() }
        current.withLock { now in
            if now < deadline {
                now = deadline
            }
        }
    }
}
