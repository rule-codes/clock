#if Interposed && canImport(Darwin)
    import Darwin

    extension Clock.Interposed {
        @usableFromInline struct Library: Sendable {
            let freeze: @convention(c) () -> Void
            let frozen: @convention(c) () -> Int32
            let advance: @convention(c) (UInt64) -> Void
            let elapsed: @convention(c) () -> UInt64
            let probe: @convention(c) () -> Void
        }
    }

    extension Clock.Interposed.Library {
        static var found: Self? {
            let everywhere = unsafe UnsafeMutableRawPointer(bitPattern: -2)
            guard
                let freeze = unsafe dlsym(everywhere, "interposed_clock_freeze"),
                let frozen = unsafe dlsym(everywhere, "interposed_clock_frozen"),
                let advance = unsafe dlsym(everywhere, "interposed_clock_advance"),
                let elapsed = unsafe dlsym(everywhere, "interposed_clock_elapsed"),
                let probe = unsafe dlsym(everywhere, "interposed_clock_probe")
            else { return nil }
            return unsafe Self(
                freeze: unsafeBitCast(freeze, to: (@convention(c) () -> Void).self),
                frozen: unsafeBitCast(frozen, to: (@convention(c) () -> Int32).self),
                advance: unsafeBitCast(advance, to: (@convention(c) (UInt64) -> Void).self),
                elapsed: unsafeBitCast(elapsed, to: (@convention(c) () -> UInt64).self),
                probe: unsafeBitCast(probe, to: (@convention(c) () -> Void).self)
            )
        }

        func hooked() -> Bool {
            probe()
            return mach_absolute_time() == .max
        }
    }
#endif
