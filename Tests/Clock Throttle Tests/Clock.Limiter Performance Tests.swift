#if Throttle
    import Clock_Throttle
    import Random
    import Throttle
    import Standard_Library_Extensions_Test_Support
    import Testing

    extension `Throttle Tests` {
        @Suite(.hang)
        struct Performance {}
    }

    extension `Throttle Tests`.Performance {
        static let keys = 1_000_000

        static var decisions: Int {
            #if DEBUG
                200_000
            #else
                8_000_000
            #endif
        }

        static func limits() throws(Throttle.Error) -> [Throttle] {
            try [Throttle(5, per: .seconds(60)), Throttle(100, per: .seconds(3600))]
        }

        static func report(_ name: String, _ count: Int, in elapsed: Swift.Duration) {
            let seconds = Double(elapsed.attoseconds) / 1e18
            let rate = (Double(count) / seconds).rounded()
            let each = (seconds / Double(count) * 1e9).rounded()
            print("benchmark: \(name): \(count) decisions in \(seconds) s: \(Int(rate)) decisions a second, \(Int(each)) ns each")
        }

        @Test(.bug("https://github.com/rule-codes/Issues/issues/426"))
        func `decisions a second by a limiter that holds a million keys, through its actor and a real clock`() async throws {
            for tasks in [1, 8] {
                let limiter = Clock.Limiter<UInt64, ContinuousClock>(try Self.limits(), clock: ContinuousClock())
                for key in Array(0..<UInt64(Self.keys)) { _ = await limiter.attempt(for: key) }
                #expect(await limiter.count == Self.keys)
                let share = Self.decisions / tasks
                let elapsed = await ContinuousClock().measure {
                    await withTaskGroup(of: Void.self) { group in
                        for task in Array(0..<tasks) {
                            group.addTask {
                                var dice = Random.Splitmix64(dice: UInt64(task))
                                for _ in 0..<share { _ = await limiter.attempt(for: UInt64.random(in: 0..<UInt64(Self.keys), using: &dice)) }
                            }
                        }
                    }
                }
                Self.report("limiter, 2 limits, \(Self.keys) keys, \(tasks) task(s)", share * tasks, in: elapsed)
            }
        }
    }
#endif
