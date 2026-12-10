import Synchronization
public import Tagged
public import Time
import _Concurrency

extension Clock {
    public final class Test: Clock.Nonsending, Sendable {
        private let suspensions: Suspensions<Instant>
        private let resolution: Mutex<Duration>

        public init(now: Instant = .init(Time.Instant(secondsSinceUnixEpoch: 0))) {
            self.suspensions = Suspensions(now: now)
            self.resolution = Mutex(.zero)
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

    public var minimumResolution: Duration {
        get { resolution.withLock { $0 } }
        set { resolution.withLock { $0 = newValue } }
    }

    nonisolated(nonsending)
        public func sleep(
            until deadline: Instant,
            tolerance: Duration? = nil
        ) async throws
    {
        try await suspensions.wait(until: deadline) { now in deadline <= now }
    }

    public func advance(by duration: Duration = .zero) async {
        precondition(duration >= .zero, "A test clock cannot move backwards")
        await advance(to: now.advanced(by: duration))
    }

    public func advance(to deadline: Instant) async {
        precondition(deadline >= suspensions.now, "A test clock cannot move backwards")
        await suspensions.advance(to: deadline)
    }

    public func run() async {
        while let deadline = suspensions.next {
            await advance(to: deadline)
        }
    }

    public func checkSuspension() throws(Suspension.Error) {
        try suspensions.checkSuspension()
    }
}
