extension Clock.Test.Timeline {
    @usableFromInline struct Entry {
        @usableFromInline let place: Place
        @usableFromInline let deadline: Instant
        @usableFromInline let element: Element

        @usableFromInline
        init(place: Place, deadline: Instant, element: Element) {
            self.place = place
            self.deadline = deadline
            self.element = element
        }
    }
}

extension Clock.Test.Timeline.Entry: Sendable where Instant: Sendable, Element: Sendable {}
