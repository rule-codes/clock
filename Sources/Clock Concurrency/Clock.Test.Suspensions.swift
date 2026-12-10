import Synchronization
import _Concurrency

extension Clock.Test {
    /// The sleeps that wait on a test clock, for any instant: what `Clock.Test` is made of.
    ///
    /// A sleep remembers the actor it was called from. An advance resumes each sleep that is due, in deadline order,
    /// on that actor, and waits until the sleeper has run up to its next suspension. A clock of another instant or
    /// duration than `Clock.Test`'s holds one of these and decides itself what its `now` is and which sleep waits.
    public final class Suspensions<Instant: Comparable & Sendable>: Sendable {
        private let timeline: Mutex<Timeline<Instant, Entry>>

        public init(now: Instant) {
            self.timeline = Mutex(Timeline(now: now))
        }
    }
}

extension Clock.Test.Suspensions {
    /// The latest instant an advance has reached.
    public var now: Instant {
        timeline.withLock { $0.now }
    }

    /// The earliest deadline a sleep waits for.
    public var next: Instant? {
        timeline.withLock { $0.next }
    }

    public var isEmpty: Bool {
        timeline.withLock { $0.isEmpty }
    }

    /// Waits on the caller's actor until an advance reaches `deadline`.
    ///
    /// `due` reads `now` and answers whether the sleep returns at once and does not wait. It runs together with the
    /// start of the wait, so no advance comes between the two.
    nonisolated(nonsending)
        public func wait(
            until deadline: Instant,
            unless due: (_ now: Instant) -> Bool = { _ in false }
        ) async throws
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

    /// Wakes each sleep due by `target`, earliest deadline first, and moves `now` there, never backwards.
    public func advance(to target: Instant) async {
        while let entry = timeline.withLock({ $0.advance(to: target) }) {
            await wake(entry, on: entry.isolation)
        }
    }

    public func checkSuspension() throws(Clock.Test.Suspension.Error) {
        guard isEmpty else {
            throw Clock.Test.Suspension.Error()
        }
    }

    /// Resumes `entry` and returns once its sleep has returned. It runs on the sleeper's actor, `isolation`, so that
    /// is once the sleeper has suspended again or finished, since it holds the actor until then.
    private func wake(_ entry: Entry, on isolation: isolated any Actor) async {
        await withCheckedContinuation { (advancement: CheckedContinuation<Void, Never>) in
            entry.continuation.resume(returning: Clock.Test.Acknowledgement(continuation: advancement))
        }
    }
}
