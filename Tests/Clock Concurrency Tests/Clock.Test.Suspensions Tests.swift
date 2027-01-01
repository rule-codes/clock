import Clock_Concurrency
import Standard_Library_Extensions_Test_Support
import Testing

enum `Clock.Test.Suspensions Tests` {}

extension `Clock.Test.Suspensions Tests` {
    @Suite(.hang)
    struct `Clock.Test.Suspensions` {
        @MainActor
        final class Log {
            var woken: [Int] = []
        }

        @MainActor
        @Test
        func `an advance wakes the sleeps of any instant in deadline order, each on its actor`() async {
            let suspensions = Clock.Test.Suspensions<Int>(now: 0)
            let log = Log()
            let tasks = [3, 1, 2, 5].map { deadline in
                Task.immediate { @MainActor in
                    try await suspensions.wait(until: deadline)
                    log.woken.append(deadline)
                }
            }

            #expect(suspensions.next == 1)
            await suspensions.advance(to: 3)
            #expect(log.woken == [1, 2, 3])
            #expect(suspensions.now == 3)
            #expect(suspensions.next == 5)
            #expect(throws: Clock.Test.Suspension.Error.self) { try suspensions.check() }

            await suspensions.advance(to: 5)
            #expect(log.woken == [1, 2, 3, 5])
            #expect(suspensions.isEmpty)
            for task in tasks { _ = await task.result }
        }

        @MainActor
        @Test
        func `a wait decides from now whether it returns at once, and waits at or before now when it does not`() async throws {
            let suspensions = Clock.Test.Suspensions<Int>(now: 4)

            try await suspensions.wait(until: 4) { now in now >= 4 }
            #expect(suspensions.isEmpty)

            let log = Log()
            let task = Task.immediate { @MainActor in
                try await suspensions.wait(until: 4)
                log.woken.append(4)
            }
            #expect(suspensions.next == 4)
            await suspensions.advance(to: 2)
            #expect(log.woken.isEmpty)
            await suspensions.advance(to: 4)
            #expect(log.woken == [4])
            #expect(suspensions.now == 4)
            try await task.value
        }

        @Test
        func `an advance wakes a wait that no actor isolates`() async throws {
            let suspensions = Clock.Test.Suspensions<Int>(now: 0)
            let (entered, entry) = AsyncStream<Void>.makeStream()
            let task = Task { @concurrent in
                try await suspensions.wait(until: 1) { _ in
                    entry.finish()
                    return false
                }
            }
            for await _ in entered {}

            await suspensions.advance(to: 1)
            #expect(suspensions.isEmpty)
            try await task.value
        }

        @MainActor
        @Test
        func `a cancelled wait is withdrawn and throws`() async {
            let suspensions = Clock.Test.Suspensions<Int>(now: 0)
            let task = Task.immediate { @MainActor in
                try await suspensions.wait(until: 1)
            }
            #expect(!suspensions.isEmpty)
            task.cancel()
            #expect(suspensions.isEmpty)
            await #expect(throws: CancellationError.self) { try await task.value }
        }
    }
}
