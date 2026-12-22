#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Clock_Concurrency
    import Testing

    private actor Waiter {
        func wait(on suspensions: Clock.Test.Suspensions<Int>) async {
            do { try await suspensions.wait(until: 1) { _ in true } } catch {}
        }
    }

    extension Allocations {

        // CEILING: A checked continuation keeps one instance, which reports a second resume.
        @Test(.timeLimit(.minutes(1)))
        func `Clock.Test.Suspensions.wait(until:unless:) on a due deadline`() {
            let suspensions = Clock.Test.Suspensions<Int>(now: 0)
            let waiter = Waiter()
            Self.record("Clock.Test.Suspensions.wait(until:unless:)", expected: 1) {
                await waiter.wait(on: suspensions)
            }
        }
    }
#endif
