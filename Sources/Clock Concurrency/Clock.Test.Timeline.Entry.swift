extension Clock.Test.Timeline {
    @usableFromInline struct Entry {
        let place: Place
        let deadline: Instant
        let element: Element
    }
}

extension Clock.Test.Timeline.Entry: Sendable where Instant: Sendable, Element: Sendable {}
