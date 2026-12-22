#if Interposed && canImport(Darwin)
    public import Tagged
    public import Time

    extension Tagged where Tag == Clock.Interposed, Underlying == Time.Instant {
        public static var origin: Self { Self(Time.Instant(secondsSinceUnixEpoch: 0)) }
    }
#endif
