public import _Concurrency

extension Clock {
    public protocol Nonsending<Duration>: _Concurrency::Clock {
        @_nonoverride
        func sleep(until deadline: Instant, tolerance: Instant.Duration?) async throws
    }
}

extension Clock.Nonsending {
    public func sleep(for duration: Duration, tolerance: Instant.Duration? = nil) async throws {
        try await sleep(until: now.advanced(by: duration), tolerance: tolerance)
    }
}

#if !hasFeature(Embedded)
    extension Swift.ContinuousClock: Clock.Nonsending {}

    extension Swift.SuspendingClock: Clock.Nonsending {}
#endif

extension Clock.Nonsending {
    public var minimumResolution: Instant.Duration { .zero }
}

extension Clock.Hosted: Clock.Nonsending {}

extension Clock.Immediate: Clock.Nonsending {}

extension Clock.Unimplemented: Clock.Nonsending {}
