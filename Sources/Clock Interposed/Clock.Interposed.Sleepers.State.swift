#if Interposed && canImport(Darwin)
    extension Clock.Interposed.Sleepers {
        struct State {
            var next: UInt64 = 0
            var waiting: [Sleeper] = []
            var due: [Sleeper] = []
            var waking = false
        }
    }
#endif
