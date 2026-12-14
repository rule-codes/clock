#if Interposed
    import Synchronization

    extension Clock.Interposed {
        final class Sleepers: Sendable {
            // swift-linter:disable:next lock without reason
            // REASON: the sleepers are woken from the synchronous `advance` of a test and from cancellation handlers, which cannot await an actor; the state is compound.
            let state = Mutex(State())
        }
    }

    extension Clock.Interposed.Sleepers {
        func wait<A: Actor>(
            until deadline: Clock.Interposed.Instant,
            on actor: isolated A,
            reading library: Clock.Interposed.Library
        ) async throws(CancellationError) {
            guard let order = try begin(deadline, library) else { return }
            let turn = await withTaskCancellationHandler(
                operation: {
                    _ = actor
                    return await withCheckedContinuation { register(deadline, order, library, $0) }
                },
                onCancel: { withdraw(order) },
                isolation: actor
            )
            try end(turn)
        }

        func wait(until deadline: Clock.Interposed.Instant, reading library: Clock.Interposed.Library) async throws(CancellationError) {
            guard let order = try begin(deadline, library) else { return }
            let turn = await withTaskCancellationHandler(
                operation: { await withCheckedContinuation { register(deadline, order, library, $0) } },
                onCancel: { withdraw(order) }
            )
            try end(turn)
        }

        func reached(_ deadline: Clock.Interposed.Instant, _ library: Clock.Interposed.Library) -> Bool {
            Clock.Interposed.Instant.origin.duration(to: deadline) <= .nanoseconds(library.elapsed())
        }

        func begin(_ deadline: Clock.Interposed.Instant, _ library: Clock.Interposed.Library) throws(CancellationError) -> UInt64? {
            if Task.isCancelled { throw CancellationError() }
            guard !reached(deadline, library) else { return nil }
            return state.withLock { state in
                defer { state.next &+= 1 }
                return state.next
            }
        }

        func end(_ turn: Bool) throws(CancellationError) {
            if turn { wake() }
            if Task.isCancelled { throw CancellationError() }
        }

        func register(
            _ deadline: Clock.Interposed.Instant,
            _ order: UInt64,
            _ library: Clock.Interposed.Library,
            _ continuation: CheckedContinuation<Bool, Never>
        ) {
            let now = state.withLock { state -> Bool in
                guard !Task.isCancelled, !reached(deadline, library) else { return true }
                state.waiting.append(Sleeper(deadline: deadline, order: order, continuation: continuation))
                return false
            }
            if now { continuation.resume(returning: false) }
        }

        func withdraw(_ order: UInt64) {
            let withdrawn = state.withLock { state -> CheckedContinuation<Bool, Never>? in
                if let index = state.waiting.firstIndex(where: { $0.order == order }) {
                    return state.waiting.remove(at: index).continuation
                }
                if let index = state.due.firstIndex(where: { $0.order == order }) {
                    return state.due.remove(at: index).continuation
                }
                return nil
            }
            withdrawn?.resume(returning: false)
        }

        func advance(by nanoseconds: UInt64, on library: Clock.Interposed.Library) {
            let first = state.withLock { state -> Sleeper? in
                library.advance(nanoseconds)
                let reached = state.waiting.filter { self.reached($0.deadline, library) }
                state.waiting.removeAll { self.reached($0.deadline, library) }
                state.due += reached.sorted { ($0.deadline, $0.order) < ($1.deadline, $1.order) }
                guard !state.waking, !state.due.isEmpty else { return nil }
                state.waking = true
                return state.due.removeFirst()
            }
            first?.continuation.resume(returning: true)
        }

        func wake() {
            let next = state.withLock { state -> Sleeper? in
                guard !state.due.isEmpty else {
                    state.waking = false
                    return nil
                }
                return state.due.removeFirst()
            }
            next?.continuation.resume(returning: true)
        }
    }
#endif
