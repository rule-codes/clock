#if Throttle
    #if !hasFeature(Embedded)
        extension Clock.Limiter {
            @frozen public enum Error: Swift.Error, Hashable {
                case cancelled
                case impossible
            }
        }
    #endif
#endif
