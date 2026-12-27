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
        await repeating(pass) {
            do { try await sleep(for: interval) } catch { return false }
            return true
        }
    }

    func repeating(
        _ pass: nonisolated(nonsending) () async -> Bool,
        pause: nonisolated(nonsending) () async -> Bool
    ) async {
        while !Task.isCancelled {
            guard await !pass() else { continue }
            guard await pause() else { return }
        }
    }
}

#if !hasFeature(Embedded)
    public import Clock

    extension Clock.`Protocol` {
        public func within<Value: ~Copyable, Failure: Swift.Error>(
            _ deadline: Clock.Deadline<Instant>,
            isolation: isolated (any Actor)? = #isolation,
            _ work: nonisolated(nonsending) () async throws(Failure) -> Value
        ) async throws(Clock.Interruption<Failure>) -> Value {
            guard let instant = deadline.instant else {
                do throws(Failure) { return try await work() } catch { throw .failed(error) }
            }
            return try await race(instant, isolation: isolation, work)
        }

        public func within<Value: ~Copyable, Failure: Swift.Error>(
            deadline: @escaping @Sendable () async -> Clock.Deadline<Instant>,
            isolation: isolated (any Actor)? = #isolation,
            work: nonisolated(nonsending) () async throws(Failure) -> Value
        ) async throws(Clock.Interruption<Failure>) -> Value {
            try await race(nil, or: deadline, isolation: isolation, work)
        }

        private func race<Value: ~Copyable, Failure: Swift.Error>(
            _ instant: Instant?,
            or later: (@Sendable () async -> Clock.Deadline<Instant>)? = nil,
            isolation: isolated (any Actor)?,
            _ work: nonisolated(nonsending) () async throws(Failure) -> Value
        ) async throws(Clock.Interruption<Failure>) -> Value {
            let attempt = Clock.Attempt<Value, Failure>()
            var expired = instant.map { $0 <= now } ?? false
            await withoutActuallyEscaping(work) { work in
                await withTaskGroup(of: Bool?.self) { group in
                    if expired {
                        group.cancelAll()
                    } else {
                        group.addTask {
                            var instant = instant
                            if let later { instant = await later().instant }
                            guard let instant else { return nil }
                            return await reaches(instant, isolation: isolation) ? true : nil
                        }
                    }
                    group.addImmediateTask {
                        _ = isolation
                        await attempt.opened()
                        do throws(Failure) { attempt.outcome = .success(try await work()) } catch { attempt.outcome = .failure(error) }
                        return false
                    }
                    attempt.open()
                    while let ended = await group.next() {
                        guard let ended else { continue }
                        if ended { expired = true }
                        break
                    }
                    group.cancelAll()
                }
            }
            return switch attempt.outcome.take() {
            case .success(let value): value
            case .failure(let error): throw expired ? .expired(error) : .failed(error)
            case nil: preconditionFailure()
            }
        }

        public func within<Value: ~Copyable, Failure: Swift.Error>(
            _ limit: Duration,
            isolation: isolated (any Actor)? = #isolation,
            _ work: nonisolated(nonsending) () async throws(Failure) -> Value
        ) async throws(Clock.Interruption<Failure>) -> Value {
            try await within(.at(now.advanced(by: limit)), isolation: isolation, work)
        }

        private func reaches(_ instant: Instant, isolation: isolated (any Actor)?) async -> Bool {
            do {
                try await sleep(until: instant, tolerance: nil)
                return true
            } catch {
                return false
            }
        }
    }
#endif
