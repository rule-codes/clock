import Clock_Concurrency
import Testing

@MainActor
@Suite
struct `Clock.Nonsending Tests` {
    final class Passes {
        var count = 0
    }

    @Test
    func `a pass that says more waits is followed at once, and any other after the interval`() async throws {
        let clock = Clock.Test()
        let passes = Passes()
        let task = Task.immediate { @MainActor in
            await clock.run(every: .seconds(5)) {
                passes.count += 1
                return passes.count < 3
            }
        }
        #expect(passes.count == 3)
        await clock.advance(by: .seconds(4))
        #expect(passes.count == 3)
        await clock.advance(by: .seconds(1))
        #expect(passes.count == 4)
        task.cancel()
        await task.value
        try clock.check()
    }

    @Test
    func `a cancelled task makes no pass`() async {
        let clock = Clock.Test()
        let passes = Passes()
        let task = Task { @MainActor in
            await clock.run(every: .seconds(5)) {
                passes.count += 1
                return true
            }
        }
        task.cancel()
        await task.value
        #expect(passes.count == 0)
    }
}
