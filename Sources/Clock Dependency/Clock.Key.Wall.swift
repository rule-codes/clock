#if Dependency
    import Clock_Concurrency
    import Dependency
    import Time

    #if !hasFeature(Embedded)
        #if canImport(Darwin)
            import Darwin
        #elseif canImport(Glibc)
            import Glibc
        #elseif canImport(Musl)
            import Musl
        #endif
    #endif

    extension Clock.Key {
        internal enum Wall: Dependency.Key {
        }
    }

    extension Clock.Key.Wall {
        typealias Value = Clock.Wall

        #if hasFeature(Embedded)
            static var liveValue: Clock.Wall { Clock.Wall(fixed: Time.Instant(secondsSinceUnixEpoch: 0)) }
        #else
            static var liveValue: Clock.Wall {
                Clock.Wall(read: {
                    var spec = timespec()
                    unsafe _ = clock_gettime(CLOCK_REALTIME, &spec)
                    return Time.Instant(
                        _unchecked: (),
                        secondsSinceUnixEpoch: Int64(spec.tv_sec),
                        nanosecondFraction: Int32(spec.tv_nsec)
                    )
                })
            }
        #endif

        static var testValue: Clock.Wall { Clock.Wall(fixed: Time.Instant(secondsSinceUnixEpoch: 0)) }
    }
#endif
