public import Clock
public import _Concurrency

extension Clock.`Protocol` where Duration == Swift.Duration {
    @inlinable
    package static var century: Duration { .seconds(3_155_760_000 as Int64) }

    public func deadline(in limit: Duration) -> Clock.Deadline<Instant> {
        limit < Self.century ? .at(now.advanced(by: max(limit, .zero))) : .never
    }

    // swift-linter:disable:next untyped throws
    // REASON: it takes the place of `_Concurrency.Clock.sleep(for:tolerance:)`, which throws untyped, and calls the requirement that throws untyped.
    public func sleep(for duration: Duration, tolerance: Instant.Duration? = nil) async throws {
        guard let instant = deadline(in: duration).instant else {
            let (cancellation, continuation) = AsyncStream<Never>.makeStream()
            defer { continuation.finish() }
            for await _ in cancellation {}
            throw CancellationError()
        }
        try await sleep(until: instant, tolerance: tolerance)
    }

    public func run(
        every interval: Duration,
        _ pass: nonisolated(nonsending) () async -> Bool
    ) async {
        await repeating(pass) {
            do { try await sleep(for: interval) } catch { return false }
            return true
        }
    }
}

#if !hasFeature(Embedded)
    extension Clock.`Protocol` where Duration == Swift.Duration {
        public func within<Value: ~Copyable, Failure: Swift.Error>(
            _ limit: Duration,
            isolation: isolated (any Actor)? = #isolation,
            _ work: nonisolated(nonsending) () async throws(Failure) -> Value
        ) async throws(Clock.Interruption<Failure>) -> Value {
            try await within(deadline(in: limit), isolation: isolation, work)
        }
    }
#endif
