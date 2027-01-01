#if Dependency
    import Clock_Concurrency
    import Clock_Dependency
    import Dependency_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    private func passed(sleepingTwoSecondsOn clock: some Clock.`Protocol`<Swift.Duration>) async throws -> Swift.Duration {
        let start = clock.now
        try await clock.sleep(for: .seconds(2))
        return start.duration(to: clock.now)
    }

    @Suite(.hang)
    struct `Values Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }

    extension `Values Tests`.Unit {
        @Test
        func `test mode resolves the clock to an immediate clock`() async throws {

            try await withDependencies(mode: .test) {
                @Dependency(\.clock) var clock

                let elapsed = try await passed(sleepingTwoSecondsOn: clock)

                #expect(elapsed == .seconds(2))
            }
        }

        @Test
        func `withDependencies overrides the clock for the operation scope`() async {
            let test = Clock.Test()

            await withDependencies {
                $0.clock = Clock.`Any`(test)
            } operation: {
                @Dependency(\.clock) var clock

                let before = clock.now
                await test.advance(by: .seconds(5))
                let after = clock.now

                #expect(before.duration(to: after) == .seconds(5))
            }
        }
    }

    extension `Values Tests`.Unit {
        @Test
        func `a dependency read through a closure sees the override`() async {
            let test = Clock.Test()

            await withDependencies {
                $0.clock = Clock.`Any`(test)
            } operation: {
                @Dependency({ $0.clock }) var clock

                let before = clock.now
                await test.advance(by: .seconds(3))

                #expect(before.duration(to: clock.now) == .seconds(3))
            }
        }
    }

    extension `Values Tests`.Unit {
        @Test
        func `test mode resolves the continuous clock to an immediate clock`() async throws {
            try await withDependencies(mode: .test) {
                @Dependency(\.continuous) var clock

                let elapsed = try await passed(sleepingTwoSecondsOn: clock)

                #expect(elapsed == .seconds(2))
            }
        }
    }

    extension `Values Tests`.`Edge Case` {
        @Test
        func `sleeping for a zero duration returns immediately`() async throws {
            @Dependency(\.clock) var clock

            var completed = false
            try await clock.sleep(for: .zero)
            completed = true

            #expect(completed)
        }
    }

    extension `Values Tests`.Integration {
        @Test(.dependency(\.clock, Clock.`Any`(Clock.Immediate())))
        func `the dependency trait overrides the clock for a test`() async throws {
            @Dependency(\.clock) var clock

            let elapsed = try await passed(sleepingTwoSecondsOn: clock)

            #expect(elapsed == .seconds(2))
        }

        @MainActor
        @Test
        func `a sleeper suspended on the key's clock resumes when the test clock runs`() async throws {
            let test = Clock.Test()

            try await withDependencies {
                $0.clock = Clock.`Any`(test)
            } operation: {
                @Dependency(\.clock) var clock
                let resolved = clock

                let sleeper = Task.immediate { @MainActor in
                    try await resolved.sleep(for: .seconds(3))
                    return true
                }
                #expect(throws: Clock.Test.Suspension.Error.self) { try test.check() }
                await test.run()

                let resumed = try await sleeper.value
                #expect(resumed)
            }
        }
    }
#endif
