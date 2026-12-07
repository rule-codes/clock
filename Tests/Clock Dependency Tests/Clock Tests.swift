#if Dependency
    import Clock_Concurrency
    import Clock_Dependency
    import Dependency_Test_Support
    import Testing

    @Suite(.dependencies)
    struct `Clock Tests` {

        @Test
        func `The default continuous clock sleeps`() async throws {
            @Dependency(\.continuousClock) var clock
            try await clock.sleep(for: .zero)
        }

        @Test
        func `An overriding clock receives the sleeps`() async throws {
            let sleeps = Recorder<Swift.Duration>()
            try await withDependencies {
                $0.continuousClock = Clock.Recording(sleeps: sleeps)
            } operation: {
                @Dependency(\.continuousClock) var clock
                try await clock.sleep(for: .seconds(5))
                try await clock.sleep(for: .milliseconds(250))
            }
            #expect(sleeps.elements == [.seconds(5), .milliseconds(250)])
        }
    }
#endif
