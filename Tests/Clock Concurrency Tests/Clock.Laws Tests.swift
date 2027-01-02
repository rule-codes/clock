import Clock_Concurrency
import Clock_Test_Support
import Testing

@Suite struct `Clock.Laws Tests` {
    @Test(arguments: [Duration.seconds(-1), .zero, .seconds(1), .seconds(3_600)])
    func `a sleep ends no earlier than its deadline`(offset: Duration) async {
        let clock = Clock.Immediate()
        #expect(await Clock.Laws.sleep(clock, wakesNoEarlierThan: clock.now.advanced(by: offset)))
    }
}
