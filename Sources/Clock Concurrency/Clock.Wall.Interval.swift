extension Clock.Wall {
    @frozen public struct Interval: Hashable, Sendable {
        public let duration: Swift.Duration

        public init?(_ duration: Swift.Duration) {
            guard duration > .zero else { return nil }
            self.duration = duration
        }

        private init(positive duration: Swift.Duration) {
            self.duration = duration
        }
    }
}

extension Clock.Wall.Interval {
    public static var second: Self { Self(positive: .seconds(1)) }
}
