public import _Concurrency

extension Clock {
    public protocol `Protocol`<Duration>: _Concurrency::Clock {
        @_nonoverride
        // swift-linter:disable:next untyped throws
        // REASON: it restates the requirement `sleep(until:tolerance:)` of `_Concurrency.Clock`, which throws untyped.
        func sleep(until deadline: Instant, tolerance: Instant.Duration?) async throws
    }
}

extension Clock.`Protocol` {
    // swift-linter:disable:next untyped throws
    // REASON: it takes the place of `_Concurrency.Clock.sleep(for:tolerance:)`, which throws untyped, and calls the requirement that throws untyped.
    public func sleep(for duration: Duration, tolerance: Instant.Duration? = nil) async throws {
        try await sleep(until: now.advanced(by: duration), tolerance: tolerance)
    }
}

#if !hasFeature(Embedded)
    extension Swift.ContinuousClock: Clock.`Protocol` {}

    extension Swift.SuspendingClock: Clock.`Protocol` {}
#endif

extension Clock.`Protocol` {
    public var minimumResolution: Instant.Duration { .zero }
}

extension Clock.Hosted: Clock.`Protocol` {}

extension Clock.Immediate: Clock.`Protocol` {}

extension Clock.`Protocol` {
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
