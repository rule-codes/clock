#if !canImport(Darwin)
    import Clock_Interposed
    import Testing

    @Suite struct `Clock.Interposed Absent Tests` {
        @Test func `off Apple platforms there is no clock, and making a handle fails as absent`() {
            #expect(throws: Clock.Interposed.Error.absent) { _ = try Clock.Interposed() }
        }
    }
#endif
