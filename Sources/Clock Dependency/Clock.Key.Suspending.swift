#if Dependency
    import Clock_Concurrency
    import Dependency

    #if hasFeature(Embedded)
        extension Clock.Key {
            internal enum Suspending: Dependency.Key.Test {
            }
        }

        extension Clock.Key.Suspending {
            typealias Value = Clock.Hosted

            static var testValue: Clock.Hosted {
                Clock.Hosted(elapsed: { .zero }, schedule: { _, wake in wake() })
            }
        }
    #else
        extension Clock.Key {
            internal enum Suspending: Dependency.Key {
            }
        }

        extension Clock.Key.Suspending {
            typealias Value = any Clock.Nonsending<Swift.Duration>

            static var liveValue: any Clock.Nonsending<Swift.Duration> { SuspendingClock() }

            static var testValue: any Clock.Nonsending<Swift.Duration> { Clock.Immediate() }
        }
    #endif
#endif
