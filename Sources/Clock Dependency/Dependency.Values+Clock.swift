#if Dependency
    public import Clock_Concurrency
    public import Dependency

    extension Dependency.Values {

        /// A type-erased clock. It is immediate in tests and previews.
        public var clock: Clock.`Any`<Swift.Duration> {
            get { self[Clock.Key.self] }
            set { self[Clock.Key.self] = newValue }
        }
    }

    extension Dependency.Values {

        #if hasFeature(Embedded)
            /// The clock features sleep on. Under Embedded Swift it is a clock over the host's timers, which the
            /// program must set: it has no live value, so reading it unset fails. A test's wakes at once.
            public var continuousClock: Clock.Hosted {
                get { self[Clock.Key.Continuous.self] }
                set { self[Clock.Key.Continuous.self] = newValue }
            }
        #else
            /// The clock features sleep on. It keeps the caller's actor (``Clock/Nonsending``), so a test that sets
            /// `Clock.Test` here and advances it sees every effect of a wake-up.
            public var continuousClock: any Clock.Nonsending<Swift.Duration> {
                get { self[Clock.Key.Continuous.self] }
                set { self[Clock.Key.Continuous.self] = newValue }
            }
        #endif
    }
#endif
