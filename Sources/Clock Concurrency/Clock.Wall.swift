public import Time
public import _Concurrency

extension Clock {

    public final class Wall: Sendable {
        private let read: @Sendable () -> Time.Instant

        public init(read: @escaping @Sendable () -> Time.Instant) {
            self.read = read
        }
    }
}

extension Clock.Wall {

    public var now: Time.Instant { read() }

    public convenience init(fixed instant: Time.Instant) {
        self.init(read: { instant })
    }

    nonisolated(nonsending)
        public func sleep(
            until instant: Time.Instant,
            on clock: some Clock.`Protocol`<Swift.Duration>,
            checking interval: Swift.Duration = .seconds(1)
        ) async throws(CancellationError)
    {
        precondition(interval > .zero)
        while true {
            if Task.isCancelled { throw CancellationError() }
            let current = now
            if current >= instant { return }
            do {
                try await clock.sleep(for: min(current.duration(to: instant), interval), tolerance: nil)
            } catch {
                throw CancellationError()
            }
        }
    }
}
