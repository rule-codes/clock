import Synchronization
import Tagged
import Time
import _Concurrency

extension Clock.Test {

    struct State: Sendable {
        var timeline: Timeline<Instant, Entry>
        var minimumResolution: Duration
    }
}
