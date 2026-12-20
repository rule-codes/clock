import Clock_Concurrency
import Testing

enum `Clock.Test Tests` {}

extension `Clock.Test Tests` {
    @Suite(.timeLimit(.minutes(1)))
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

        @MainActor
        @Test
        func `sleep(until:tolerance:) captures the caller's isolation`() async throws {
            let test = Clock.Test()
            let sleeper = Sleeper()
            let task = await sleeper.start(on: test, times: 1_000)
            await test.advance(by: .seconds(1_000))
            #expect(await sleeper.count == 1_000)
            await task.value
        }

        @MainActor
        @Test(arguments: Reach.allCases)
        func `sleep(until:tolerance:) through some Clock.Nonsending wakes on the caller's actor`(_ reach: Reach) async {
            for _ in 0..<100 {
                let test = Clock.Test()
                let sleeper = Sleeper()
                let task: Task<Void, Never>
                switch reach {
                case .direct:
                    task = await sleeper.start(on: test, times: 3)

                case .existential:
                    let clock: any Clock.Nonsending<Swift.Duration> = test
                    task = await sleeper.start(on: clock, times: 3)

                case .erased:
                    task = await sleeper.start(on: Clock.`Any`(test), times: 3)
                }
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
            #expect(throws: Never.self) { try test.check() }
            task.cancel()
            _ = await task.result
        }
    }
}

@MainActor
final class Ticks {
    var count = 0
}

actor Sleeper {
    var count = 0

    func start(on clock: some Clock.Nonsending<Swift.Duration>, times: Int) -> Task<Void, Never> {
        Task.immediate { [self] in
            await sleep(on: clock, times: times)
        }
    }

    func sleep(on clock: some Clock.Nonsending<Swift.Duration>, times: Int) async {
        for _ in 0..<times {
            do {
                try await clock.sleep(until: clock.now.advanced(by: .seconds(1)), tolerance: nil)
            } catch {
                return
            }
            count += 1
        }
    }
}
