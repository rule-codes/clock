extension Clock {

    @frozen public enum Monotonic {}
}

extension Clock.Monotonic {
    public typealias Instant = Clock.Instant<Clock.Monotonic>
}
