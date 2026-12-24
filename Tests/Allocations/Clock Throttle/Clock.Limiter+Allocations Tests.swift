#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Clock_Concurrency
    import Clock_Throttle
    import Testing
    import Throttle

    extension Allocations {

        static func limiter() throws -> Clock.Limiter<Int, Clock.Immediate> {
            Clock.Limiter(
                [try Throttle(1_000, per: .seconds(1))],
                backoff: try Throttle.Backoff(first: .seconds(1), ceiling: .seconds(8)),
                clock: Clock.Immediate()
            )
        }

        // CEILING: A limiter is an actor, so it is one instance.
        @Test
        func `Clock.Limiter.init(_:backoff:clock:)`() throws {
            let limits = [try Throttle(1_000, per: .seconds(1))]
            let clock = Clock.Immediate()
            Self.record("Clock.Limiter.init(_:backoff:clock:)", expected: 1) {
                Benchmark.consume(Clock.Limiter<Int, Clock.Immediate>(limits, clock: clock))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Clock.Limiter.attempt(_:for:)`() async throws {
            let limiter = try Self.limiter()
            await Self.record("Clock.Limiter.attempt(_:for:)", expected: 0) {
                Benchmark.consume(await limiter.attempt(for: 1))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Clock.Limiter.admission(_:for:)`() async throws {
            let limiter = try Self.limiter()
            await Self.record("Clock.Limiter.admission(_:for:)", expected: 0) {
                do { Benchmark.consume(try await limiter.admission(for: 1)) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Clock.Limiter.hold(_:for:)`() async throws {
            let limiter = try Self.limiter()
            await Self.record("Clock.Limiter.hold(_:for:)", expected: 0) {
                await limiter.hold(1, for: .seconds(1))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Clock.Limiter.penalise(_:)`() async throws {
            let limiter = try Self.limiter()
            await Self.record("Clock.Limiter.penalise(_:)", expected: 0) {
                Benchmark.consume(await limiter.penalise(1))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Clock.Limiter.forgive(_:)`() async throws {
            let limiter = try Self.limiter()
            await Self.record("Clock.Limiter.forgive(_:)", expected: 0) {
                await limiter.forgive(1)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Clock.Limiter.count`() async throws {
            let limiter = try Self.limiter()
            await Self.record("Clock.Limiter.count", expected: 0) {
                Benchmark.consume(await limiter.count)
            }
        }

        @Test
        func `Clock.Retry.init(limit:backoff:)`() throws {
            let backoff = try Throttle.Backoff(first: .seconds(1), ceiling: .seconds(8))
            Self.record("Clock.Retry.init(limit:backoff:)", expected: 0) {
                Benchmark.consume(Clock.Retry(limit: 3, backoff: backoff))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Clock.Retry.run(on:_:again:)`() async throws {
            let retry = Clock.Retry(limit: 3, backoff: try Throttle.Backoff(first: .seconds(1), ceiling: .seconds(8)))
            let clock = Clock.Immediate()
            await Self.record("Clock.Retry.run(on:_:again:)", expected: 0) {
                do { Benchmark.consume(try await retry.run(on: clock, { 1 }, again: { _ in .done })) } catch {}
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Clock.Retry.run(on:jitter:using:_:again:)`() async throws {
            let retry = Clock.Retry(limit: 3, backoff: try Throttle.Backoff(first: .seconds(1), ceiling: .seconds(8)))
            let clock = Clock.Immediate()
            await Self.record("Clock.Retry.run(on:jitter:using:_:again:)", expected: 0) {
                var generator = SystemRandomNumberGenerator()
                do { Benchmark.consume(try await retry.run(on: clock, jitter: 0, using: &generator, { 1 }, again: { _ in .done })) } catch {}
            }
        }
    }
#endif
