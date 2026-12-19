#if Rate
    #if !hasFeature(Embedded)
        public import Cardinal
        public import Clock_Concurrency
        public import Rate

        extension Clock {
            public actor Limiter<Key: Hashable & Sendable, Timer: Clock.Nonsending> where Timer.Duration == Swift.Duration {
                nonisolated public let clock: Timer

                @usableFromInline
                var table: Rate.Limit.Table<Key, Timer.Instant>

                @inlinable
                public init(_ limits: [Rate.Limit], backoff: Rate.Limit.Backoff? = nil, clock: Timer) {
                    self.clock = clock
                    self.table = Rate.Limit.Table(limits, backoff: backoff)
                }
            }
        }

        extension Clock.Limiter {
            @inlinable
            public func attempt(_ cost: Cardinal = .one, for key: Key) -> Rate.Limit.Decision<Timer.Instant> {
                table.attempt(cost, for: key, at: clock.now)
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
                let now = clock.now
                table.hold(key, until: now.advanced(by: duration), at: now)
            }

            @inlinable
            @discardableResult
            public func penalise(_ key: Key) -> Timer.Instant {
                table.penalise(key, at: clock.now)
            }

            @inlinable
            public func forgive(_ key: Key) {
                table.forgive(key)
            }

            @inlinable
            public var count: Int {
                table.count
            }
        }
    #endif
#endif
