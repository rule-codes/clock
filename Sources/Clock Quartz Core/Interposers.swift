#if canImport(QuartzCore) && !os(watchOS)
    import Clock_Interposed_Interposition
    import QuartzCore

    @c(interposed_clock_CACurrentMediaTime)
    func media() -> Double {
        guard frozen() else { return CACurrentMediaTime() }
        return unsafe real(ticks()) * real(numerator) / real(denominator) / 1e9
    }

    @inline(__always)
    func real(_ count: UInt64) -> Double { Double(Int(bitPattern: UInt(count))) }

    @used @section("__DATA,__interpose")
    let interposers: (@convention(c) () -> Double, @convention(c) () -> Double) = (media, CACurrentMediaTime)
#endif
