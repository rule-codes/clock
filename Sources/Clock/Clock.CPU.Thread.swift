extension Clock.CPU {

    /// The processor time the calling thread has spent.
    public enum Thread {}
}

extension Clock.CPU.Thread {
    public typealias Instant = Clock.Instant<Clock.CPU.Thread>
}
