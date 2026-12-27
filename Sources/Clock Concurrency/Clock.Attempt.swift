#if !hasFeature(Embedded)
    import _Concurrency

    extension Clock {
        @safe final class Attempt<Value: ~Copyable, Failure: Swift.Error> {
            var outcome: Result<Value, Failure>?
            private var isOpen = false
            private var waiting: UnsafeContinuation<Void, Never>?
        }
    }

    extension Clock.Attempt where Value: ~Copyable {
        nonisolated(nonsending)
            func opened() async
        {
            if !isOpen { unsafe await withUnsafeContinuation { unsafe waiting = $0 } }
        }

        func open() {
            isOpen = true
            unsafe waiting?.resume()
        }
    }
#endif
