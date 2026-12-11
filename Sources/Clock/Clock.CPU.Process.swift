extension Clock.CPU {

    @frozen public enum Process {}
}

extension Clock.CPU.Process {
    public typealias Instant = Clock.Instant<Clock.CPU.Process>
}
