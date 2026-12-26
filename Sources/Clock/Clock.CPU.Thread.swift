extension Clock.CPU {

    public enum Thread {}
}

extension Clock.CPU.Thread {
    public typealias Instant = Clock.Instant<Clock.CPU.Thread>
}
