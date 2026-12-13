#if canImport(Darwin)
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
