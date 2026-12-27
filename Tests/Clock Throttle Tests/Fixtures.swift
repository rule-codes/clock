#if Throttle
    import Clock_Concurrency
    import Time

    extension Clock.Immediate {
        static var ending: Clock.Immediate {
            Clock.Immediate(now: Instant(Time.Instant(secondsSinceUnixEpoch: .max)))
        }
    }

    struct Waking: Clock.`Protocol` {
        let clock = Clock.Immediate()

        var now: Clock.Immediate.Instant { clock.now }

        func sleep(until deadline: Clock.Immediate.Instant, tolerance: Swift.Duration?) async throws {
            throw CancellationError()
        }
    }
#endif
