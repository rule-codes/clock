import Synchronization
public import Tagged
public import Time
import _Concurrency

extension Clock {
    public final class Test: Clock.Nonsending, Sendable {
        private let state: Mutex<State>

        public init(now: Instant = .init(Time.Instant(secondsSinceUnixEpoch: 0))) {
            self.state = Mutex(
                State(
                    timeline: Timeline(now: now),
                    minimumResolution: .zero
                )
            )
        }
    }
}

extension Clock.Test {
    public typealias Duration = Swift::Duration
    public typealias Instant = Tagged<Clock.Test, Time.Instant>
}

extension Clock.Test {
    public var now: Instant {
        state.withLock { $0.timeline.now }
    }

    public var minimumResolution: Duration {
        get { state.withLock { $0.minimumResolution } }
        set { state.withLock { $0.minimumResolution = newValue } }
    }

    nonisolated(nonsending)
        public func sleep(
            until deadline: Instant,
            tolerance: Duration? = nil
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

        let place = state.withLock { $0.timeline.reserve() }

        let acknowledgement = await withTaskCancellationHandler(
            operation: {
                await withCheckedContinuation { (continuation: CheckedContinuation<Acknowledgement?, Never>) in
                    let resumeImmediately = state.withLock { state -> Bool in
                        guard !Task.isCancelled, deadline > state.timeline.now else { return true }
                        state.timeline.insert(
                            State.Entry(isolation: isolation, continuation: continuation),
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
                state.withLock { $0.timeline.remove(place) }?.continuation.resume(returning: nil)
            }
        )
        defer { acknowledgement?.continuation.resume() }

        if Task.isCancelled { throw CancellationError() }
    }

    public func advance(by duration: Duration = .zero) async {
        precondition(duration >= .zero, "A test clock cannot move backwards")
        await advance(to: now.advanced(by: duration))
    }

    public func advance(to deadline: Instant) async {
        while let entry = state.withLock({ state -> State.Entry? in
            precondition(deadline >= state.timeline.now, "A test clock cannot move backwards")
            return state.timeline.advance(to: deadline)
        }) {
            await wake(entry, on: entry.isolation)
        }
    }

    public func run() async {
        while let deadline = state.withLock({ $0.timeline.next }) {
            await advance(to: deadline)
        }
    }

    public func checkSuspension() throws(Suspension.Error) {
        let hasActive = state.withLock { !$0.timeline.isEmpty }
        guard !hasActive else {
            throw Suspension.Error()
        }
    }

    private func wake(_ entry: State.Entry, on isolation: isolated any Actor) async {
        await withCheckedContinuation { (advancement: CheckedContinuation<Void, Never>) in
            entry.continuation.resume(returning: Acknowledgement(continuation: advancement))
        }
    }
}
