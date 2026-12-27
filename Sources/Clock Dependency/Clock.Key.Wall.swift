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
        #elseif canImport(WinSDK)
            import WinSDK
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
            #if os(Windows)
                static var liveValue: Clock.Wall {
                    Clock.Wall(read: {
                        var file = FILETIME()
                        unsafe GetSystemTimePreciseAsFileTime(&file)
                        let ticks = (UInt64(file.dwHighDateTime) << 32) | UInt64(file.dwLowDateTime)
                        let sinceUnixEpoch = Int64(ticks) - 116_444_736_000_000_000
                        let seconds = sinceUnixEpoch.quotientAndRemainder(dividingBy: 10_000_000)
                        return Time.Instant(
                            _unchecked: (),
                            secondsSinceUnixEpoch: seconds.quotient,
                            nanosecondFraction: Int32(seconds.remainder * 100)
                        )
                    })
                }
            #else
                static var liveValue: Clock.Wall {
                    Clock.Wall(read: {
                        var spec = timespec()
                        unsafe _ = clock_gettime(CLOCK_REALTIME, &spec)
                        let nanoseconds = UInt32(truncatingIfNeeded: spec.tv_nsec) % 1_000_000_000
                        return Time.Instant(
                            _unchecked: (),
                            secondsSinceUnixEpoch: Int64(spec.tv_sec),
                            nanosecondFraction: Int32(nanoseconds)
                        )
                    })
                }
            #endif
        #endif

        static var testValue: Clock.Wall { Clock.Wall(fixed: Time.Instant(secondsSinceUnixEpoch: 0)) }
    }
#endif
