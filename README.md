# clock

Use the `Clock` module to name points and deadlines on one clock's timeline without reading that clock: `Clock.Instant<Domain>` is an offset from the domain's reference point, and `Clock.Deadline<Instant>` is such an instant or `.never`; `Clock.Continuous`, `Clock.Suspending` and `Clock.Monotonic` are domains only and cannot tell the time. Use the `Clock Concurrency` module when code has to sleep and a test has to control when it wakes: write that code against `Clock.Nonsending`, pass `Swift.ContinuousClock` or `Swift.SuspendingClock` in production, `Clock.Test` in a test that steps time, `Clock.Immediate` in a test that should not wait at all, and `Clock.Unimplemented` where no sleep is expected; `Clock.Any` erases any of them. For a wall-clock instant measured from the Unix epoch, use `Time.Instant` from time instead. With the trait `Dependency`, `Clock Dependency` adds `Dependency.Values.clock` and `Dependency.Values.continuous` for the package dependency.

Use this package when a test must control time in code that reads the machine's clock directly, not through a clock it is handed: Core Animation's media time, a run loop's timers, a framework that calls `mach_absolute_time`. `Clock.Interposed`, nested in clock's `Clock`, is the process's own uptime as every image of the process reads it, which a test freezes and then moves on by exactly the time it chooses, however long the wall clock runs. It is also a clock of Swift's own (`Clock.Nonsending` of clock), so code that takes a clock and sleeps keeps step with the same time. The executable that uses it has the `Clock Interposed Interposition` library in it from launch; the clock needs a process of its own, since every thread and framework in it reads the same frozen time. Where the code under test takes a clock as a value and nothing else in the process must keep step, clock's `Clock.Test` needs no library and no process of its own. The `Clock Throttle` target holds `Clock.Limiter`, a `Throttle.Table` that tasks share, read against a clock; it builds with the trait `Throttle`. `Clock Interposed` builds with the trait `Interposed`.

## Laws

- Instants of different domains share their representation but never mix: assigning, comparing or measuring a `Clock.Suspending.Instant` against a `Clock.Continuous.Deadline` does not compile, and neither does adding two instants, scaling one, or reading one as a Unix time.
- `Clock.Deadline` orders every `.at` before `.never`. `.never` never expires and has no remaining time (`nil`). A deadline at `d` has expired at every instant `>= d`, and its remaining time is zero from then on; computing it never subtracts a later instant from an earlier one, so it cannot overflow.
- `Clock.Test` moves only when `advance` or `run` moves it, and never backwards: advancing to an earlier instant or by a negative duration stops the program. Advancing wakes each sleep due by the target, earliest deadline first and, among equal deadlines, in the order the sleeps began; the clock reads the sleep's deadline while it wakes. Each sleeper is resumed on the actor it slept from, and the advance continues only once that sleeper has slept again or finished, so every effect of the wake-up has landed when `advance` returns. `run` advances until no sleep is pending, including sleeps that woken work starts, and does not return while work sleeps forever. A sleep whose deadline is not after `now` returns at once.
- `Clock.Test.Timeline` is that order as a value, for any comparable instant and any element, and suspends nothing: `advance(to:)` takes one element due by the target, earliest deadline first and, among equal deadlines, earliest place first, and moves `now` to its deadline; with nothing due it moves `now` to the target. `now` never moves backwards, so an element whose deadline has passed is taken with `now` unmoved. A place is reserved in order, holds one element at a time, and can be used again; `remove` withdraws its element and moves nothing. `Clock.Test` keeps its sleepers in one.
- `Clock.Test.Suspensions<Instant>` is the waiting and waking of `Clock.Test`, for any comparable instant: `wait(until:unless:)` waits on the caller's actor until an advance reaches the deadline, unless its closure, which reads `now` together with the start of the wait, says the sleep returns at once; `advance(to:)` wakes as `Clock.Test` does and moves `now` to the target, never backwards and without stopping the program for an earlier target. A clock of another instant or duration holds one and decides itself what its `now` is and which sleep waits. `Clock.Test` is the case of the instant `Tagged<Clock.Test, Time.Instant>`, a real instant of rule.codes' one time axis that its tag keeps apart, with its own laws on top; `Clock.Test` stays concrete and the generic part stays beneath it.
- A `Clock.Test` sleep from a nonisolated context stops the program, since it has no actor to resume on deterministically.
- Cancellation: a `Clock.Test` sleep that is cancelled before or while it waits is withdrawn without moving the clock and throws as `Task.checkCancellation()` does. A `Clock.Immediate` sleep checks cancellation before it does anything.
- `Clock.Immediate` sleeps return at once and move `now` to the deadline, unless the deadline is earlier: `now` never moves backwards.
- `within(_:_:)` on a clock runs work under a deadline. At the deadline it cancels the work, and only the work: the caller's task is not cancelled. It returns only after the work has stopped, so work that ignores cancellation holds it past the deadline. Work that ends with a value gives that value, also after the deadline. Work that throws is `.expired` when the deadline came first and `.failed` otherwise; both carry the work's own error. The work and the sleep run on the caller's actor. A deadline that has passed starts the work cancelled, and `.never` starts no sleep.
- `Clock.Test.check()` throws while any sleep is pending.
- Any sleep on `Clock.Unimplemented` stops the program.
- `Clock.Any` passes the caller's actor through to the clock it wraps. Its instant is the duration from the wrapped clock's `now` at the moment it was wrapped, so an instant of one `Clock.Any` read on another is taken as the same duration from that clock's moment of wrapping.
- `Clock.Continuous.Deadline.Next` keeps a deadline to whole nanoseconds, truncating the rest and clamping an offset before the reference point to it. Its stores and reads are atomic, with release and acquire ordering.
- Under Embedded Swift, `Clock Concurrency` contributes nothing beyond re-exporting `Clock`.

