#if Interposed && canImport(Darwin)
    extension Clock.Interposed {
        @frozen public enum Error: Swift.Error, Hashable, Sendable {
            case absent
            case unhooked
            case running
            case backwards
            case beyond
        }
    }
#endif
