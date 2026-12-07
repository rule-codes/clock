#if Dependency
    import Clock_Concurrency
    import Dependency

    extension Clock {
        /// The key of `Dependency.Values.clock`.
        internal enum Key: Dependency.Key {
        }
    }

    extension Clock.Key {
        typealias Value = Clock.`Any`<Swift.Duration>

        #if hasFeature(Embedded)
            static var liveValue: Clock.`Any`<Swift.Duration> { Clock.`Any`(Clock.Unimplemented()) }
        #else
            static var liveValue: Clock.`Any`<Swift.Duration> { Clock.`Any`(Swift::ContinuousClock()) }
        #endif

        static var testValue: Clock.`Any`<Swift.Duration> { Clock.`Any`(Clock.Immediate()) }

        static var previewValue: Clock.`Any`<Swift.Duration> { Clock.`Any`(Clock.Immediate()) }
    }
#endif
