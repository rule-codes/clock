public import _Concurrency

extension Clock {
    public protocol Nonsending<Duration>: _Concurrency::Clock {
        @_nonoverride
        // swift-linter:disable:next untyped throws
        // REASON: it restates the requirement `sleep(until:tolerance:)` of `_Concurrency.Clock`, which throws untyped.
        func sleep(until deadline: Instant, tolerance: Instant.Duration?) async throws
    }
}

extension Clock.Nonsending {
    // swift-linter:disable:next untyped throws
    // REASON: it takes the place of `_Concurrency.Clock.sleep(for:tolerance:)`, which throws untyped, and calls the requirement that throws untyped.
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

extension Clock.Nonsending {
    public func run(
        every interval: Duration,
        _ pass: nonisolated(nonsending) () async -> Bool
    ) async {
        while !Task.isCancelled {
            guard await !pass() else { continue }
            do { try await sleep(for: interval) } catch { return }
        }
    }
}
