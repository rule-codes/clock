#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Clock_Concurrency
    import Testing
    import Time

    extension Allocations {

        // CEILING: The clock is one instance, and it keeps the closure that holds the fixed instant.
        @Test
        func `Clock.Wall.init(fixed:) keeps an instance and its closure`() {
            let instant = Time.Instant(secondsSinceUnixEpoch: 0)
            Self.record("Clock.Wall.init(fixed:)", expected: 2) {
                Benchmark.consume(Clock.Wall(fixed: instant))
            }
        }
    }
#endif
