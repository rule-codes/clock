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

        var now: ContinuousClock.Instant { ContinuousClock().now }

        func sleep(until deadline: ContinuousClock.Instant, tolerance: Swift.Duration?) async throws {
            sleeping.yield()
            try await ContinuousClock().sleep(until: deadline, tolerance: tolerance)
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
