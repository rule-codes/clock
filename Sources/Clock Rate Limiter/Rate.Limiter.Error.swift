#if Rate
    #if !hasFeature(Embedded)
        public import Rate
    #endif
    #if !hasFeature(Embedded)
        extension Rate.Limiter {
            @frozen public enum Error: Swift.Error, Hashable, Sendable {
                case cancelled
                case impossible
            }
        }
    #endif
#endif
