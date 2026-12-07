import Synchronization
import Tagged
import Time
import _Concurrency

extension Clock.Test {

    struct State: Sendable {
        var now: Instant
        var minimumResolution: Duration
        var nextID: UInt64
        var suspensions: [Entry]
    }
}
