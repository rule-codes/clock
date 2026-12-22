public import Tagged
internal import Time

extension Clock {

    @frozen public enum Continuous {}
}

extension Clock.Continuous {
    public typealias Duration = Swift::Duration
    public typealias Instant = Clock.Instant<Self>
    public typealias Deadline = Clock.Deadline<Instant>
}
