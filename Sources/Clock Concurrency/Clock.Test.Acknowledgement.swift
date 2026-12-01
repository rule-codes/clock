import _Concurrency

extension Clock.Test {
    /// Handed to a woken sleep: the advance that woke it, waiting for the sleep to return.
    struct Acknowledgement: Sendable {
        let continuation: CheckedContinuation<Void, Never>
    }
}
