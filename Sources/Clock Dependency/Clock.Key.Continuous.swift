#if Dependency
    import Clock_Concurrency
    import Dependency

    #if hasFeature(Embedded)
        extension Clock.Key {
            /// The key of `Dependency.Values.continuousClock`.
            internal enum Continuous: Dependency.Key.Test {
            }
        }

        extension Clock.Key.Continuous {
            typealias Value = Clock.Hosted

            static var testValue: Clock.Hosted {
                Clock.Hosted(elapsed: { .zero }, schedule: { _, wake in wake() })
            }
        }
    #else
        extension Clock.Key {
            /// The key of `Dependency.Values.continuousClock`.
            internal enum Continuous: Dependency.Key {
            }
        }

        extension Clock.Key.Continuous {
            typealias Value = any Clock.Nonsending<Swift.Duration>

            static var liveValue: any Clock.Nonsending<Swift.Duration> { ContinuousClock() }

            static var testValue: any Clock.Nonsending<Swift.Duration> { Clock.Immediate() }
        }
    #endif
#endif
