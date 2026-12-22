#if Dependency && hasFeature(Embedded)
    import Clock_Concurrency
    import Tagged
    import Time
    import _Concurrency

    extension Clock {
        struct Unimplemented: Clock.Nonsending, Sendable {}
    }

    extension Clock.Unimplemented {
        typealias Instant = Tagged<Self, Time.Instant>

        var now: Instant { .init(Time.Instant(secondsSinceUnixEpoch: 0)) }

        nonisolated(nonsending)
            func sleep(
                until deadline: Instant,
                tolerance: Swift.Duration? = nil
            ) async throws
        {
            preconditionFailure(
                """
                Unimplemented clock sleep was invoked. This indicates a code path \
                that was not expected to use time-based functionality.
                """
            )
        }
    }
#endif
