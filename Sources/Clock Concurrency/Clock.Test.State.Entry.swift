public import _Concurrency

extension Clock.Test.State {
    struct Entry: Sendable {
        let id: UInt64
        let deadline: Clock.Test.Instant
        let isolation: any Actor
        let continuation: CheckedContinuation<Clock.Test.Acknowledgement?, Never>
    }
}
