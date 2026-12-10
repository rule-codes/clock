import Clock_Concurrency
import Testing

enum `Clock.Test.Timeline Tests` {}

extension `Clock.Test.Timeline Tests` {
    @Suite
    struct `Clock.Test.Timeline` {
        typealias Timeline = Clock.Test.Timeline<Int, String>

        @Test
        func `advancing takes the earliest deadline first and equal deadlines by place`() {
            var timeline = Timeline(now: 0)
            timeline.insert("c", at: 2)
            timeline.insert("a", at: 1)
            timeline.insert("b", at: 1)

            #expect(timeline.next == 1)
            #expect(timeline.advance(to: 2) == "a")
            #expect(timeline.now == 1)
            #expect(timeline.advance(to: 2) == "b")
            #expect(timeline.advance(to: 2) == "c")
            #expect(timeline.now == 2)
            #expect(timeline.advance(to: 2) == nil)
            #expect(timeline.isEmpty)
        }

        @Test
        func `advancing with nothing due moves now to the target and keeps what is later`() {
            var timeline = Timeline(now: 0)
            timeline.insert("late", at: 5)

            #expect(timeline.advance(to: 3) == nil)
            #expect(timeline.now == 3)
            #expect(timeline.next == 5)
        }

        @Test
        func `now never moves backwards`() {
            var timeline = Timeline(now: 4)
            timeline.insert("past", at: 1)

            #expect(timeline.advance(to: 2) == "past")
            #expect(timeline.now == 4)
            #expect(timeline.advance(to: 2) == nil)
            #expect(timeline.now == 4)
        }

        @Test
        func `an element inserted at a reserved place keeps that place in line`() {
            var timeline = Timeline(now: 0)
            let first = timeline.reserve()
            timeline.insert("second", at: 1)
            timeline.insert("first", at: 1, place: first)

            #expect(timeline.advance(to: 1) == "first")
            #expect(timeline.advance(to: 1) == "second")
        }

        @Test
        func `inserting at a place replaces what waited there`() {
            var timeline = Timeline(now: 0)
            let place = timeline.insert("old", at: 1)
            timeline.insert("new", at: 3, place: place)

            #expect(timeline.advance(to: 2) == nil)
            #expect(timeline.advance(to: 3) == "new")
            #expect(timeline.isEmpty)
        }

        @Test
        func `removing withdraws the element and moves nothing`() {
            var timeline = Timeline(now: 0)
            let place = timeline.insert("gone", at: 1)

            #expect(timeline.remove(place) == "gone")
            #expect(timeline.remove(place) == nil)
            #expect(timeline.isEmpty)
            #expect(timeline.now == 0)
        }
    }
}
