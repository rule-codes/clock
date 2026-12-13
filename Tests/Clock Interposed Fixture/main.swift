#if Interposed
    #if canImport(Darwin)
        import Darwin
        import Dispatch

        let arguments = CommandLine.arguments
        switch arguments.dropFirst().first {
        case "clock":
            Fixture.clock()

        case "sleep":
            _ = Task { @MainActor in
                await Fixture.sleeping()
                exit(0)
            }
            dispatchMain()

        case "late":
            Fixture.late(library: arguments[2])

        default:
            Fixture.line("error", "no mode")
        }
    #endif
#endif
