# clock

Use the Clock module to name points and deadlines on one clock's timeline without reading that clock: Clock.Instant<Domain> is an offset from the domain's reference point, and Clock.Deadline<Instant> is such an instant or .never; Clock.Continuous and Clock.Suspending are domains only and cannot tell the time.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/clock", branch: "main")`
- `.product(name: "Clock", package: "clock")`
- `.product(name: "Clock Concurrency", package: "clock")`
- `.product(name: "Clock Dependency", package: "clock")`
- `.product(name: "Clock Throttle", package: "clock")`
- `.product(name: "Clock Interposed", package: "clock")`
- `.product(name: "Clock Interposed Interposition", package: "clock")`

## Products

- `Clock` (library)
- `Clock Concurrency` (library)
- `Clock Dependency` (library)
- `Clock Throttle` (library)
- `Clock Interposed` (library)
- `Clock Interposed Interposition` (library)

## Traits

- `Dependency`
- `Throttle`
- `Interposed`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Clock

- `Clock` (enum)
- `Clock.CPU` (enum)
- `Clock.CPU.Process` (enum)
- `Clock.CPU.Process.Instant` (typealias)
- `Clock.CPU.Thread` (enum)
- `Clock.CPU.Thread.Instant` (typealias)
- `Clock.Continuous` (struct)
- `Clock.Continuous.Deadline` (typealias)
- `Clock.Continuous.Duration` (typealias)
- `Clock.Continuous.Instant` (typealias)
- `Clock.Deadline` (enum)
- `Clock.Deadline.Duration` (typealias)
- `Clock.Instant` (typealias)
- `Clock.Monotonic` (enum)
- `Clock.Monotonic.Instant` (typealias)
- `Clock.Suspending` (struct)
- `Clock.Suspending.Deadline` (typealias)
- `Clock.Suspending.Duration` (typealias)
- `Clock.Suspending.Instant` (typealias)

### Clock_Concurrency

- `Clock.Any` (struct)
- `Clock.Any.Instant` (struct)
- `Clock.Deadline.Next` (class)
- `Clock.Hosted` (class)
- `Clock.Hosted.Instant` (typealias)
- `Clock.Immediate` (class)
- `Clock.Immediate.Instant` (typealias)
- `Clock.Interruption` (enum)
- `Clock.Protocol` (protocol)
- `Clock.Test` (class)
- `Clock.Test.Duration` (typealias)
- `Clock.Test.Instant` (typealias)
- `Clock.Test.Suspension` (enum)
- `Clock.Test.Suspension.Error` (struct)
- `Clock.Test.Suspensions` (class)
- `Clock.Test.Timeline` (struct)
- `Clock.Test.Timeline.Place` (struct)
- `Clock.Unimplemented` (struct)
- `Clock.Unimplemented.Instant` (typealias)
- `Clock.Wall` (class)

### Clock_Interposed

- `Clock.Interposed` (struct)
- `Clock.Interposed.Error` (enum)
- `Clock.Interposed.Instant` (typealias)

### Clock_Throttle

- `Clock.Limiter` (class)
- `Clock.Limiter.Error` (enum)
- `Clock.Retry` (struct)
- `Clock.Retry.Error` (enum)
- `Clock.Retry.Verdict` (enum)

## Sleeping until an instant of wall time

``try await wall.sleep(until: instant, on: ContinuousClock())`` returns once `Clock.Wall` reads `instant` or later, at once when it already does, and throws `CancellationError` when the task is cancelled or the pacing clock's sleep fails.

No platform is given a timer on the wall clock: Linux, Apple platforms, Windows and Embedded all check the wall at intervals, sleeping in between on the clock passed as `on`. The interval is `checking`, one second unless stated, and the last one is cut to the time that remains.

The greatest delay is one interval, plus what the scheduler adds to a sleep:

- after the instant;
- after the system's clock is set forward past it;
- after a machine that slept past it wakes, counted in time the machine is awake.

A system clock set back is followed: the sleep lasts until the wall reads the instant.

A test moves wall time by hand: build `Clock.Wall(read:)` over a value the test sets, pass a `Clock.Test` as `on`, and advance it by an interval. A wall that never moves, as `Clock.Wall(fixed:)`, ends a sleep for a later instant only by cancellation, so do not pace it with a `Clock.Immediate`.

## Notice

``Clock.`Protocol` `` differs from Swift's own `Clock` in one way: its `sleep` keeps its caller's actor.

The test clock and that protocol (`Sources/Clock Concurrency/Clock.Test*.swift`, `Sources/Clock Concurrency/Clock.Protocol.swift`, and one test in `Tests/Clock Concurrency Tests/Clock.Test Tests.swift`) are ported from [pointfreeco/swift-clocks](https://github.com/pointfreeco/swift-clocks).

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
