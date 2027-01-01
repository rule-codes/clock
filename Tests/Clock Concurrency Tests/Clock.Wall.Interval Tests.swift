import Clock_Concurrency
import Standard_Library_Extensions_Test_Support
import Testing
import Time

@MainActor
@Suite(.hang)
struct `Clock.Wall.Interval Tests` {
    @Test
    func `an interval is longer than zero`() {
        #expect(Clock.Wall.Interval(.zero) == nil)
        #expect(Clock.Wall.Interval(.nanoseconds(-1)) == nil)
        #expect(Clock.Wall.Interval(.nanoseconds(1))?.duration == .nanoseconds(1))
        #expect(Clock.Wall.Interval.second.duration == .seconds(1))
    }

    @Test
    func `a sleep paced by a clock at its last instant stops`() async {
        await #expect(processExitsWith: .failure) {
            let origin = Time.Instant(secondsSinceUnixEpoch: 0)
            try await Clock.Wall(fixed: origin).sleep(until: origin.advanced(by: .seconds(1)), on: Clock.Immediate.ending)
        }
    }

    @Test
    func `a sleep checks the wall when the stated interval is over, and not before`() async throws {
        let (system, clock, woken) = (`Clock.Wall Tests`.System(), Clock.Test(), `Clock.Wall Tests`.Woken())
        let interval = try #require(Clock.Wall.Interval(.seconds(5)))
        let task = Task.immediate { @MainActor in
            try await system.wall.sleep(until: Time.Instant(secondsSinceUnixEpoch: 4_600), on: clock, checking: interval)
            woken.sleepers.append(1)
        }
        system.set(to: Time.Instant(secondsSinceUnixEpoch: 8_000))
        await clock.advance(by: .seconds(4))
        #expect(woken.sleepers.isEmpty)
        await clock.advance(by: .seconds(1))
        try await task.value
        #expect(woken.sleepers == [1])
    }
}
