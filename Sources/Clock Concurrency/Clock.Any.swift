public import _Concurrency

extension Clock {
    @frozen public struct `Any`<D: DurationProtocol & Hashable>: Sendable {
        private let _now: @Sendable () -> D
        private let _minimumResolution: @Sendable () -> D
        // swift-linter:disable:next untyped throws
        // REASON: it forwards `sleep(until:tolerance:)` of the wrapped clock, a requirement of `_Concurrency.Clock` that throws untyped.
        private let _sleep: @Sendable (D, D?) async throws -> Void

        public init<C: Clock.`Protocol`>(_ clock: C)
        where C.Duration == D, C: Sendable, C.Instant: Sendable {
            let origin = clock.now
            self._now = { origin.duration(to: clock.now) }
            self._minimumResolution = { clock.minimumResolution }
            self._sleep = { offset, tolerance in
                try await clock.sleep(until: origin.advanced(by: offset), tolerance: tolerance)
            }
        }

        public init<C: _Concurrency::Clock>(_ clock: C) where C.Duration == D {
            let origin = clock.now
            self._now = { origin.duration(to: clock.now) }
            self._minimumResolution = { clock.minimumResolution }
            self._sleep = { offset, tolerance in
                try await clock.sleep(until: origin.advanced(by: offset), tolerance: tolerance)
            }
        }
    }
}

extension Clock.`Any`: Clock.`Protocol` {
    public var now: Instant { Instant(offset: _now()) }

    public var minimumResolution: D { _minimumResolution() }

    nonisolated(nonsending)
        public func sleep(until deadline: Instant, tolerance: D? = nil) async throws
    {
        try await _sleep(deadline.offset, tolerance)
    }
}
