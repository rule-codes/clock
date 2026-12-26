#if Throttle
    #if !hasFeature(Embedded)
        extension Clock.Retry {
            @frozen public enum Verdict: Hashable {
                case done

                case again

                case after(Swift.Duration)
            }
        }
    #endif
#endif
