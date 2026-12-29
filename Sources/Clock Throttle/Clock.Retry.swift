#if Throttle
    #if !hasFeature(Embedded)
        public import Cardinal
        public import Clock_Concurrency
        public import Throttle

        extension Clock {
            @frozen public struct Retry: Hashable {
                public let limit: Cardinal

                public let backoff: Throttle.Backoff

                @inlinable
                public init(limit: Cardinal, backoff: Throttle.Backoff) {
                    self.limit = limit
                    self.backoff = backoff
                }
            }
        }

        extension Clock.Retry {
            @inlinable
            public func run<Value, Failure: Swift.Error, Timer: Clock.`Protocol`>(
                on clock: Timer,
                _ body: () async throws(Failure) -> Value,
                again: (() throws(Failure) -> Value) -> Verdict
            ) async throws(Error<Failure>) -> Value where Timer.Duration == Swift.Duration {
                var generator = SystemRandomNumberGenerator()
                return try await run(on: clock, jitter: 0, using: &generator, body, again: again)
            }

            @inlinable
            public func run<Value, Failure: Swift.Error, Timer: Clock.`Protocol`>(
                on clock: Timer,
                jitter: Double,
                using generator: inout some RandomNumberGenerator,
                _ body: () async throws(Failure) -> Value,
                again: (() throws(Failure) -> Value) -> Verdict
            ) async throws(Error<Failure>) -> Value where Timer.Duration == Swift.Duration {
                let share = Swift.min(Swift.max(jitter, 0), 1)
                var strikes = Cardinal.zero
                while true {
                    let outcome: Result<Value, Failure>
                    do throws(Failure) {
                        outcome = .success(try await body())
                    } catch {
                        outcome = .failure(error)
                    }
                    var stated: Swift.Duration?
                    var accepted = strikes >= limit
                    if !accepted {
                        switch again({ () throws(Failure) -> Value in
                            switch outcome {
                            case .success(let value): return value
                            case .failure(let failure): throw failure
                            }
                        }) {
                        case .done: accepted = true
                        case .again: break

                        case .after(let duration):
                            stated = duration
                            accepted = duration > backoff.ceiling
                        }
                    }
                    if accepted {
                        switch outcome {
                        case .success(let value): return value
                        case .failure(let failure): throw .failed(failure)
                        }
                    }
                    strikes = strikes.add.saturating(.one)
                    var delay = stated ?? backoff.delay(after: strikes)
                    if stated == nil, share > 0 {
                        delay = Self.shortened(delay, by: share, using: &generator)
                    }
                    do {
                        try await clock.sleep(until: clock.now.advanced(by: Swift.max(Swift.min(delay, Timer.century), .zero)), tolerance: nil)
                    } catch {
                        throw .cancelled
                    }
                }
            }

            @inlinable
            static func shortened(_ delay: Swift.Duration, by share: Double, using generator: inout some RandomNumberGenerator) -> Swift.Duration {
                let whole = delay.attoseconds
                let cut = Swift.min((delay * Double.random(in: 0...share, using: &generator)).attoseconds, whole)
                return Swift.Duration(attoseconds: whole &- (cut &- cut % 1_000_000_000))
            }
        }
    #endif
#endif
