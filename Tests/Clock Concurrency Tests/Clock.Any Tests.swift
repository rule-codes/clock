import Clock_Concurrency
import Testing

@Suite(.timeLimit(.minutes(1)))
struct `Clock.Any Tests` {
    @Test
    func `the resolution is that of the wrapped clock, and zero when it states none`() {
        #expect(Clock.`Any`(ContinuousClock()).minimumResolution == ContinuousClock().minimumResolution)
        #expect(Clock.`Any`(Clock.Immediate()).minimumResolution == .zero)
    }

    @Test
    func `an instant is before every later one, and not before itself`() {
        let start = Clock.`Any`(Clock.Immediate()).now
        #expect(start < start.advanced(by: .nanoseconds(1)))
        #expect(!(start < start))
        #expect(!(start.advanced(by: .nanoseconds(1)) < start))
    }

    @Test
    func `a clock that is not a Clock.Protocol is erased, and sleeps until the instant at the offset`() async {
        let clock = Refusing()
        let erased = Clock.`Any`(clock)
        #expect(erased.minimumResolution == .nanoseconds(7))
        let refusal = await #expect(throws: Refusing.Refusal.self) {
            try await erased.sleep(until: erased.now.advanced(by: .seconds(3)), tolerance: nil)
        }
        #expect(refusal?.deadline == clock.now.advanced(by: .seconds(3)))
    }

    @Test
    func `an instant that the duration cannot hold stops`() async {
        await #expect(processExitsWith: .success) {
            let start = Clock.`Any`(Clock.Immediate()).now
            _ = start.advanced(by: Swift.Duration(attoseconds: .max)).duration(to: start)
        }
        await #expect(processExitsWith: .failure) {
            let start = Clock.`Any`(Clock.Immediate()).now
            _ = start.advanced(by: Swift.Duration(attoseconds: .max)).advanced(by: Swift.Duration(attoseconds: 1))
        }
        await #expect(processExitsWith: .failure) {
            let start = Clock.`Any`(Clock.Immediate()).now
            _ = start.advanced(by: Swift.Duration(attoseconds: .min)).duration(to: start)
        }
    }

    @Test
    func `a sleep until an instant that the wrapped clock cannot name stops`() async {
        await #expect(processExitsWith: .success) {
            let (first, second) = (Clock.`Any`(Clock.Immediate.ending), Clock.`Any`(Ending()))
            try await first.sleep(until: first.now.advanced(by: .milliseconds(999)))
            try await second.sleep(until: second.now.advanced(by: .milliseconds(999)))
        }
        await #expect(processExitsWith: .failure) {
            let clock = Clock.`Any`(Clock.Immediate.ending)
            try await clock.sleep(until: clock.now.advanced(by: .seconds(1)))
        }
        await #expect(processExitsWith: .failure) {
            let clock = Clock.`Any`(Ending())
            try await clock.sleep(until: clock.now.advanced(by: .seconds(1)))
        }
    }
}

private struct Refusing: _Concurrency.Clock {
    struct Refusal: Swift.Error {
        let deadline: ContinuousClock.Instant
    }

    let now = ContinuousClock.now
    let minimumResolution = Duration.nanoseconds(7)

    func sleep(until deadline: ContinuousClock.Instant, tolerance: Duration?) async throws {
        throw Refusal(deadline: deadline)
    }
}
