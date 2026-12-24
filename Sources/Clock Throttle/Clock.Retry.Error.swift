#if Throttle
    #if !hasFeature(Embedded)
        extension Clock.Retry {
            @frozen public enum Error<Failure: Swift.Error>: Swift.Error {
                case failed(Failure)

                case cancelled
            }
        }

        extension Clock.Retry.Error: Equatable where Failure: Equatable {}
        extension Clock.Retry.Error: Hashable where Failure: Hashable {}
    #endif
#endif
