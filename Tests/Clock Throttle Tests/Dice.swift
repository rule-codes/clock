#if Throttle
    import Random

    extension Random.Splitmix64 {
        init(dice seed: UInt64) { self.init(seed: seed &* Self.increment &+ 0x1234_5678_9ABC_DEF1) }
    }
#endif
