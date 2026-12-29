#if Throttle
    import Cardinal
    import Clock_Concurrency
    import Clock_Throttle
    import Random
    import Synchronization
    import Testing
    import Throttle

    @MainActor
    @Suite
    struct `Clock.Retry Tests` {
        enum Failure: Swift.Error, Equatable {
            case busy(Int)
            case broken
        }

        final class Work: Sendable {
            let runs = Atomic<Int>(0)
            let successAt: Int

            init(successAt: Int) { self.successAt = successAt }

            var count: Int { runs.load(ordering: .sequentiallyConsistent) }

            func run() throws(Failure) -> Int {
                let number = runs.add(1, ordering: .sequentiallyConsistent).newValue
                guard number >= successAt else { throw .busy(number) }
                return number
            }
        }

        static func retry(limit: Cardinal = 3) throws(Throttle.Error) -> Clock.Retry {
            Clock.Retry(limit: limit, backoff: try Throttle.Backoff(first: .seconds(1), ceiling: .seconds(8)))
        }

        static func unlessAccepted(_ outcome: () throws(Failure) -> Int) -> Clock.Retry.Verdict {
            do throws(Failure) {
                _ = try outcome()
                return .done
            } catch {
                return error == .broken ? .done : .again
            }
        }

        @Test
        func `a success at the first run waits for nothing`() async throws {
            let work = Work(successAt: 1)
            let value = try await Self.retry().run(on: Clock.Test(), { () throws(Failure) in try work.run() }, again: Self.unlessAccepted)
            #expect(value == 1)
            #expect(work.count == 1)
        }

        @Test
        func `a success at a middle run comes after delays that double`() async throws {
            let clock = Clock.Test()
            let work = Work(successAt: 3)
            let retry = try Self.retry()
            let task = Task.immediate { @MainActor in
                try await retry.run(on: clock, { () throws(Failure) in try work.run() }, again: Self.unlessAccepted)
            }
            await clock.advance(by: .milliseconds(999))
            #expect(work.count == 1)
            await clock.advance(by: .milliseconds(1))
            #expect(work.count == 2)
            await clock.advance(by: .milliseconds(1999))
            #expect(work.count == 2)
            await clock.advance(by: .milliseconds(1))
            #expect(try await task.value == 3)
        }

        @Test
        func `a success at the last run is the value`() async throws {
            let clock = Clock.Test()
            let work = Work(successAt: 4)
            let retry = try Self.retry()
            let task = Task.immediate { @MainActor in
                try await retry.run(on: clock, { () throws(Failure) in try work.run() }, again: Self.unlessAccepted)
            }
            for seconds in [1, 2, 4] { await clock.advance(by: .seconds(seconds)) }
            #expect(try await task.value == 4)
        }

        @Test
        func `with no retry left the last failure is thrown with its type`() async throws {
            let clock = Clock.Test()
            let work = Work(successAt: 10)
            let retry = try Self.retry(limit: 2)
            let task = Task.immediate { @MainActor in
                try await retry.run(on: clock, { () throws(Failure) in try work.run() }, again: Self.unlessAccepted)
            }
            for seconds in [1, 2] { await clock.advance(by: .seconds(seconds)) }
            await #expect(throws: Clock.Retry.Error<Failure>.failed(.busy(3))) { _ = try await task.value }
            #expect(work.count == 3)
        }

        @Test
        func `a failure that is not to be tried again is thrown at once`() async throws {
            let work = Work(successAt: 1)
            await #expect(throws: Clock.Retry.Error<Failure>.failed(.broken)) {
                _ = try await Self.retry().run(
                    on: Clock.Test(),
                    { () throws(Failure) -> Int in
                        _ = try work.run()
                        throw .broken
                    },
                    again: Self.unlessAccepted
                )
            }
            #expect(work.count == 1)
        }

        @Test
        func `a value that is not accepted is asked for again, and with no retry left it is returned`() async throws {
            let clock = Clock.Test()
            let work = Work(successAt: 1)
            let retry = try Self.retry(limit: 1)
            let task = Task.immediate { @MainActor in
                try await retry.run(on: clock, { () throws(Failure) in try work.run() }, again: { _ in .again })
            }
            await clock.advance(by: .seconds(1))
            #expect(try await task.value == 2)
        }

        @Test
        func `a stated delay up to the ceiling is waited for in place of the backoff`() async throws {
            let clock = Clock.Test()
            let work = Work(successAt: 2)
            let retry = try Self.retry()
            let task = Task.immediate { @MainActor in
                try await retry.run(on: clock, { () throws(Failure) in try work.run() }, again: { _ in .after(.seconds(8)) })
            }
            await clock.advance(by: .milliseconds(7999))
            #expect(work.count == 1)
            await clock.advance(by: .milliseconds(1))
            #expect(work.count == 2)
            task.cancel()
            _ = await task.result
        }

        @Test
        func `a stated delay above the ceiling is not waited for`() async throws {
            let work = Work(successAt: 2)
            await #expect(throws: Clock.Retry.Error<Failure>.failed(.busy(1))) {
                _ = try await Self.retry().run(
                    on: Clock.Test(),
                    { () throws(Failure) in try work.run() },
                    again: { _ in .after(.seconds(9)) }
                )
            }
            #expect(work.count == 1)
        }

        @Test
        func `cancellation during a delay is not the failure of the body`() async throws {
            let clock = Clock.Test()
            let work = Work(successAt: 2)
            let retry = try Self.retry()
            let task = Task.immediate { @MainActor in
                try await retry.run(on: clock, { () throws(Failure) in try work.run() }, again: Self.unlessAccepted)
            }
            task.cancel()
            await #expect(throws: Clock.Retry.Error<Failure>.cancelled) { _ = try await task.value }
            #expect(work.count == 1)
        }

        @Test
        func `cancellation during the body leaves its outcome to the caller, and no delay is waited for`() async throws {
            let retry = try Self.retry()
            let accepted = Task { @MainActor in
                try await retry.run(
                    on: Clock.Test(),
                    { () throws(Failure) -> Int in
                        unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                        throw .broken
                    },
                    again: Self.unlessAccepted
                )
            }
            await #expect(throws: Clock.Retry.Error<Failure>.failed(.broken)) { _ = try await accepted.value }
            let waiting = Task { @MainActor in
                try await retry.run(
                    on: Clock.Test(),
                    { () throws(Failure) -> Int in
                        unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                        throw .busy(1)
                    },
                    again: Self.unlessAccepted
                )
            }
            await #expect(throws: Clock.Retry.Error<Failure>.cancelled) { _ = try await waiting.value }
        }

        @Test
        func `jitter takes the share a given generator draws off a delay of the backoff`() async throws {
            var twin = Random.Splitmix64(dice: 7)
            let cut = (Duration.seconds(1) * Double.random(in: 0...0.5, using: &twin)).attoseconds
            let delay = Duration.seconds(1) - Duration(attoseconds: cut - cut % 1_000_000_000)
            #expect(delay < .seconds(1) && delay >= .milliseconds(500))
            let clock = Clock.Test()
            let work = Work(successAt: 2)
            let retry = try Self.retry()
            let task = Task.immediate { @MainActor in
                var dice = Random.Splitmix64(dice: 7)
                return try await retry.run(
                    on: clock,
                    jitter: 0.5,
                    using: &dice,
                    { () throws(Failure) in try work.run() },
                    again: Self.unlessAccepted
                )
            }
            await clock.advance(by: delay - .nanoseconds(1))
            #expect(work.count == 1)
            await clock.advance(by: .nanoseconds(1))
            #expect(work.count == 2)
            #expect(try await task.value == 2)
        }

        struct Highest: RandomNumberGenerator {
            func next() -> UInt64 { .max }
        }

        @Test
        func `jitter that takes a whole delay off leaves nothing to wait for, when the share rounds up too`() async throws {
            let power = Int128(1) << 121
            let rounded = Duration(attoseconds: power - power % 1_000_000_000) - .nanoseconds(1)
            #expect(Double(rounded.attoseconds) > Double(sign: .plus, exponent: 121, significand: 1).nextDown)
            for first in [Duration.seconds(1), rounded] {
                let clock = Clock.Test()
                let work = Work(successAt: 2)
                var highest = Highest()
                let retry = Clock.Retry(limit: 1, backoff: try Throttle.Backoff(first: first, ceiling: first))
                let value = try await retry.run(
                    on: clock,
                    jitter: 1,
                    using: &highest,
                    { () throws(Failure) in try work.run() },
                    again: Self.unlessAccepted
                )
                #expect(value == 2)
                #expect(clock.now == Clock.Test().now)
            }
        }

        @Test
        func `a delay past the clock's last instant stops`() async {
            await #expect(processExitsWith: .success) {
                let retry = Clock.Retry(limit: 1, backoff: try Throttle.Backoff(first: .milliseconds(999), ceiling: .seconds(1)))
                _ = try await retry.run(on: Clock.Immediate.ending, { () throws(Failure) in 1 }, again: { _ in .again })
            }
            await #expect(processExitsWith: .failure) {
                let retry = Clock.Retry(limit: 1, backoff: try Throttle.Backoff(first: .seconds(1), ceiling: .seconds(1)))
                _ = try await retry.run(on: Clock.Immediate.ending, { () throws(Failure) in 1 }, again: { _ in .again })
            }
        }

        @Test
        func `a delay no clock can sleep through lasts until it is cancelled`() async {
            await #expect(processExitsWith: .success) {
                let longest = Duration.seconds(Int64.max)
                let retry = Clock.Retry(limit: 1, backoff: try Throttle.Backoff(first: longest, ceiling: longest))
                let task = Task.immediate {
                    try await retry.run(on: ContinuousClock(), { () throws(Failure) in 1 }, again: { _ in .again })
                }
                task.cancel()
                await #expect(throws: Clock.Retry.Error<Failure>.cancelled) { _ = try await task.value }
            }
        }

        @Test
        func `a delay longer than a century is cut to a century`() async throws {
            let long = Duration.seconds(4_000_000_000 as Int64)
            let clock = Clock.Immediate()
            let start = clock.now
            let retry = Clock.Retry(limit: 1, backoff: try Throttle.Backoff(first: long, ceiling: long))
            _ = try await retry.run(on: clock, { () throws(Failure) in 1 }, again: { _ in .again })
            #expect(clock.now == start.advanced(by: .seconds(3_155_760_000 as Int64)))
        }

        @Test
        func `jitter leaves a stated delay as stated`() async throws {
            let clock = Clock.Test()
            let work = Work(successAt: 2)
            let retry = try Self.retry()
            let task = Task.immediate { @MainActor in
                var dice = Random.Splitmix64(dice: 7)
                return try await retry.run(
                    on: clock,
                    jitter: 1,
                    using: &dice,
                    { () throws(Failure) in try work.run() },
                    again: { _ in .after(.seconds(5)) }
                )
            }
            await clock.advance(by: .milliseconds(4999))
            #expect(work.count == 1)
            await clock.advance(by: .milliseconds(1))
            #expect(work.count == 2)
            task.cancel()
            _ = await task.result
        }
    }
#endif
