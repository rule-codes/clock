#if Throttle
    import Clock_Concurrency
    import Clock_Throttle
    import Throttle
    import Standard_Library_Extensions_Test_Support
    import Testing

    enum `Throttle Tests` {}

    extension `Throttle Tests` {
        @Suite(.hang)
        struct `A limiter shares a table between tasks, and waits` {}
    }

    extension `Throttle Tests`.`A limiter shares a table between tasks, and waits` {
        @Test
        func `of attempts that arrive together, only the burst is admitted`() async throws {
            let limiter = Clock.Limiter<Int, Clock.Test>([try Throttle(1, per: .seconds(3600), burst: 100)], clock: Clock.Test())
            let admitted = await withTaskGroup(of: Int.self) { group in
                for _ in 0..<64 {
                    group.addTask {
                        var admitted = 0
                        for _ in 0..<50 where await limiter.attempt(for: 7).admitted { admitted += 1 }
                        return admitted
                    }
                }
                return await group.reduce(0, +)
            }
            #expect(admitted == 100)
            #expect(await limiter.count == 1)
        }

        @MainActor
        @Test
        func `a caller that waits is admitted at the retry instant, and not before`() async throws {
            let clock = Clock.Test()
            let limiter = Clock.Limiter<String, Clock.Test>([try Throttle(1, per: .seconds(1))], clock: clock)
            let start = clock.now
            try await limiter.admission(for: "host")
            let task = Task.immediate { @MainActor in try await limiter.admission(for: "host") }
            await clock.advance(by: .milliseconds(999))
            await clock.advance(by: .milliseconds(1))
            let decision = try await task.value
            #expect(decision.admitted)
            #expect(decision.full == start.advanced(by: .seconds(2)))
            #expect(await !limiter.attempt(for: "host").admitted)
        }

        @MainActor
        @Test
        func `a waiter that is cancelled fails and consumes nothing`() async throws {
            let clock = Clock.Test()
            let limiter = Clock.Limiter<String, Clock.Test>([try Throttle(1, per: .seconds(1))], clock: clock)
            try await limiter.admission(for: "host")
            let task = Task.immediate { @MainActor in try await limiter.admission(for: "host") }
            task.cancel()
            await #expect(throws: Clock.Limiter<String, Clock.Test>.Error.cancelled) { try await task.value }
            await clock.advance(by: .seconds(1))
            #expect(await limiter.attempt(for: "host").admitted)
            let cancelled = Task { @MainActor in try await limiter.admission(0, for: "other") }
            cancelled.cancel()
            await #expect(throws: Clock.Limiter<String, Clock.Test>.Error.cancelled) { try await cancelled.value }
        }

        @MainActor
        @Test
        func `a cost above the burst is impossible, and a waiter does not wait for it`() async throws {
            let limiter = Clock.Limiter<String, Clock.Test>([try Throttle(2, per: .seconds(1))], clock: Clock.Test())
            await #expect(throws: Clock.Limiter<String, Clock.Test>.Error.impossible) { try await limiter.admission(3, for: "host") }
            #expect(await limiter.attempt(2, for: "host").admitted)
        }

        @MainActor
        @Test
        func `a caller follows a server's Retry-After: held for that long, then admitted`() async throws {
            let clock = Clock.Test()
            let limiter = Clock.Limiter<String, Clock.Test>([try Throttle(10, per: .seconds(1))], clock: clock)
            let start = clock.now
            await limiter.hold("host", for: .seconds(30))
            #expect(await limiter.attempt(for: "host").verdict == .refused(retry: start.advanced(by: .seconds(30))))
            #expect(await limiter.attempt(for: "elsewhere").admitted)
            let task = Task.immediate { @MainActor in
                try await limiter.admission(for: "host")
                return clock.now
            }
            await clock.advance(by: .seconds(29))
            await clock.advance(by: .seconds(1))
            #expect(try await task.value == start.advanced(by: .seconds(30)))
        }

        @MainActor
        @Test
        func `strikes hold a key through the limiter, and a success forgives them`() async throws {
            let clock = Clock.Test()
            let backoff = try Throttle.Backoff(first: .seconds(1), ceiling: .seconds(60))
            let limiter = Clock.Limiter<String, Clock.Test>([try Throttle(10, per: .seconds(1))], backoff: backoff, clock: clock)
            let start = clock.now
            #expect(await limiter.penalise("user") == start.advanced(by: .seconds(1)))
            #expect(await limiter.attempt(for: "user").verdict == .refused(retry: start.advanced(by: .seconds(1))))
            await clock.advance(by: .seconds(1))
            #expect(await limiter.penalise("user") == start.advanced(by: .seconds(3)))
            await clock.advance(by: .seconds(2))
            #expect(await limiter.attempt(for: "user").admitted)
            await limiter.forgive("user")
            #expect(await limiter.penalise("user") == start.advanced(by: .seconds(4)))
            let plain = Clock.Limiter<String, Clock.Test>([try Throttle(10, per: .seconds(1))], clock: clock)
            #expect(await plain.penalise("user") == nil)
            #expect(await plain.attempt(for: "user").admitted)
        }

        @Test
        func `a wait sleeps on the limiter's clock until the retry instant`() async throws {
            let clock = Clock.Immediate()
            let limiter = Clock.Limiter<Int, Clock.Immediate>([try Throttle(1, per: .seconds(1))], clock: clock)
            let start = clock.now
            try await limiter.admission(for: 1)
            try await limiter.admission(for: 1)
            #expect(clock.now == start.advanced(by: .seconds(1)))
        }

        @Test
        func `a wait whose sleep is broken off fails as cancelled`() async throws {
            let limiter = Clock.Limiter<Int, Waking>([try Throttle(1, per: .seconds(1))], clock: Waking())
            try await limiter.admission(for: 1)
            await #expect(throws: Clock.Limiter<Int, Waking>.Error.cancelled) { try await limiter.admission(for: 1) }
        }

        @Test
        func `an instant that the clock cannot name stops a decision, a hold and a strike`() async {
            await #expect(processExitsWith: .success) {
                let backoff = try Throttle.Backoff(first: .milliseconds(999), ceiling: .milliseconds(999))
                let limiter = Clock.Limiter<Int, Clock.Immediate>([try Throttle(1000, per: .seconds(1), burst: 1)], backoff: backoff, clock: .ending)
                _ = await limiter.attempt(for: 1)
                await limiter.hold(1, for: .milliseconds(999))
                _ = await limiter.penalise(1)
            }
            await #expect(processExitsWith: .failure) {
                let limiter = Clock.Limiter<Int, Clock.Immediate>([try Throttle(1, per: .seconds(1))], clock: .ending)
                _ = await limiter.attempt(for: 1)
            }
            await #expect(processExitsWith: .failure) {
                let limiter = Clock.Limiter<Int, Clock.Immediate>([], clock: .ending)
                await limiter.hold(1, for: .seconds(1))
            }
            await #expect(processExitsWith: .failure) {
                let backoff = try Throttle.Backoff(first: .seconds(1), ceiling: .seconds(1))
                let limiter = Clock.Limiter<Int, Clock.Immediate>([], backoff: backoff, clock: .ending)
                _ = await limiter.penalise(1)
            }
        }

        @Test
        func `a wait no clock can sleep through at once lasts until it is cancelled`() async {
            await #expect(processExitsWith: .success) {
                let (sleeping, sleeper) = AsyncStream<Void>.makeStream()
                let limiter = Clock.Limiter<Int, Reporting>([try Throttle(1, per: .seconds(Int64.max))], clock: Reporting(sleeping: sleeper))
                try await limiter.admission(for: 1)
                let task = Task { try await limiter.admission(for: 1) }
                for await _ in sleeping { break }
                _ = await limiter.count
                task.cancel()
                await #expect(throws: Clock.Limiter<Int, Reporting>.Error.cancelled) { try await task.value }
            }
        }

        @Test
        func `a wait longer than a century is slept a century at a time`() async throws {
            let clock = Clock.Immediate()
            let limiter = Clock.Limiter<Int, Clock.Immediate>([try Throttle(1, per: .seconds(4_000_000_000 as Int64))], clock: clock)
            let start = clock.now
            try await limiter.admission(for: 1)
            try await limiter.admission(for: 1)
            #expect(clock.now == start.advanced(by: .seconds(4_000_000_000 as Int64)))
        }

        @Test
        func `a wait past the clock's last instant stops`() async {
            await #expect(processExitsWith: .failure) {
                let clock = Clock.`Any`(Clock.Immediate.ending)
                let limiter = Clock.Limiter<Int, Clock.`Any`<Duration>>([try Throttle(1, per: .seconds(1))], clock: clock)
                _ = await limiter.attempt(for: 1)
                try await limiter.admission(for: 1)
            }
        }
    }
#endif
