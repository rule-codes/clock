public import Tagged
internal import Time

extension Clock {

    @frozen public enum Suspending {}
}

extension Clock.Suspending {
    public typealias Duration = Swift::Duration
    public typealias Instant = Clock.Instant<Self>
    public typealias Deadline = Clock.Deadline<Instant>
}
