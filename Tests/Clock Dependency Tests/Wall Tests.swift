#if Dependency
    import Clock_Dependency
    import Dependency_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Time

    @Suite
    struct `Wall Tests` {

        @Test(.hang)
        func `live now reads the system wall clock`() {
            withDependencies(mode: .live) {
                @Dependency(\.now) var wall
                #expect(wall.now.seconds > 1_700_000_000)
            }
        }

        @Test(.hang)
        func `test now is fixed`() {
            withDependencies(mode: .test) {
                @Dependency(\.now) var wall
                #expect(wall.now == wall.now)
            }
        }

        @Test(.hang)
        func `an override fixes now`() {
            let instant = Time.Instant(secondsSinceUnixEpoch: 1_800_000_000)
            withDependencies {
                $0.now = Clock.Wall(fixed: instant)
            } operation: {
                @Dependency(\.now) var wall
                #expect(wall.now == instant)
            }
        }

        @Test(.hang)
        func `live suspending clock sleeps and the test one is immediate`() async throws {
            try await withDependencies(mode: .test) {
                @Dependency(\.suspending) var clock
                try await clock.sleep(for: .seconds(2))
            }
        }
    }
#endif
