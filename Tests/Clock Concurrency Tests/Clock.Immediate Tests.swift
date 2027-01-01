import Clock_Concurrency
import Standard_Library_Extensions_Test_Support
import Testing
import Time

enum `Clock.Immediate Tests` {}

extension `Clock.Immediate Tests` {
    @Suite(.hang)
    struct `Clock.Immediate` {
        @Test
        func `sleeping until a deadline adopts that deadline as now`() async throws {
            let clock = Clock.Immediate()
            let deadline = clock.now.advanced(by: .seconds(5))

            try await clock.sleep(until: deadline)

            #expect(clock.now == deadline)
        }

        @Test
        func `a cancelled sleep throws and leaves now where it is`() async {
            let clock = Clock.Immediate()
            let start = clock.now
            let task = Task {
                unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                try await clock.sleep(for: .seconds(5))
            }
            await #expect(throws: CancellationError.self) { try await task.value }
            #expect(clock.now == start)
        }

        @Test
        func `a fresh clock reports the instant it was created with`() {
            let start = Clock.Immediate.Instant(Time.Instant(secondsSinceUnixEpoch: 0)).advanced(
                by: .nanoseconds(0)
            ).advanced(by: .seconds(3))
            let clock = Clock.Immediate(now: start)

            #expect(clock.now == start)
        }

        @Test
        func `sleeping for an earlier deadline never moves now backwards`() async throws {
            let clock = Clock.Immediate(
                now: Clock.Immediate.Instant(Time.Instant(secondsSinceUnixEpoch: 0)).advanced(
                    by: .nanoseconds(10)
                )
            )

            try await clock.sleep(
                until: Clock.Immediate.Instant(Time.Instant(secondsSinceUnixEpoch: 0)).advanced(
                    by: .nanoseconds(5)
                )
            )

            #expect(
                clock.now
                    == Clock.Immediate.Instant(Time.Instant(secondsSinceUnixEpoch: 0)).advanced(
                        by: .nanoseconds(10)
                    )
            )
        }
    }
}
