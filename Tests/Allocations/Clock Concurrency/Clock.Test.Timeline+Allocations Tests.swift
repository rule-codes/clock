#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Clock_Concurrency
    import Testing

    extension Allocations {

        // CEILING: An insert keeps its element in the timeline's array: into an empty timeline that is one buffer.
        @Test
        func `Clock.Test.Timeline.insert(_:at:) into an empty timeline`() {
            Self.record("Clock.Test.Timeline.insert(_:at:)", expected: 1) {
                var timeline = Clock.Test.Timeline<Int, Int>(now: 0)
                Benchmark.consume(timeline.insert(1, at: 1))
            }
        }
    }
#endif
