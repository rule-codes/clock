import Synchronization
import _Concurrency

extension Clock.Hosted {
    final class Wake: Sendable {
        private let continuation: CheckedContinuation<Void, Never>
        private let fired = Atomic<Bool>(false)

        init(_ continuation: CheckedContinuation<Void, Never>) {
            self.continuation = continuation
        }
    }
}

extension Clock.Hosted.Wake {
    func fire() {
        if !fired.exchange(true, ordering: .relaxed) { continuation.resume() }
    }
}
