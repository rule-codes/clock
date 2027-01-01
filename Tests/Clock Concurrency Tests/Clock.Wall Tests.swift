import Clock_Concurrency
import Synchronization
import Testing
import Time

@MainActor
@Suite
struct `Clock.Wall Tests` {
    final class System: Sendable {
        // SAFETY: a Mutex, not an actor: the wall reads this from a synchronous closure; no atomic holds an instant.
        private let time = Mutex(Time.Instant(secondsSinceUnixEpoch: 1_000))

        var wall: Clock.Wall {
            Clock.Wall(read: { self.now })
        }

        var now: Time.Instant { time.withLock { $0 } }

        func set(to instant: Time.Instant) {
            time.withLock { $0 = instant }
        }

        func advance(by duration: Duration, _ clock: Clock.Test) async {
            time.withLock { $0 = $0.advanced(by: duration) }
            await clock.advance(by: duration)
        }
    }

    final class Woken {
        var sleepers: [Int] = []
    }

    private func sleeper(
        _ number: Int,
        until seconds: Int64,
        of system: System,
        on clock: Clock.Test,
        into woken: Woken
    ) -> Task<Void, any Swift.Error> {
        let wall = system.wall
        return Task.immediate { @MainActor in
            try await wall.sleep(until: Time.Instant(secondsSinceUnixEpoch: seconds), on: clock)
            woken.sleepers.append(number)
        }
    }

    @Test
    func `a sleep ends at the wall instant, and not before`() async throws {
        let (system, clock, woken) = (System(), Clock.Test(), Woken())
        let task = sleeper(1, until: 1_005, of: system, on: clock, into: woken)

        await system.advance(by: .seconds(4), clock)
        #expect(woken.sleepers.isEmpty)

        await system.advance(by: .seconds(1), clock)
        try await task.value
        #expect(woken.sleepers == [1])
        try clock.check()
    }

    @Test
    func `a wall set forward past the instant ends the sleep at the next check`() async throws {
        let (system, clock, woken) = (System(), Clock.Test(), Woken())
        let task = sleeper(1, until: 4_600, of: system, on: clock, into: woken)

        system.set(to: Time.Instant(secondsSinceUnixEpoch: 8_000))
        await clock.advance(by: .seconds(1))
        try await task.value
        #expect(woken.sleepers == [1])
        try clock.check()
    }

    @Test
    func `a wall set back keeps the sleeper until the wall reaches the instant again`() async throws {
        let (system, clock, woken) = (System(), Clock.Test(), Woken())
        let task = sleeper(1, until: 1_005, of: system, on: clock, into: woken)

        system.set(to: Time.Instant(secondsSinceUnixEpoch: 995))
        await system.advance(by: .seconds(9), clock)
        #expect(woken.sleepers.isEmpty)

        await system.advance(by: .seconds(1), clock)
        try await task.value
        #expect(woken.sleepers == [1])
        try clock.check()
    }

    @Test
    func `after the machine slept past the instant, one check ends the sleep`() async throws {
        let (system, clock, woken) = (System(), Clock.Test(), Woken())
        let task = sleeper(1, until: 4_600, of: system, on: clock, into: woken)

        system.set(to: Time.Instant(secondsSinceUnixEpoch: 29_800))
        #expect(woken.sleepers.isEmpty)

        await clock.advance(by: .seconds(1))
        try await task.value
        #expect(woken.sleepers == [1])
    }

    @Test
    func `an instant that has passed ends at once, without the pacing clock`() async throws {
        let (system, clock) = (System(), Clock.Test())

        try await system.wall.sleep(until: system.now, on: clock)
        try await system.wall.sleep(until: Time.Instant(secondsSinceUnixEpoch: 1), on: clock)

        try clock.check()
    }

    @Test
    func `two sleepers end in the order of their instants`() async throws {
        let (system, clock, woken) = (System(), Clock.Test(), Woken())
        let later = sleeper(2, until: 1_003, of: system, on: clock, into: woken)
        let earlier = sleeper(1, until: 1_002, of: system, on: clock, into: woken)

        await system.advance(by: .seconds(1), clock)
        await system.advance(by: .seconds(1), clock)
        try await earlier.value
        #expect(woken.sleepers == [1])

        await system.advance(by: .seconds(1), clock)
        try await later.value
        #expect(woken.sleepers == [1, 2])
    }

    @Test
    func `a cancelled sleep throws and leaves no sleeper behind`() async throws {
        let (system, clock, woken) = (System(), Clock.Test(), Woken())
        let task = sleeper(1, until: 4_600, of: system, on: clock, into: woken)

        task.cancel()

        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(woken.sleepers.isEmpty)
        try clock.check()
    }

    @Test
    func `a sleep that begins cancelled throws, though its instant has passed`() async {
        let system = System()
        let wall = system.wall
        let task = Task { @MainActor in
            unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
            try await wall.sleep(until: system.now, on: Clock.Test())
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test(.bug("https://github.com/rule-codes/Issues/issues/426"))
    func `a short sleep on the system's clock ends after its instant`() async throws {
        let start = ContinuousClock.now
        let wall = Clock.Wall(read: {
            Time.Instant(secondsSinceUnixEpoch: 0).advanced(by: start.duration(to: .now))
        })
        let instant = Time.Instant(secondsSinceUnixEpoch: 0).advanced(by: .milliseconds(30))

        try await wall.sleep(until: instant, on: ContinuousClock(), checking: try #require(Clock.Wall.Interval(.milliseconds(10))))

        #expect(wall.now >= instant)
    }
}
