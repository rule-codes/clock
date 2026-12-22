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
}
