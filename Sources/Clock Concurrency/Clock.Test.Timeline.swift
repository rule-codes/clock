extension Clock.Test {
    @frozen public struct Timeline<Instant: Comparable, Element> {
        @usableFromInline internal var _now: Instant
        @usableFromInline internal var last: UInt64 = 0
        @usableFromInline internal var entries: [Entry] = []

        @inlinable
        public init(now: Instant) {
            self._now = now
        }
    }
}

extension Clock.Test.Timeline: Sendable where Instant: Sendable, Element: Sendable {}

extension Clock.Test.Timeline {
    @inlinable
    public var isEmpty: Bool { entries.isEmpty }

    @inlinable
    public var next: Instant? {
        earliest.map { entries[$0].deadline }
    }

    @inlinable
    public mutating func reserve() -> Place {
        last &+= 1
        return Place(rawValue: last)
    }

    @inlinable
    public mutating func insert(_ element: Element, at deadline: Instant, place: Place) {
        entries.removeAll { $0.place == place }
        entries.append(Entry(place: place, deadline: deadline, element: element))
    }

    @inlinable
    @discardableResult
    public mutating func insert(_ element: Element, at deadline: Instant) -> Place {
        let place = reserve()
        insert(element, at: deadline, place: place)
        return place
    }

    @inlinable
    @discardableResult
    public mutating func remove(_ place: Place) -> Element? {
        guard let index = entries.firstIndex(where: { $0.place == place }) else { return nil }
        return entries.remove(at: index).element
    }

    @inlinable
    public mutating func advance(to target: Instant) -> Element? {
        guard let index = earliest, entries[index].deadline <= target else {
            _now = max(_now, target)
            return nil
        }
        let entry = entries.remove(at: index)
        _now = max(_now, entry.deadline)
        return entry.element
    }

    @usableFromInline
    internal var earliest: Int? {
        @inlinable get {
            var found: Int?
            for index in entries.indices {
                guard let best = found else {
                    found = index
                    continue
                }
                let (deadline, leading) = (entries[index].deadline, entries[best].deadline)
                if deadline < leading || (deadline == leading && entries[index].place < entries[best].place) { found = index }
            }
            return found
        }
    }
}

extension Clock.Test.Timeline {
    @inlinable
    public var now: Instant { _now }
}
