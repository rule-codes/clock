#if Dependency
    public import Clock_Concurrency
    public import Dependency

    extension Dependency.Values {

        public var clock: Clock.`Any`<Swift.Duration> {
            get { self[Clock.Key.self] }
            set { self[Clock.Key.self] = newValue }
        }
    }

    extension Dependency.Values {

        #if hasFeature(Embedded)
            public var continuous: Clock.Hosted {
                get { self[Clock.Key.Continuous.self] }
                set { self[Clock.Key.Continuous.self] = newValue }
            }
        #else
            public var continuous: any Clock.`Protocol`<Swift.Duration> {
                get { self[Clock.Key.Continuous.self] }
                set { self[Clock.Key.Continuous.self] = newValue }
            }
        #endif
    }

    extension Dependency.Values {

        #if hasFeature(Embedded)
            public var suspending: Clock.Hosted {
                get { self[Clock.Key.Suspending.self] }
                set { self[Clock.Key.Suspending.self] = newValue }
            }
        #else
            public var suspending: any Clock.`Protocol`<Swift.Duration> {
                get { self[Clock.Key.Suspending.self] }
                set { self[Clock.Key.Suspending.self] = newValue }
            }
        #endif
    }

    extension Dependency.Values {

        public var now: Clock.Wall {
            get { self[Clock.Key.Wall.self] }
            set { self[Clock.Key.Wall.self] = newValue }
        }
    }
#endif
