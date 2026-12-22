extension Clock {
    public enum Interruption<Failure: Swift.Error>: Swift.Error {
        case expired(Failure)
        case failed(Failure)
    }
}

extension Clock.Interruption: Equatable where Failure: Equatable {}
extension Clock.Interruption: Hashable where Failure: Hashable {}
