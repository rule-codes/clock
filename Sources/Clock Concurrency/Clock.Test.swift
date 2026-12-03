import Synchronization
public import Tagged
public import Time
import _Concurrency

extension Clock {
    /// A clock whose time moves only when a test moves it, as Point-Free's `TestClock` (swift-clocks 2).
    ///
    /// A sleep remembers the actor it was called from. Advancing the clock resumes each sleep that is due, in
    /// deadline order, on that actor, and waits until the sleeper has run up to its next suspension: another
    /// sleep, or the end of its work. When `advance` returns, every effect of the wake-up has landed, however the
    /// tasks involved are scheduled. A sleep from a nonisolated context has no actor to wait on, so it cannot be
    /// tested deterministically and stops the program.
    public final class Test: Clock.Nonsending, Sendable {
        private let state: Mutex<State>

        public init(now: Instant = .init(Time.Instant(secondsSinceUnixEpoch: 0))) {
            self.state = Mutex(
                State(
                    now: now,
                    minimumResolution: .zero,
                    nextID: 0,
                    suspensions: []
                )
            )
        }
    }
}

extension Clock.Test {
    public typealias Duration = Swift::Duration
    public typealias Instant = Tagged<Clock.Test, Time.Instant>

    struct State: Sendable {
        var now: Instant
        var minimumResolution: Duration
        var nextID: UInt64
        var suspensions: [Entry]
    }
}

extension Clock.Test {
    public var now: Instant {
        state.withLock { $0.now }
    }

    public var minimumResolution: Duration {
        get { state.withLock { $0.minimumResolution } }
        set { state.withLock { $0.minimumResolution = newValue } }
    }

    /// Sleeps until the clock reaches `deadline`, remembering the caller's actor to resume on.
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

        let id = state.withLock { state -> UInt64 in
            let id = state.nextID
            state.nextID &+= 1
            return id
        }

        let acknowledgement = await withTaskCancellationHandler(
            operation: {
                await withCheckedContinuation { (continuation: CheckedContinuation<Acknowledgement?, Never>) in
                    let resumeImmediately = state.withLock { state -> Bool in
                        guard !Task.isCancelled, deadline > state.now else { return true }
                        state.suspensions.append(
                            State.Entry(id: id, deadline: deadline, isolation: isolation, continuation: continuation)
                        )
                        return false
                    }
                    if resumeImmediately {
                        continuation.resume(returning: nil)
                    }
                }
            },
            onCancel: {
                let toResume: CheckedContinuation<Acknowledgement?, Never>? = state.withLock { state in
                    guard let index = state.suspensions.firstIndex(where: { $0.id == id }) else {
                        return nil
                    }
                    return state.suspensions.remove(at: index).continuation
                }
                toResume?.resume(returning: nil)
            }
        )
        defer { acknowledgement?.continuation.resume() }

        if Task.isCancelled { throw CancellationError() }
    }

    /// Moves the clock forward by `duration`, waking each sleep due by then (see ``Clock/Test``).
    public func advance(by duration: Duration = .zero) async {
        precondition(duration >= .zero, "A test clock cannot move backwards")
        await advance(to: now.advanced(by: duration))
    }

    /// Moves the clock forward to `deadline`, waking each sleep due by then (see ``Clock/Test``).
    public func advance(to deadline: Instant) async {
        while let entry = state.withLock({ state -> State.Entry? in
            precondition(deadline >= state.now, "A test clock cannot move backwards")
            guard
                let index = state.suspensions.indices.min(by: {
                    (state.suspensions[$0].deadline, state.suspensions[$0].id)
                        < (state.suspensions[$1].deadline, state.suspensions[$1].id)
                }),
                state.suspensions[index].deadline <= deadline
            else {
                state.now = deadline
                return nil
            }
            state.now = state.suspensions[index].deadline
            return state.suspensions.remove(at: index)
        }) {
            await wake(entry, on: entry.isolation)
        }
    }

    /// Advances the clock until no sleep is pending, including the sleeps that woken work starts.
    ///
    /// Work that sleeps forever keeps this from returning.
    public func run() async {
        while let deadline = state.withLock({ $0.suspensions.map { $0.deadline }.min() }) {
            await advance(to: deadline)
        }
    }

    public func checkSuspension() throws(Suspension.Error) {
        let hasActive = state.withLock { !$0.suspensions.isEmpty }
        guard !hasActive else {
            throw Suspension.Error()
        }
    }

    /// Resumes `entry` and returns once its sleep has returned. It runs on the sleeper's actor, `isolation`, so that
    /// is once the sleeper has suspended again or finished, since it holds the actor until then.
    private func wake(_ entry: State.Entry, on isolation: isolated any Actor) async {
        await withCheckedContinuation { (advancement: CheckedContinuation<Void, Never>) in
            entry.continuation.resume(returning: Acknowledgement(continuation: advancement))
        }
    }
}
