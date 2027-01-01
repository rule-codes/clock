import Clock_Concurrency
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `Clock.Protocol where Duration is Swift.Duration Tests` {
    static let start = Clock.Test().now

    static let endless: [Duration] = [.seconds(Int64.max), Duration(attoseconds: .max), .seconds(Int64.max / 2)]

    static let limits: [(Duration, Clock.Deadline<Clock.Test.Instant>)] = [
        (.seconds(5), .at(start.advanced(by: .seconds(5)))),
        (.zero, .at(start)),
        (.seconds(-5), .at(start)),
        (Duration(attoseconds: .min), .at(start)),
        (.seconds(3_155_760_000 as Int64) - .seconds(1), .at(start.advanced(by: .seconds(3_155_759_999 as Int64)))),
        (.seconds(3_155_760_000 as Int64), .never),
        (.seconds(Int64.max / 2), .never),
        (.seconds(Int64.max), .never),
        (Duration(attoseconds: .max), .never),
    ]

    @Test(arguments: limits)
    func `a limit that no clock can reach has no deadline, and one below zero is over`(limit: Duration, deadline: Clock.Deadline<Clock.Test.Instant>) {
        #expect(Clock.Test().deadline(in: limit) == deadline)
    }

    @Test(.bug("https://github.com/rule-codes/Issues/issues/426"), arguments: endless)
    func `work within a limit that no clock can reach gives its value`(limit: Duration) async throws {
        #expect(try await ContinuousClock().within(limit) { 7 } == 7)
        let clock = Clock.Test()
        #expect(try await clock.within(limit) { 7 } == 7)
        try clock.check()
    }

    @Test(.bug("https://github.com/rule-codes/Issues/issues/426"))
    func `work within a limit far below zero starts cancelled`() async throws {
        #expect(try await ContinuousClock().within(Duration(attoseconds: .min)) { Task.isCancelled })
        let clock = Clock.Test()
        #expect(try await clock.within(Duration(attoseconds: .min)) { Task.isCancelled })
        try clock.check()
    }

    @Test(.bug("https://github.com/rule-codes/Issues/issues/426"), arguments: endless)
    func `a sleep that no clock can reach lasts until it is cancelled`(limit: Duration) async {
        let continuous = Task.immediate { try await ContinuousClock().sleep(for: limit) }
        let test = Task.immediate { try await Clock.Test().sleep(for: limit) }
        continuous.cancel()
        test.cancel()
        await #expect(throws: CancellationError.self) { try await continuous.value }
        await #expect(throws: CancellationError.self) { try await test.value }
    }

    @Test(.bug("https://github.com/rule-codes/Issues/issues/426"))
    func `a sleep for a time far below zero is over at once`() async throws {
        try await ContinuousClock().sleep(for: Duration(attoseconds: .min))
        let clock = Clock.Test()
        try await clock.sleep(for: Duration(attoseconds: .min))
        try clock.check()
    }

    @Test(.bug("https://github.com/rule-codes/Issues/issues/426"), arguments: endless)
    func `an interval that no clock can reach allows one pass`(interval: Duration) async {
        let task = Task.immediate { () -> Int in
            var passes = 0
            await ContinuousClock().run(every: interval) {
                passes += 1
                return false
            }
            return passes
        }
        task.cancel()
        #expect(await task.value == 1)
    }
}
