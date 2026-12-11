#if canImport(QuartzCore)
    import Darwin
    import QuartzCore

    @c(interposed_clock_CACurrentMediaTime)
    func media() -> Double {
        guard frozen() else { return CACurrentMediaTime() }
        return unsafe real(ticks()) * real(numerator) / real(denominator) / 1e9
    }

    @inline(__always)
    func real(_ count: UInt64) -> Double { Double(Int(bitPattern: UInt(count))) }

    @used @section("__DATA,__interpose")
    let interposers:
        (
            (@convention(c) () -> UInt64, @convention(c) () -> UInt64),
            (@convention(c) () -> UInt64, @convention(c) () -> UInt64),
            (@convention(c) () -> UInt64, @convention(c) () -> UInt64),
            (@convention(c) () -> Double, @convention(c) () -> Double)
        ) = (
            (absolute, mach_absolute_time),
            (continuous, mach_continuous_time),
            (approximate, mach_approximate_time),
            (media, CACurrentMediaTime)
        )
#elseif canImport(Darwin)
    import Darwin

    @used @section("__DATA,__interpose")
    let interposers:
        (
            (@convention(c) () -> UInt64, @convention(c) () -> UInt64),
            (@convention(c) () -> UInt64, @convention(c) () -> UInt64),
            (@convention(c) () -> UInt64, @convention(c) () -> UInt64)
        ) = (
            (absolute, mach_absolute_time),
            (continuous, mach_continuous_time),
            (approximate, mach_approximate_time)
        )
#endif
