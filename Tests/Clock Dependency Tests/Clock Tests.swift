#if Dependency
    import Clock_Concurrency
    import Clock_Dependency
    import Dependency_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.dependencies, .hang)
    struct `Clock Tests` {

        @Test
        func `The default continuous clock sleeps`() async throws {
            @Dependency(\.continuous) var clock
            try await clock.sleep(for: .zero)
        }

        @Test
        func `An overriding clock receives the sleeps`() async throws {
            let sleeps = Recorder<Swift.Duration>()
            try await withDependencies {
                $0.continuous = Clock.Recording(sleeps: sleeps)
            } operation: {
                @Dependency(\.continuous) var clock
                try await clock.sleep(for: .seconds(5))
                try await clock.sleep(for: .milliseconds(250))
            }
            #expect(sleeps.elements == [.seconds(5), .milliseconds(250)])
        }

        @Test
        func `An overriding suspending clock receives the sleeps, and the continuous clock does not`() async throws {
            let sleeps = Recorder<Swift.Duration>()
            try await withDependencies {
                $0.suspending = Clock.Recording(sleeps: sleeps)
            } operation: {
                @Dependency(\.suspending) var suspending
                @Dependency(\.continuous) var continuous
                try await suspending.sleep(for: .seconds(5))
                try await continuous.sleep(for: .zero)
            }
            #expect(sleeps.elements == [.seconds(5)])
        }

        @Test(.bug("https://github.com/rule-codes/Issues/issues/426"))
        func `Live, each key is the system's own clock of its name`() {
            withDependencies(mode: .live) {
                @Dependency(\.continuous) var continuous
                @Dependency(\.suspending) var suspending
                #expect(continuous is ContinuousClock)
                #expect(suspending is SuspendingClock)
            }
        }
    }
#endif
