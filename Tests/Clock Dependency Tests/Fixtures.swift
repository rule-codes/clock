#if Dependency
    import Clock_Dependency
    import Synchronization

    final class Recorder<Element: Sendable>: Sendable {
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        private let storage = Mutex<[Element]>([])

        func append(_ element: Element) {
            storage.withLock { $0.append(element) }
        }

        var elements: [Element] {
            storage.withLock { $0 }
        }
    }

    extension Clock {
        struct Recording: Clock.Nonsending {
            struct Instant: InstantProtocol {
                var offset: Swift.Duration

                func advanced(by duration: Swift.Duration) -> Self {
                    Self(offset: offset + duration)
                }

                func duration(to other: Self) -> Swift.Duration {
                    other.offset - offset
                }

                static func < (lhs: Self, rhs: Self) -> Bool {
                    lhs.offset < rhs.offset
                }
            }

            let sleeps: Recorder<Swift.Duration>

            var now: Instant { Instant(offset: .zero) }

            var minimumResolution: Swift.Duration { .zero }

            func sleep(until deadline: Instant, tolerance: Swift.Duration?) async {
                sleeps.append(deadline.offset)
            }
        }
    }
#endif
