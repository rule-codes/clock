public import Time

extension Clock {

    public final class Wall: Sendable {
        private let read: @Sendable () -> Time.Instant

        public init(read: @escaping @Sendable () -> Time.Instant) {
            self.read = read
        }
    }
}

extension Clock.Wall {

    public var now: Time.Instant { read() }

    public convenience init(fixed instant: Time.Instant) {
        self.init(read: { instant })
    }
}
