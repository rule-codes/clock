public import _Concurrency

extension Clock.Test.Suspensions {
    struct Entry: Sendable {
        let isolation: (any Actor)?
        let continuation: CheckedContinuation<Clock.Test.Acknowledgement?, Never>
    }
}

extension Clock.Test.Suspensions.Entry {
    func resume(_ acknowledgement: Clock.Test.Acknowledgement?) {
        continuation.resume(returning: acknowledgement)
    }
}
