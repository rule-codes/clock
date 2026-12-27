#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Clock_Concurrency
    import Tagged
    import Testing
    import Time

    extension Allocations {

        // CEILING: The work and the sleep to the deadline run as two child tasks of a task group, each with its own storage; the deadline is past `now`, which the warm-up run moves on.
        @Test
        func `Clock.Protocol.within(_:isolation:_:) before its deadline`() {
            let clock = Clock.Immediate()
            Self.record("Clock.Protocol.within(_: Clock.Deadline<Instant>, isolation: (any Actor)?, _: () async throws(Failure) -> Value)", expected: 15) {
                do { Benchmark.consume(try await clock.within(.at(clock.now.advanced(by: .seconds(1)))) { 1 }) } catch {}
            }
        }

        // CEILING: The deadline is asked for in the same child task that sleeps until it, beside the one that runs the work.
        @Test
        func `Clock.Protocol.within(deadline:isolation:work:) with no deadline`() {
            let clock = Clock.Immediate()
            Self.record("Clock.Protocol.within(deadline:isolation:work:)", expected: 15) {
                do { Benchmark.consume(try await clock.within(deadline: { .never }, work: { 1 })) } catch {}
            }
        }

        // CEILING: The limit becomes a deadline and runs the same two child tasks as the deadline scope.
        @Test
        func `Clock.Protocol.within(_:isolation:_:) within a limit`() {
            let clock = Clock.Immediate()
            Self.record("Clock.Protocol.within(_: Duration, isolation: (any Actor)?, _: () async throws(Failure) -> Value)", expected: 16) {
                do { Benchmark.consume(try await clock.within(.seconds(1)) { 1 }) } catch {}
            }
        }
    }
#endif
