#if !hasFeature(Embedded)
    public import Clock

    extension Clock.Nonsending {
        public func within<Value: ~Copyable, Failure: Swift.Error>(
            _ deadline: Clock.Deadline<Instant>,
            isolation: isolated (any Actor)? = #isolation,
            _ work: nonisolated(nonsending) () async throws(Failure) -> Value
        ) async throws(Clock.Interruption<Failure>) -> Value {
            guard let instant = deadline.instant else {
                do throws(Failure) { return try await work() } catch { throw .failed(error) }
            }
            // SAFETY: only the child that runs the work writes it, and it is read after the group has waited for that child.
            nonisolated(unsafe) var outcome: Result<Value, Failure>?
            var expired = deadline.hasExpired(at: now)
            await withoutActuallyEscaping(work) { work in
                // SAFETY: the work runs on the caller's actor while the caller waits for it, so the two never use a captured value at once.
                nonisolated(unsafe) let lent = Clock.Lent(work: work)
                await withTaskGroup(of: Bool.self) { group in
                    if expired {
                        group.cancelAll()
                    } else {
                        group.addTask { await reaches(instant, isolation: isolation) }
                    }
                    group.addTask {
                        unsafe outcome = await lent.run(isolation: isolation)
                        return false
                    }
                    if await group.next() == true { expired = true }
                    group.cancelAll()
                    await group.waitForAll()
                }
            }
            switch unsafe outcome.take() {
            case .success(let value): return value
            case .failure(let error): throw expired ? .expired(error) : .failed(error)
            case nil: preconditionFailure("the group waits for the work")
            }
        }

        public func within<Value: ~Copyable, Failure: Swift.Error>(
            _ limit: Duration,
            isolation: isolated (any Actor)? = #isolation,
            _ work: nonisolated(nonsending) () async throws(Failure) -> Value
        ) async throws(Clock.Interruption<Failure>) -> Value {
            try await within(.at(now.advanced(by: limit)), isolation: isolation, work)
        }

        private func reaches(_ instant: Instant, isolation: isolated (any Actor)?) async -> Bool {
            do {
                try await sleep(until: instant, tolerance: nil)
                return true
            } catch {
                return false
            }
        }
    }

    extension Clock {
        fileprivate struct Lent<Value: ~Copyable, Failure: Swift.Error> {
            let work: nonisolated(nonsending) () async throws(Failure) -> Value
        }
    }

    extension Clock.Lent where Value: ~Copyable {
        fileprivate func run(isolation: isolated (any Actor)?) async -> sending Result<Value, Failure> {
            // SAFETY: the one caller of this function hands the result to the waiting scope, and nothing else keeps it.
            nonisolated(unsafe) let result: Result<Value, Failure>
            do throws(Failure) {
                unsafe result = .success(try await work())
            } catch {
                unsafe result = .failure(error)
            }
            return unsafe result
        }
    }
#endif
