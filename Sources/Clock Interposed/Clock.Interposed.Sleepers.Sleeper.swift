#if Interposed
    extension Clock.Interposed.Sleepers {
        struct Sleeper {
            let deadline: Clock.Interposed.Instant
            let order: UInt64
            let continuation: CheckedContinuation<Bool, Never>
        }
    }
#endif
