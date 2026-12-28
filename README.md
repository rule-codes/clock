# clock

Use the Clock module to name points and deadlines on one clock's timeline without reading that clock: Clock.Instant<Domain> is an offset from the domain's reference point, and Clock.Deadline<Instant> is such an instant or .never; Clock.Continuous and Clock.Suspending are domains only and cannot tell the time.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/clock", branch: "main")`
- `.product(name: "Clock", package: "clock")`
- `.product(name: "Clock Concurrency", package: "clock")`
- `.product(name: "Clock Dependency", package: "clock")`, which needs `traits: ["Dependency"]` on the `.package` line
- `.product(name: "Clock Throttle", package: "clock")`, which needs `traits: ["Throttle"]` on the `.package` line
- `.product(name: "Clock Interposed", package: "clock")`, which needs `traits: ["Interposed"]` on the `.package` line
- `.product(name: "Clock Interposed Interposition", package: "clock")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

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
- `Clock.Continuous` (enum)
- `Clock.Continuous.Deadline` (typealias)
- `Clock.Continuous.Duration` (typealias)
- `Clock.Continuous.Instant` (typealias)
- `Clock.Deadline` (enum)
- `Clock.Deadline.Duration` (typealias)
- `Clock.Instant` (typealias)
- `Clock.Monotonic` (enum)
- `Clock.Monotonic.Instant` (typealias)
- `Clock.Suspending` (enum)
- `Clock.Suspending.Deadline` (typealias)
- `Clock.Suspending.Duration` (typealias)
- `Clock.Suspending.Instant` (typealias)

### Clock_Concurrency

- `Clock.Any` (struct)
- `Clock.Any.Instant` (struct)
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
- `Clock.Wall` (class)
- `Clock.Wall.Interval` (struct)

### Clock_Throttle

- `Clock.Limiter` (class)
- `Clock.Limiter.Error` (enum)
- `Clock.Retry` (struct)
- `Clock.Retry.Error` (enum)
- `Clock.Retry.Verdict` (enum)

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
