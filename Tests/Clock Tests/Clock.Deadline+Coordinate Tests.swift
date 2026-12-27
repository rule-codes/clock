import Clock
import Testing

private enum Session {}

@Test func `Coordinate deadlines measure the time left from their offset`() {
    let origin = Clock.Instant<Session>(offset: .seconds(7))
    let deadline = Clock.Deadline<Clock.Instant<Session>>.after(.seconds(3), from: origin)
    #expect(deadline.instant == Clock.Instant<Session>(offset: .seconds(10)))
    #expect(deadline.remaining(at: origin) == .seconds(3))
    #expect(deadline.hasExpired(at: Clock.Instant<Session>(offset: .seconds(10))))
}

@Test func `Coordinate deadlines clamp elapsed time at zero`() {
    let origin = Clock.Instant<Session>(offset: .seconds(7))
    let past = Clock.Deadline<Clock.Instant<Session>>.after(.seconds(-1), from: origin)
    let never = Clock.Deadline<Clock.Instant<Session>>.never
    #expect(past.remaining(at: origin) == .zero)
    #expect(past.remaining(at: Clock.Instant<Session>(offset: .seconds(6))) == .zero)
    #expect(never.remaining(at: origin) == nil)
}

@Test func `A deadline past the last instant is never, and one before the first has passed at every instant`() {
    typealias Instant = Clock.Instant<Session>
    let last = Instant(offset: .init(attoseconds: .max))
    let first = Instant(offset: .init(attoseconds: .min))
    let step = Swift.Duration(attoseconds: 1)
    #expect(Clock.Deadline<Instant>.after(.zero, from: last) == .at(last))
    #expect(Clock.Deadline<Instant>.after(step, from: last) == .never)
    #expect(Clock.Deadline<Instant>.after(.zero, from: first) == .at(first))
    #expect(Clock.Deadline<Instant>.after(.zero - step, from: first).hasExpired(at: first))
}

@Test func `The time left is nil only where no duration holds it`() {
    typealias Instant = Clock.Instant<Session>
    let deadline = Clock.Deadline<Instant>.at(Instant(offset: .init(attoseconds: .max)))
    #expect(deadline.remaining(at: .reference) == Swift.Duration(attoseconds: .max))
    #expect(deadline.remaining(at: Instant(offset: .init(attoseconds: -1))) == nil)
}

@Test func `Sums and differences that fit are exact`() {
    typealias Instant = Clock.Instant<Session>
    let limit = Int128.max / 2
    let values = [0, 1, limit - 1, limit] + (1...100).map { limit / $0 - $0 }
    for (from, by) in zip(values, values.reversed()) {
        let (origin, duration) = (Swift.Duration(attoseconds: from), Swift.Duration(attoseconds: by))
        let deadline = Clock.Deadline<Instant>.after(duration, from: Instant(offset: origin))
        #expect(deadline.instant?.offset == origin + duration)
        #expect(deadline.remaining(at: Instant(offset: origin)) == duration)
    }
}
