import Clock

func requireRuntime<C: Swift::Clock>(_ clock: C.Type) {}
func invalid() { requireRuntime(Clock.Continuous.self) }