### Interposed clock

- The `Clock Interposed Interposition` library replaces four ways of reading the machine's uptime for every other image of the process: `mach_absolute_time`, `mach_continuous_time`, `mach_approximate_time` and, where QuartzCore is, `CACurrentMediaTime`, whose replacement the target `Clock Quartz Core` holds inside the same library. Until the clock is frozen they pass straight through. `freeze()` freezes all four at that instant; from then on they move only by `advance`, by exactly the time advanced. Freezing a frozen clock does nothing, and nothing thaws it: it stays frozen until the process ends.
- The library is a dynamic library because the mechanism needs one: the dynamic linker binds every other image's calls to the replacements only for a library that is in the process at launch, and never replaces calls inside the image that holds the replacements, so the code built into the executable itself would not be replaced. Link the `Clock Interposed Interposition` product into the executable, or start the executable with `DYLD_INSERT_LIBRARIES` naming the built library, which the system ignores for hardened and system binaries.
- `Clock.Interposed()` fails with `.absent` without the library in the process and with `.unhooked` with a library loaded after launch, whose replacements are not bound; in both cases nothing is frozen. It learns which by asking the library to answer the calling thread's next `mach_absolute_time` with `UInt64.max` and reading it from its own image. Every `Clock.Interposed` is a handle on the one clock of the process.
- The replacements run from the first read of uptime in the process, before the Swift runtime has initialized anything and before any thread has thread-local storage. So the library is Swift that calls nothing of the runtime: its state is global integers with literal initializers, which the dynamic linker places initialized in the image's data, read and written atomically through their addresses and exempt from exclusivity checks, and its interposition table is a constant in the `__DATA,__interpose` section. No C is needed.
- The clock counts whole nanoseconds from the freeze and never runs backwards. `elapsed` is the time advanced since the freeze, and `now` is `Instant.origin` advanced by it; before the freeze both stand at zero. `advance(to:)` and `advance(by:)` cut to whole nanoseconds, and refuse an instant before `now` with `.backwards`, one past what 64 bits of nanoseconds count with `.beyond`, and any advance before the freeze with `.running`, moving nothing.
- What the clock does not reach: the wall clock (`gettimeofday`, `CLOCK_REALTIME`), `CLOCK_MONOTONIC`, and other processes. Waits follow from which clock they read. A run-loop timer set while the clock is frozen fires only once the clock has been advanced past its fire time. A dispatch deadline and `Task.sleep` on the system's clocks are waited out by the kernel in real time; a sleep on `Clock.Interposed` is not. Measured on macOS 27.2 on Apple silicon; no other platform was tried.
- `sleep(until:tolerance:)` returns at once, without suspending, for a deadline the clock has reached; otherwise it suspends, holding no thread, until an advance reaches the deadline, never by the wall clock. A sleep begun before the freeze is measured from `Instant.origin`. The sleeps an advance reaches are resumed one after another, earliest deadline first and, among equal ones, in the order they began: the advance resumes the first and returns, and each, as it resumes on the actor it slept on, resumes the next, so the sleeps of one actor run in that order, each up to its next suspension before the next begins. A sleeper reads `now` as the instant advanced to. A task cancelled before or while it sleeps throws `CancellationError` at once, the clock unmoved, and a later advance does not resume it. The tolerance is not used.
- The mechanism is Apple's: the dynamic linker's interpose section and the Mach calls that read uptime. On any other platform the package builds, the library holds nothing, and `Clock.Interposed()` fails with `.absent`.
- With the trait `Dependency`, `Dependency.Values.clock` is an immediate clock in the test and preview modes, so sleeps return at once. `Dependency.Values.continuous` is the real continuous clock when live and wakes at once in tests. Under Embedded Swift it is a `Clock.Hosted` the program sets; it has no live value, so reading it unset fails.

## Notice

The test clock and the nonsending clock protocol (`Sources/Clock Concurrency/Clock.Test*.swift`, `Sources/Clock Concurrency/Clock.Nonsending.swift`, and one test in `Tests/Clock Concurrency Tests/Clock.Test Tests.swift`) are ported from [pointfreeco/swift-clocks](https://github.com/pointfreeco/swift-clocks).

Those parts are under the MIT License:

```
MIT License

Copyright (c) 2022 Point-Free

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
