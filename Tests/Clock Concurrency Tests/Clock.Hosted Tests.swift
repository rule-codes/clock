import Clock_Concurrency
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

enum `Clock.Hosted Tests` {}

extension `Clock.Hosted Tests` {
    final class Host: Sendable {
        // SAFETY: a Mutex, not an actor: the clock reads this from a synchronous requirement; no atomic holds a time value.
        let elapsed = Mutex(Swift.Duration.zero)
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        let timers = Mutex<[(delay: Swift.Duration, fire: @Sendable () -> Void)]>([])
        let scheduled: AsyncStream<Void>
        let continuation: AsyncStream<Void>.Continuation

        init() {
            (scheduled, continuation) = AsyncStream<Void>.makeStream()
        }

        var clock: Clock.Hosted {
            Clock.Hosted(
                elapsed: { self.elapsed.withLock { $0 } },
                schedule: { delay, fire in
                    self.timers.withLock { $0.append((delay, fire)) }
                    self.continuation.yield()
                }
            )
        }
    }
}

extension `Clock.Hosted Tests` {
    @Suite(.hang)
    struct Test {
        @Test
        func `now follows the host's elapsed time`() {
            let host = Host()
            let clock = host.clock
            let start = clock.now

            host.elapsed.withLock { $0 = .seconds(3) }

            #expect(start.duration(to: clock.now) == .seconds(3))
        }

        @Test
        func `now counts whole nanoseconds of a host that measures finer ones`() {
            let host = Host()
            let clock = host.clock
            let start = clock.now

            host.elapsed.withLock { $0 = .nanoseconds(7) + Swift.Duration(attoseconds: 999_999_999) }

            #expect(start.duration(to: clock.now) == .nanoseconds(7))
        }

        @Test
        func `a host that has run past the last instant stops the clock`() async {
            await #expect(processExitsWith: .success) {
                _ = Clock.Hosted(elapsed: { .seconds(Int64.max) + .milliseconds(999) }, schedule: { _, _ in }).now
            }
            await #expect(processExitsWith: .failure) {
                _ = Clock.Hosted(elapsed: { .seconds(Int64.max) + .seconds(1) }, schedule: { _, _ in }).now
            }
        }

        @Test
        func `a timer that fires again wakes nothing more`() async throws {
            let host = Host()
            let clock = host.clock

            let task = Task { try await clock.sleep(for: .seconds(5)) }
            for await _ in host.scheduled { break }
            let timer = try #require(host.timers.withLock { $0 }.first)
            timer.fire()
            timer.fire()

            try await task.value
        }

        @Test
        func `a sleep asks the host for a timer of the remaining time and wakes when it fires`() async throws {
            let host = Host()
            let clock = host.clock
            let woke = Atomic<Bool>(false)

            let task = Task {
                try await clock.sleep(for: .seconds(5))
                woke.store(true, ordering: .sequentiallyConsistent)
            }
            for await _ in host.scheduled { break }

            let timers = host.timers.withLock { $0 }
            #expect(timers.count == 1)
            #expect(timers.first?.delay == .seconds(5))
            #expect(woke.load(ordering: .sequentiallyConsistent) == false)

            host.elapsed.withLock { $0 = .seconds(5) }
            timers.first?.fire()
            try await task.value

            #expect(woke.load(ordering: .sequentiallyConsistent) == true)
        }

        @Test
        func `a deadline that has passed returns without a timer`() async throws {
            let host = Host()
            let clock = host.clock
            let deadline = clock.now

            host.elapsed.withLock { $0 = .seconds(1) }
            try await clock.sleep(until: deadline)

            #expect(host.timers.withLock { $0.isEmpty })
        }

        @Test
        func `a sleep that begins cancelled asks the host for nothing`() async {
            let host = Host()
            let clock = host.clock
            let task = Task {
                unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                try await clock.sleep(for: .seconds(5))
            }
            await #expect(throws: CancellationError.self) { try await task.value }
            #expect(host.timers.withLock { $0.isEmpty })
        }

        @Test
        func `a cancelled sleep throws once its timer fires`() async {
            let host = Host()
            let clock = host.clock

            let task = Task {
                try await clock.sleep(for: .seconds(5))
            }
            for await _ in host.scheduled { break }
            task.cancel()
            host.timers.withLock { $0 }.first?.fire()

            let result = await task.result
            #expect(throws: CancellationError.self) { try result.get() }
        }
    }
}
