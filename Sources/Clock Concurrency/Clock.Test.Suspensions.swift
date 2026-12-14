import Synchronization
import _Concurrency

extension Clock.Test {
    public final class Suspensions<Instant: Comparable & Sendable>: Sendable {
        // swift-linter:disable:next lock without reason
        // REASON: `now` and the cancellation handler of a sleep are synchronous, so no actor can hold the timeline; it is compound, so no atomic can.
        private let timeline: Mutex<Timeline<Instant, Entry>>

        public init(now: Instant) {
            self.timeline = Mutex(Timeline(now: now))
        }
    }
}

extension Clock.Test.Suspensions {
    public var now: Instant {
        timeline.withLock { $0.now }
    }

    public var next: Instant? {
        timeline.withLock { $0.next }
    }

    public var isEmpty: Bool {
        timeline.withLock { $0.isEmpty }
    }

    nonisolated(nonsending)
        public func wait(
            until deadline: Instant,
            unless due: (_ now: Instant) -> Bool = { _ in false }
        ) async throws(CancellationError)
    {
        if Task.isCancelled { throw CancellationError() }
        let caller: (any Actor)? = #isolation
        guard let isolation = caller else {
            preconditionFailure(
                """
                'Clock.Test' cannot sleep in nonisolated contexts because it cannot be deterministically \
                tested. Call 'sleep' from actor-isolated code.
                """
            )
        }

        let place = timeline.withLock { $0.reserve() }

        let acknowledgement = await withTaskCancellationHandler(
            operation: {
                await withCheckedContinuation {
                    (continuation: CheckedContinuation<Clock.Test.Acknowledgement?, Never>) in
                    let resumeImmediately = timeline.withLock { timeline -> Bool in
                        guard !Task.isCancelled, !due(timeline.now) else { return true }
                        timeline.insert(
                            Entry(isolation: isolation, continuation: continuation),
                            at: deadline,
                            place: place
                        )
                        return false
                    }
                    if resumeImmediately {
                        continuation.resume(returning: nil)
                    }
                }
            },
            onCancel: {
                timeline.withLock { $0.remove(place) }?.continuation.resume(returning: nil)
            }
        )
        defer { acknowledgement?.continuation.resume() }

        if Task.isCancelled { throw CancellationError() }
    }

    public func advance(to target: Instant) async {
        while let entry = timeline.withLock({ $0.advance(to: target) }) {
            await wake(entry, on: entry.isolation)
        }
    }

    public func check() throws(Clock.Test.Suspension.Error) {
        guard isEmpty else {
            throw Clock.Test.Suspension.Error()
        }
    }

    private func wake(_ entry: Entry, on isolation: isolated any Actor) async {
        await withCheckedContinuation { (advancement: CheckedContinuation<Void, Never>) in
            entry.continuation.resume(returning: Clock.Test.Acknowledgement(continuation: advancement))
        }
    }
}
