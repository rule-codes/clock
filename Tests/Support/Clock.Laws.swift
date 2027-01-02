public import Clock
public import Clock_Concurrency

extension Clock {
    public enum Laws {}
}

extension Clock.Laws {
    public static func sleep<C: Clock.`Protocol`>(_ clock: C, wakesNoEarlierThan deadline: C.Instant) async -> Bool {
        do {
            try await clock.sleep(until: deadline, tolerance: nil)
        } catch {
            return Task.isCancelled
        }
        return clock.now >= deadline
    }
}
