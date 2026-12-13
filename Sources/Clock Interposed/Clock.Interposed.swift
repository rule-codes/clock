#if Interposed
    public import Clock_Concurrency
    public import Rate
    public import Tagged
    public import Time

    extension Clock {
        @frozen public struct Interposed: Clock.Nonsending, Sendable {
            let library: Library

            public init() throws(Error) {
                guard let library = Library.found else { throw .absent }
                guard library.hooked() else { throw .unhooked }
                self.library = library
            }
        }
    }

    extension Clock.Interposed {
        public typealias Instant = Tagged<Clock.Interposed, Time.Instant>

        static let sleepers = Sleepers()

        public var frozen: Bool { library.frozen() != 0 }

        public func freeze() { library.freeze() }

        public var elapsed: Swift::Duration { .nanoseconds(library.elapsed()) }

        public var now: Instant { .origin.advanced(by: elapsed) }

        // swift-linter:disable:next compound identifier
        // REASON: Swift.Clock requires minimumResolution by this name.
        public var minimumResolution: Swift::Duration { .nanoseconds(1) }

        public func advance(to deadline: Instant) throws(Error) {
            try advance(toElapsed: Instant.origin.duration(to: deadline))
        }

        public func advance(by duration: Swift::Duration) throws(Error) {
            let (sum, over) = try Self.nanoseconds(elapsed).addingReportingOverflow(try Self.nanoseconds(duration))
            guard !over else { throw .beyond }
            try advance(toElapsed: .nanoseconds(sum))
        }

        func advance(toElapsed target: Swift::Duration) throws(Error) {
            guard frozen else { throw .running }
            let wanted = try Self.nanoseconds(target)
            let now = library.elapsed()
            guard wanted >= now else { throw .backwards }
            Self.sleepers.advance(by: wanted - now, on: library)
        }

        static func nanoseconds(_ duration: Swift::Duration) throws(Error) -> UInt64 {
            let (seconds, attoseconds) = duration.components
            guard seconds >= 0, attoseconds >= 0 else { throw .backwards }
            let (whole, wide) = UInt64(seconds).multipliedReportingOverflow(by: 1_000_000_000)
            let (sum, long) = whole.addingReportingOverflow(UInt64(attoseconds / 1_000_000_000))
            guard !wide, !long else { throw .beyond }
            return sum
        }
    }

    extension Clock.Interposed {
        nonisolated(nonsending)
            public func sleep(until deadline: Instant, tolerance: Swift::Duration? = nil) async throws(CancellationError)
        {
            let caller: (any Actor)? = #isolation
            if let actor = caller {
                try await Self.sleepers.wait(until: deadline, on: actor, reading: library)
            } else {
                try await Self.sleepers.wait(until: deadline, reading: library)
            }
        }
    }

    extension Clock.Interposed {
        public func advance(to tick: Integer, at rate: Rate, from origin: Instant = .origin) throws(Error) {
            guard let elapsed = rate.elapsed(at: tick) else { throw .beyond }
            try advance(to: origin.advanced(by: elapsed))
        }
    }
#endif
