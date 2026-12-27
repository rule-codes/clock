import Cardinal

extension Clock.Test.Suspensions {
    struct State: Sendable {
        var timeline: Clock.Test.Timeline<Instant, Entry>
        var watchers: [Watcher] = []
    }
}

extension Clock.Test.Suspensions.State {
    func holds(_ count: Cardinal, until deadline: Instant?) -> Bool {
        let sleepers = timeline.entries.count { deadline == nil || $0.deadline == deadline }
        return count <= Cardinal(UInt(sleepers))
    }

    mutating func satisfied() -> [Clock.Test.Suspensions<Instant>.Watcher] {
        let ready = watchers.filter { holds($0.count, until: $0.deadline) }
        watchers = watchers.filter { !holds($0.count, until: $0.deadline) }
        return ready
    }

    mutating func withdraw(_ place: Clock.Test.Timeline<Instant, Clock.Test.Suspensions<Instant>.Entry>.Place) -> Clock.Test.Suspensions<Instant>.Watcher? {
        watchers.firstIndex { $0.place == place }.map { watchers.remove(at: $0) }
    }
}
