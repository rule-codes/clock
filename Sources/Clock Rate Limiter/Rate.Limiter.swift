#if Rate
    #if !hasFeature(Embedded)
        public import Cardinal
        public import Clock_Concurrency
        public import Lock
        public import Rate

        extension Rate {
            public final class Limiter<Key: Hashable & Sendable, Timer: Clock.Nonsending>: Sendable where Timer.Duration == Swift.Duration {
                public let clock: Timer

                // swift-linter:disable:next lock without reason
                // REASON: tasks share one table and a check must read and update it in one step without a suspension point, which an actor call would add; the table is compound, so no atomic can hold it.
                @usableFromInline
                let table: Lock<Rate.Limit.Table<Key, Timer.Instant>>

                @inlinable
                public init(_ limits: [Rate.Limit], backoff: Rate.Limit.Backoff? = nil, clock: Timer) {
                    self.clock = clock
                    self.table = Lock(Rate.Limit.Table(limits, backoff: backoff))
                }
            }
        }

        extension Rate.Limiter {
            @inlinable
            public func attempt(_ cost: Cardinal = .one, for key: Key) -> Rate.Limit.Decision<Timer.Instant> {
                table.withLock { table in table.attempt(cost, for: key, at: clock.now) }
            }

            @inlinable
            @discardableResult
            public func admission(_ cost: Cardinal = .one, for key: Key) async throws(Error) -> Rate.Limit.Decision<Timer.Instant> {
                while true {
                    guard !Task.isCancelled else { throw .cancelled }
                    let decision = attempt(cost, for: key)
                    switch decision.verdict {
                    case .admitted:
                        return decision

                    case .impossible:
                        throw .impossible

                    case .refused(let retry):
                        do {
                            try await clock.sleep(until: retry, tolerance: nil)
                        } catch {
                            throw .cancelled
                        }
                    }
                }
            }

            @inlinable
            public func hold(_ key: Key, for duration: Swift.Duration) {
                table.withLock { table in
                    let now = clock.now
                    table.hold(key, until: now.advanced(by: duration), at: now)
                }
            }

            @inlinable
            @discardableResult
            public func penalise(_ key: Key) -> Timer.Instant {
                table.withLock { table in table.penalise(key, at: clock.now) }
            }

            @inlinable
            public func forgive(_ key: Key) {
                table.withLock { table in table.forgive(key) }
            }

            @inlinable
            public var count: Int {
                table.withLock { table in table.count }
            }
        }
    #endif
#endif
