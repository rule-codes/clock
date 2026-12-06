extension Clock.CPU {

    /// The processor time the whole process has spent.
    public enum Process {}
}

extension Clock.CPU.Process {
    public typealias Instant = Clock.Instant<Clock.CPU.Process>
}
