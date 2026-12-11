extension Clock.Test {
    @frozen public struct Timeline<Instant: Comparable, Element> {
        public private(set) var now: Instant
        private var last: UInt64 = 0
        private var entries: [Entry] = []

        public init(now: Instant) {
            self.now = now
        }
    }
}

extension Clock.Test.Timeline: Sendable where Instant: Sendable, Element: Sendable {}

extension Clock.Test.Timeline {
    public var isEmpty: Bool { entries.isEmpty }

    public var next: Instant? {
        earliest.map { entries[$0].deadline }
    }

    public mutating func reserve() -> Place {
        last &+= 1
        return Place(rawValue: last)
    }

    public mutating func insert(_ element: Element, at deadline: Instant, place: Place) {
        entries.removeAll { $0.place == place }
        entries.append(Entry(place: place, deadline: deadline, element: element))
    }

    @discardableResult
    public mutating func insert(_ element: Element, at deadline: Instant) -> Place {
        let place = reserve()
        insert(element, at: deadline, place: place)
        return place
    }

    @discardableResult
    public mutating func remove(_ place: Place) -> Element? {
        guard let index = entries.firstIndex(where: { $0.place == place }) else { return nil }
        return entries.remove(at: index).element
    }

    public mutating func advance(to target: Instant) -> Element? {
        guard let index = earliest, entries[index].deadline <= target else {
            now = max(now, target)
            return nil
        }
        let entry = entries.remove(at: index)
        now = max(now, entry.deadline)
        return entry.element
    }

    private var earliest: Int? {
        entries.indices.min {
            (entries[$0].deadline, entries[$0].place) < (entries[$1].deadline, entries[$1].place)
        }
    }
}
