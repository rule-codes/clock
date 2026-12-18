import Clock_Concurrency
import Foundation
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct `Clock.Nonsending.within Tests` {
    enum Cut: Swift.Error { case cut }

    struct Reader: ~Copyable {
        var reads = 0

        mutating func wait(on clock: Clock.Test) async throws(Cut) {
            reads += 1
            do { try await clock.sleep(for: .seconds(100)) } catch { throw .cut }
        }
    }

    @TaskLocal static var mark = 0

    @Test
    func `at the deadline the work is cancelled, and it has stopped when the scope returns`() async throws {
        let clock = Clock.Test()
        let task = Task.immediate { @MainActor () -> (Int, Clock.Interruption<Cut>?) in
            var reader = Reader()
            do throws(Clock.Interruption<Cut>) {
                try await clock.within(.seconds(5)) { () async throws(Cut) in try await reader.wait(on: clock) }
                return (reader.reads, nil)
            } catch {
                #expect(!Task.isCancelled)
                reader.reads += 1
                return (reader.reads, error)
            }
        }
        await clock.advance(by: .seconds(5))
        let (reads, error) = await task.value
        #expect(reads == 2)
        #expect(error == Clock.Interruption.expired(Cut.cut))
        try clock.check()
    }

    @Test
    func `work that ends first gives its value, and no sleep stays behind`() async throws {
        let clock = Clock.Test()
        let reader = try await clock.within(.seconds(5)) { () async throws(Cut) in
            MainActor.assertIsolated()
            return Reader(reads: 7)
        }
        #expect(reader.reads == 7)
        try clock.check()
    }

    @Test
    func `a failure before the deadline stays the work's own`() async throws {
        let clock = Clock.Test()
        await #expect(throws: Clock.Interruption.failed(Cut.cut)) {
            try await clock.within(.seconds(5)) { () async throws(Cut) in throw .cut }
        }
        try clock.check()
    }

    @Test
    func `a cancelled caller cancels the work, and that is not an expiry`() async throws {
        let clock = Clock.Test()
        let task = Task.immediate { @MainActor () -> Clock.Interruption<Cut>? in
            var reader = Reader()
            do throws(Clock.Interruption<Cut>) {
                try await clock.within(.seconds(5)) { () async throws(Cut) in try await reader.wait(on: clock) }
                return nil
            } catch {
                return error
            }
        }
        await clock.advance(by: .seconds(1))
        task.cancel()
        #expect(await task.value == Clock.Interruption.failed(Cut.cut))
        try clock.check()
    }

    @Test
    func `a deadline that has passed starts the work cancelled`() async throws {
        let clock = Clock.Test()
        let cancelled = try await clock.within(.at(clock.now)) { () async throws(Cut) in Task.isCancelled }
        #expect(cancelled)
    }

    @Test
    func `without a deadline the work runs in the caller's own task`() async throws {
        let value = try await Clock.Test().within(.never) { () async throws(Cut) in 3 }
        #expect(value == 3)
    }

    @Test
    func `the work sees the caller's task-local values`() async throws {
        let mark = try await Self.$mark.withValue(7) {
            try await Clock.Test().within(.seconds(5)) { () async throws(Cut) in Self.mark }
        }
        #expect(mark == 7)
    }

    @Test
    func `work that ignores cancellation delays the return until it has stopped`() async throws {
        let clock = Clock.Test()
        let ended = Ended()
        let task = Task.immediate { @MainActor () -> Clock.Interruption<Cut>? in
            do throws(Clock.Interruption<Cut>) {
                try await clock.within(.seconds(5)) { () async throws(Cut) in
                    await withCheckedContinuation { ended.hold($0) }
                    ended.set()
                }
                return nil
            } catch {
                #expect(ended.value)
                return error
            }
        }
        await clock.advance(by: .seconds(5))
        ended.release()
        #expect(await task.value == nil)
        #expect(ended.value)
    }
}

private final class Ended: @unchecked Sendable {
    private let lock = NSLock()
    private var flag = false
    var value: Bool { lock.withLock { flag } }
    private var held: CheckedContinuation<Void, Never>?
    func set() { lock.withLock { flag = true } }
    private var released = false
    func hold(_ continuation: CheckedContinuation<Void, Never>) {
        let now = lock.withLock { () -> Bool in
            if !released { held = continuation }
            return released
        }
        if now { continuation.resume() }
    }
    func release() {
        let waiting = lock.withLock { () -> CheckedContinuation<Void, Never>? in
            released = true
            return held
        }
        waiting?.resume()
    }
}
