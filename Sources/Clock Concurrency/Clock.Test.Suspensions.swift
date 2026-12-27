public import Cardinal
import Lock
public import _Concurrency

extension Clock.Test {
    public final class Suspensions<Instant: Comparable & Sendable>: Sendable {
        // SAFETY: `now` and the cancellation handler of a sleep are synchronous, so no actor can hold the timeline; it is compound, so no atomic can.
        private let state: Lock<State>

        public init(now: Instant) {
            self.state = Lock(State(timeline: Timeline(now: now)))
        }
    }
}

extension Clock.Test.Suspensions {
    public var now: Instant {
        state.withLock { $0.timeline.now }
    }

    public var next: Instant? {
        state.withLock { $0.timeline.next }
    }

    public var isEmpty: Bool {
        state.withLock { $0.timeline.isEmpty }
    }

    nonisolated(nonsending)
        public func wait(
            until deadline: Instant,
            unless due: (_ now: Instant) -> Bool = { _ in false }
        ) async throws(CancellationError)
    {
        if Task.isCancelled { throw CancellationError() }
        let isolation: (any Actor)? = #isolation

        let place = state.withLock { $0.timeline.reserve() }

        let acknowledgement = await withTaskCancellationHandler(
            operation: {
                await withCheckedContinuation {
                    (continuation: CheckedContinuation<Clock.Test.Acknowledgement?, Never>) in
                    let entry = Entry(isolation: isolation, continuation: continuation)
                    let watchers: [Watcher]? = state.withLock { state in
                        guard !Task.isCancelled, !due(state.timeline.now) else { return nil }
                        state.timeline.insert(entry, at: deadline, place: place)
                        return state.satisfied()
                    }
                    guard let watchers else { return entry.resume(nil) }
                    for watcher in watchers { watcher.continuation.resume() }
                }
            },
            onCancel: {
                state.withLock { $0.timeline.remove(place) }?.resume(nil)
            }
        )
        defer { acknowledgement?.continuation.resume() }

        if Task.isCancelled { throw CancellationError() }
    }

    nonisolated(nonsending)
        public func asleep(_ count: Cardinal = .one, until deadline: Instant? = nil) async throws(CancellationError)
    {
        if Task.isCancelled { throw CancellationError() }
        let place = state.withLock { $0.timeline.reserve() }

        await withTaskCancellationHandler(
            operation: {
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    let asleep = state.withLock { state -> Bool in
                        guard !Task.isCancelled, !state.holds(count, until: deadline) else { return true }
                        state.watchers.append(Watcher(place: place, count: count, deadline: deadline, continuation: continuation))
                        return false
                    }
                    if asleep {
                        continuation.resume()
                    }
                }
            },
            onCancel: {
                state.withLock { $0.withdraw(place) }?.continuation.resume()
            }
        )

        if Task.isCancelled { throw CancellationError() }
    }

    public func advance(to target: Instant) async {
        while let entry = state.withLock({ $0.timeline.advance(to: target) }) {
            await wake(entry, on: entry.isolation)
        }
    }

    public func check() throws(Clock.Test.Suspension.Error) {
        guard isEmpty else {
            throw Clock.Test.Suspension.Error()
        }
    }

    private func wake(_ entry: Entry, on isolation: isolated (any Actor)?) async {
        await withCheckedContinuation { (advancement: CheckedContinuation<Void, Never>) in
            entry.resume(Clock.Test.Acknowledgement(continuation: advancement))
        }
    }
}
