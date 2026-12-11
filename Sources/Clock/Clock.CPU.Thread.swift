extension Clock.CPU {

    @frozen public enum Thread {}
}

extension Clock.CPU.Thread {
    public typealias Instant = Clock.Instant<Clock.CPU.Thread>
}
