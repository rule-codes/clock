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
        earliest?.deadline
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
        entries.firstIndex { $0.place == place }.map { take(at: $0) }
    }

    @inlinable
    public mutating func advance(to target: Instant) -> Element? {
        guard let (index, deadline, _) = earliest, deadline <= target else {
            _now = max(_now, target)
            return nil
        }
        _now = max(_now, deadline)
        return take(at: index)
    }

    @inlinable
    internal mutating func take(at index: Int) -> Element {
        entries.remove(at: index).element
    }

    @usableFromInline
    internal var earliest: (index: Int, deadline: Instant, place: Place)? {
        @inlinable get {
            var found: (index: Int, deadline: Instant, place: Place)?
            for index in entries.indices {
                let (deadline, place) = (entries[index].deadline, entries[index].place)
                if let best = found, (best.deadline, best.place) < (deadline, place) { continue }
                found = (index, deadline, place)
            }
            return found
        }
    }
}

extension Clock.Test.Timeline {
    @inlinable
    public var now: Instant { _now }
}
