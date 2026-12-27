import Cardinal
public import _Concurrency

extension Clock.Test.Suspensions {
    struct Watcher: Sendable {
        let place: Clock.Test.Timeline<Instant, Entry>.Place
        let count: Cardinal
        let deadline: Instant?
        let continuation: CheckedContinuation<Void, Never>
    }
}
