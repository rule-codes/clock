#if Throttle
    import Clock_Concurrency
    import Time

    extension Clock.Immediate {
        static var ending: Clock.Immediate {
            Clock.Immediate(now: Instant(Time.Instant(secondsSinceUnixEpoch: .max)))
        }
    }

    struct Reporting: Clock.`Protocol` {
        let sleeping: AsyncStream<Void>.Continuation
        let clock = Clock.Test()

        var now: Clock.Test.Instant { clock.now }

        func sleep(until deadline: Clock.Test.Instant, tolerance: Swift.Duration?) async throws {
            sleeping.yield()
            try await clock.sleep(until: deadline, tolerance: tolerance)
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
