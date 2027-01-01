import Clock_Concurrency
import Standard_Library_Extensions_Test_Support
import Testing

@MainActor
@Suite(.hang)
struct `Clock.Protocol.within Tests` {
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
    func `a sleep that the clock breaks off is no expiry, whichever ends first`() async {
        for hops in 0..<100 {
            await #expect(throws: Clock.Interruption.failed(Cut.cut)) {
                try await Breaking().within(.seconds(5)) { () async throws(Cut) in
                    for _ in 0..<hops { await #expect(throws: Breaking.Broken.self) { try await Breaking().sleep(for: .seconds(5)) } }
                    throw .cut
                }
            }
        }
    }

    @Test
    @concurrent
    func `work that never suspends is cancelled at the deadline too`() async {
        let clock = Clock.Test()
        await #expect(throws: Clock.Interruption.expired(Cut.cut)) {
            try await clock.within(.seconds(5)) { () async throws(Cut) in
                while !Task.isCancelled { await clock.advance(by: .seconds(1)) }
                throw .cut
            }
        }
    }

    @Test
    func `a limit that starts later runs from its start, not from the call`() async throws {
        let clock = Clock.Test()
        let begun = clock.now
        let (started, start) = AsyncStream<Void>.makeStream()
        let (stated, state) = AsyncStream<Void>.makeStream()
        let task = Task.immediate { @MainActor () -> (Clock.Interruption<Cut>?, Clock.Test.Instant) in
            var reader = Reader()
            do throws(Clock.Interruption<Cut>) {
                try await clock.within(
                    deadline: {
                        for await _ in started { break }
                        let deadline = clock.now.advanced(by: .seconds(5))
                        state.yield()
                        return .at(deadline)
                    },
                    work: { () async throws(Cut) in try await reader.wait(on: clock) }
                )
                return (nil, clock.now)
            } catch {
                return (error, clock.now)
            }
        }
        await clock.advance(by: .seconds(20))
        start.yield()
        for await _ in stated { break }
        await clock.advance(by: .seconds(5))
        let (error, ended) = await task.value
        #expect(error == Clock.Interruption.expired(Cut.cut))
        #expect(ended == begun.advanced(by: .seconds(25)))
        try clock.check()
    }

    @Test
    func `a later deadline that is never leaves the work its own end`() async throws {
        let clock = Clock.Test()
        let (stated, state) = AsyncStream<Void>.makeStream()
        let cancelled = try await clock.within(
            deadline: {
                state.yield()
                return .never
            },
            work: { () async throws(Cut) in
                for await _ in stated { break }
                return Task.isCancelled
            }
        )
        #expect(!cancelled)
        try clock.check()
    }

    @Test
    func `without a deadline the work runs in the caller's own task`() async throws {
        let value = try await Clock.Test().within(.never) { () async throws(Cut) in 3 }
        #expect(value == 3)
    }

    @Test
    func `a deadline that the clock cannot name stops, stated at once or later`() async {
        await #expect(processExitsWith: .success) {
            let clock = Clock.`Any`(Clock.Immediate.ending)
            let deadline = clock.now.advanced(by: .milliseconds(999))
            await #expect(throws: Clock.Interruption<Cut>.self) { try await clock.within(.at(deadline), `Clock.Protocol.within Tests`.long) }
        }
        await #expect(processExitsWith: .failure) {
            let clock = Clock.`Any`(Clock.Immediate.ending)
            let deadline = clock.now.advanced(by: .seconds(1))
            try await clock.within(.at(deadline), `Clock.Protocol.within Tests`.long)
        }
        await #expect(processExitsWith: .failure) {
            let clock = Clock.`Any`(Clock.Immediate.ending)
            let deadline = clock.now.advanced(by: .seconds(1))
            try await clock.within(deadline: { .at(deadline) }, work: `Clock.Protocol.within Tests`.long)
        }
    }

    @Test
    func `a limit past the clock's last instant stops`() async {
        await #expect(processExitsWith: .failure) {
            try await Clock.Immediate.ending.within(.seconds(1), `Clock.Protocol.within Tests`.long)
        }
    }

    static func long() async throws(Cut) {
        do { try await Clock.Test().sleep(for: .seconds(1)) } catch { throw .cut }
    }

    @Test
    func `without a deadline a failure is the work's own`() async throws {
        await #expect(throws: Clock.Interruption.failed(Cut.cut)) {
            try await Clock.Test().within(.never) { () async throws(Cut) in throw .cut }
        }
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

@MainActor
private final class Ended {
    private(set) var value = false
    private var released = false
    private var held: CheckedContinuation<Void, Never>?

    func set() { value = true }

    func hold(_ continuation: CheckedContinuation<Void, Never>) {
        if released { continuation.resume() } else { held = continuation }
    }

    func release() {
        released = true
        held?.resume()
        held = nil
    }
}
