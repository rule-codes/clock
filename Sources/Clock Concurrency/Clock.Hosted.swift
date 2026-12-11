public import Tagged
public import Time
public import _Concurrency

extension Clock {

    public final class Hosted: _Concurrency::Clock, Sendable {
        private let elapsed: @Sendable () -> Swift.Duration
        private let schedule: @Sendable (Swift.Duration, @escaping @Sendable () -> Void) -> Void

        public init(
            elapsed: @escaping @Sendable () -> Swift.Duration,
            schedule: @escaping @Sendable (Swift.Duration, @escaping @Sendable () -> Void) -> Void
        ) {
            self.elapsed = elapsed
            self.schedule = schedule
        }
    }
}

extension Clock.Hosted {
    public typealias Instant = Tagged<Clock.Hosted, Time.Instant>

    public var now: Instant {
        Instant(Time.Instant(secondsSinceUnixEpoch: 0)).advanced(by: elapsed())
    }

    nonisolated(nonsending)
        public func sleep(
            until deadline: Instant,
            tolerance: Duration? = nil
        ) async throws(CancellationError)
    {
        if Task.isCancelled { throw CancellationError() }
        let delay = now.duration(to: deadline)
        if delay > .zero {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                schedule(delay) { continuation.resume() }
            }
        }
        if Task.isCancelled { throw CancellationError() }
    }
}
