import Clock_Concurrency
import Time

extension Clock.Immediate {
    static var ending: Clock.Immediate {
        Clock.Immediate(now: Instant(Time.Instant(secondsSinceUnixEpoch: .max)))
    }
}

struct Ending: _Concurrency.Clock {
    let clock = Clock.Immediate.ending

    var now: Clock.Immediate.Instant { clock.now }
    var minimumResolution: Swift.Duration { .zero }

    func sleep(until deadline: Clock.Immediate.Instant, tolerance: Swift.Duration?) async throws {
        try await clock.sleep(until: deadline, tolerance: tolerance)
    }
}

struct Breaking: Clock.`Protocol` {
    struct Broken: Swift.Error {}

    var now: Clock.Immediate.Instant { Clock.Immediate.Instant(Time.Instant(secondsSinceUnixEpoch: 0)) }

    @concurrent
    func sleep(until deadline: Clock.Immediate.Instant, tolerance: Swift.Duration?) async throws {
        throw Broken()
    }
}
