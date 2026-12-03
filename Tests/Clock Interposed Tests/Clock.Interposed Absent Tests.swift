#if !canImport(Darwin)
    import Clock_Interposed
    import Testing

    /// The interposition works through Apple's dynamic linker and the machine's uptime calls, so on any other
    /// platform the library is never in the process.
    @Suite struct `Clock.Interposed Absent Tests` {
        @Test func `off Apple platforms there is no clock, and making a handle fails as absent`() {
            #expect(throws: Clock.Interposed.Error.absent) { _ = try Clock.Interposed() }
        }
    }
#endif
