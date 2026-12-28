import Clock_Concurrency
import Testing

@MainActor
@Suite
struct `Clock.Protocol Tests` {
    final class Passes {
        var count = 0
        var task: Task<Void, Never>?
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
    func `a sleep past the clock's last instant stops`() async {
        await #expect(processExitsWith: .success) {
            try await Clock.Immediate.ending.sleep(for: .milliseconds(999))
        }
        await #expect(processExitsWith: .failure) {
            try await Clock.Immediate.ending.sleep(for: .seconds(1))
        }
    }

    @Test
    func `a sleep of another clock's own duration past its last instant stops`() async {
        await #expect(processExitsWith: .success) {
            try await Ticking.ending.sleep(for: Ticking.Span(count: 0))
        }
        await #expect(processExitsWith: .failure) {
            try await Ticking.ending.sleep(for: Ticking.Span(count: 1))
        }
        await #expect(processExitsWith: .failure) {
            _ = try await Ticking.ending.within(Ticking.Span(count: 1)) { () async throws(CancellationError) in 0 }
        }
    }

    @Test
    func `an interval past the clock's last instant stops`() async {
        await #expect(processExitsWith: .failure) {
            await Clock.Immediate.ending.run(every: .seconds(1)) { false }
        }
    }

    @Test
    func `another clock's own interval is slept only after a pass that says no more waits, and a sleep that fails ends the passes`() async {
        let passes = Passes()
        await Ticking(now: Ticking.Instant(tick: 0)).run(every: Ticking.Span(count: -1)) {
            passes.count += 1
            return passes.count < 3
        }
        #expect(passes.count == 3)
    }

    @Test
    func `another clock's own interval that was slept is followed by a pass until the task is cancelled`() async {
        let passes = Passes()
        let task = Task { @MainActor in
            await Ticking(now: Ticking.Instant(tick: 0)).run(every: Ticking.Span(count: 1)) {
                passes.count += 1
                if passes.count == 3 { passes.task?.cancel() }
                return false
            }
        }
        passes.task = task
        await task.value
        #expect(passes.count == 3)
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
