#if Interposed
    #if !canImport(Darwin)
        import Clock_Interposed
        import Testing

        extension Clock.Interposed {
            @Suite struct Absence {
                @Test func `off Apple platforms there is no clock, and making a handle fails as absent`() {
                    #expect(throws: Clock.Interposed.Error.absent) { _ = try Clock.Interposed() }
                }
            }
        }
    #endif
#endif
