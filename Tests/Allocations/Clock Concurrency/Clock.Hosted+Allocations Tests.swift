#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Clock_Concurrency
    import Testing

    extension Allocations {

        // CEILING: The host is handed a wake that holds the continuation, and the runtime checks that continuation with an object of its own.
        @Test
        func `Clock.Hosted.sleep(until:tolerance:) on a host whose timer fires at once`() {
            let clock = Clock.Hosted(elapsed: { .zero }, schedule: { _, wake in wake() })
            let deadline = clock.now.advanced(by: .seconds(1))
            Self.record("Clock.Hosted.sleep(until:tolerance:)", expected: 2) {
                do { try await clock.sleep(until: deadline) } catch {}
            }
        }
    }
#endif
