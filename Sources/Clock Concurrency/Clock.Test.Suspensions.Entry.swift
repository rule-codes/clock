public import _Concurrency

extension Clock.Test.Suspensions {
    struct Entry: Sendable {
        let isolation: (any Actor)?
        let continuation: CheckedContinuation<Clock.Test.Acknowledgement?, Never>
    }
}
