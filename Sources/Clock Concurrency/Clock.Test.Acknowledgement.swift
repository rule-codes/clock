import _Concurrency

extension Clock.Test {
    struct Acknowledgement: Sendable {
        let continuation: CheckedContinuation<Void, Never>
    }
}
