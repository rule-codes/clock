#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Clock_Concurrency
    import Tagged
    import Testing
    import Time

    extension Allocations {

        // CEILING: The work and the sleep to the deadline run as two child tasks of a task group, each with its own storage.
        @Test
        func `Clock.Nonsending.within(_:isolation:_:) before its deadline`() {
            let clock = Clock.Immediate()
            let instant = Clock.Immediate.Instant(Time.Instant(secondsSinceUnixEpoch: 1))
            Self.record("Clock.Nonsending.within(_: Clock.Deadline<Instant>, isolation: (any Actor)?, _: () async throws(Failure) -> Value)", expected: 10) {
                do { Benchmark.consume(try await clock.within(.at(instant)) { 1 }) } catch {}
            }
        }
    }
#endif
