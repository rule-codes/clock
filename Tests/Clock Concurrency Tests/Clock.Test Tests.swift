import Clock_Concurrency
import Testing

enum `Clock.Test Tests` {}

extension `Clock.Test Tests` {
    @Suite
    struct `Clock.Test` {
        enum Reach: CaseIterable, Sendable {
            case direct, existential, erased
        }

        @MainActor
        @Test(arguments: Reach.allCases)
        func `advancing runs each woken sleeper on its actor until it sleeps again`(_ reach: Reach) async {
            for _ in 0..<100 {
                let test = Clock.Test()
                let ticks = Ticks()
                let task: Task<Void, any Swift.Error>
                switch reach {
                case .direct:
                    task = Task.immediate { @MainActor in
                        for _ in 0..<3 {
                            try await test.sleep(for: .milliseconds(140))
                            ticks.count += 1
                        }
                    }

                case .existential, .erased:
                    let clock: any Clock.Nonsending<Swift.Duration> = reach == .erased ? Clock.`Any`(test) : test
                    task = Task.immediate { @MainActor in
                        for _ in 0..<3 {
                            try await clock.sleep(for: .milliseconds(140))
                            ticks.count += 1
                        }
                    }
                }
                await test.advance(by: .milliseconds(140))
                #expect(ticks.count == 1)
                await test.advance(by: .milliseconds(140))
                #expect(ticks.count == 2)
                await test.run()
                #expect(ticks.count == 3)
                task.cancel()
            }
        }

        /// Upstream's test (pointfreeco/swift-clocks#62): `sleep(until:tolerance:)` through a generic clock takes the
        /// caller's actor, so one advance wakes a thousand sleeps one after another.
        @MainActor
        @Test
        func `sleep(until:tolerance:) captures the caller's isolation`() async throws {
            let test = Clock.Test()
            let sleeper = Sleeper()
            let task = Task.immediate { try await sleeper.sleep(on: test, times: 1_000) }
            await test.suspended()
            await test.advance(by: .seconds(1_000))
            #expect(await sleeper.count == 1_000)
            try await task.value
        }

        /// A call without `isolation:` through `some Clock.Nonsending` wakes on the caller's actor: each advance
        /// returns once the woken sleeper has counted and slept again.
        @MainActor
        @Test(arguments: Reach.allCases)
        func `sleep(until:tolerance:) through some Clock.Nonsending wakes on the caller's actor`(_ reach: Reach) async {
            for _ in 0..<100 {
                let test = Clock.Test()
                let sleeper = Sleeper()
                let task: Task<Void, any Swift.Error>
                switch reach {
                case .direct:
                    task = Task.immediate { try await sleeper.sleep(on: test, times: 3) }

                case .existential:
                    let clock: any Clock.Nonsending<Swift.Duration> = test
                    task = Task.immediate { try await sleeper.sleep(on: clock, times: 3) }

                case .erased:
                    let clock = Clock.`Any`(test)
                    task = Task.immediate { try await sleeper.sleep(on: clock, times: 3) }
                }
                await test.suspended()
                await test.advance(by: .seconds(1))
                #expect(await sleeper.count == 1)
                await test.advance(by: .seconds(1))
                #expect(await sleeper.count == 2)
                await test.run()
                #expect(await sleeper.count == 3)
                task.cancel()
            }
        }

        @MainActor
        @Test
        func `a sleep until now returns at once`() async throws {
            let test = Clock.Test()
            let ticks = Ticks()
            let task = Task.immediate { @MainActor in
                try await test.sleep(until: test.now)
                ticks.count += 1
            }
            #expect(ticks.count == 1)
            #expect(throws: Never.self) { try test.checkSuspension() }
            task.cancel()
            _ = await task.result
        }
    }
}

@MainActor
final class Ticks {
    var count = 0
}

/// Sleeps on an actor of its own, through `some Clock.Nonsending`, with `sleep(until:tolerance:)`.
actor Sleeper {
    var count = 0

    func sleep(on clock: some Clock.Nonsending<Swift.Duration>, times: Int) async throws {
        for _ in 0..<times {
            try await clock.sleep(until: clock.now.advanced(by: .seconds(1)), tolerance: nil)
            count += 1
        }
    }
}

extension Clock.Test {
    /// Returns once some sleep is waiting on the clock.
    func suspended() async {
        while true {
            do {
                try checkSuspension()
            } catch {
                return
            }
            await Task.yield()
        }
    }
}
