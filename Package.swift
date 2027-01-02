// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "clock",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Clock", targets: ["Clock"]),
        .library(name: "Clock Test Support", targets: ["Clock Test Support"]),
        .library(name: "Clock Concurrency", targets: ["Clock Concurrency"]),
        .library(name: "Clock Dependency", targets: ["Clock Dependency"]),
        .library(name: "Clock Throttle", targets: ["Clock Throttle"]),
        .library(name: "Clock Interposed", targets: ["Clock Interposed"]),
        // swift-linter:disable:next target kind
        // REASON: the interposition needs a dynamic library in the process at launch; the README's laws state why.
        .library(name: "Clock Interposed Interposition", type: .dynamic, targets: ["Clock Interposed Interposition", "Clock Quartz Core"]),
    ],
    traits: [
        .trait(name: "Dependency", description: "Clock Dependency: the keys `clock`, `continuous`, `suspending` and `now` of the dependency values"),
        .trait(name: "Throttle", description: "Clock Throttle: `Clock.Limiter`, throttles that tasks share, and `Clock.Retry`, read against a clock"),
        .trait(name: "Interposed", description: "Clock Interposed: `Clock.Interposed`, the process's uptime that a test freezes and moves on"),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/compiler", branch: "main"),
        .package(url: "https://github.com/rule-codes/dependency", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/time", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/rate", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(url: "https://github.com/rule-codes/throttle", branch: "main"),
        .package(url: "https://github.com/rule-codes/lock", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Clock Throttle",
            dependencies: [
                .target(name: "Clock Concurrency"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Throttle"])),
                .product(name: "Throttle", package: "throttle", condition: .when(traits: ["Throttle"])),
            ],
            path: "Sources/Clock Throttle"
        ),
        .testTarget(
            name: "Clock Throttle Tests",
            dependencies: [
                .target(name: "Clock Concurrency"),
                .target(name: "Clock Throttle"),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Throttle"])),
                .product(name: "Throttle", package: "throttle", condition: .when(traits: ["Throttle"])),
                .product(name: "Random", package: "random", condition: .when(traits: ["Throttle"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Throttle"])),
            ],
            path: "Tests/Clock Throttle Tests"
        ),
        .target(
            name: "Clock Interposed",
            dependencies: [
                .target(name: "Clock Concurrency"),
                .product(name: "Rate", package: "rate", condition: .when(traits: ["Interposed"])),
                .product(name: "Tagged", package: "tagged", condition: .when(traits: ["Interposed"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["Interposed"])),
            ],
            path: "Sources/Clock Interposed"
        ),
        .target(
            name: "Clock Interposed Interposition",
            path: "Sources/Clock Interposed Interposition"
        ),
        .target(
            name: "Clock Quartz Core",
            dependencies: [
                .target(name: "Clock Interposed Interposition")
            ],
            path: "Sources/Clock Quartz Core"
        ),
        .executableTarget(
            name: "Clock Interposed Fixture",
            dependencies: [
                .target(name: "Clock Interposed")
            ],
            path: "Tests/Clock Interposed Fixture"
        ),
        .testTarget(
            name: "Clock Interposed Tests",
            dependencies: [
                .target(name: "Clock Interposed"),
                .target(name: "Clock Interposed Fixture"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            path: "Tests/Clock Interposed Tests"
        ),
        .target(
            name: "Clock",
            dependencies: [
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Time", package: "time"),
            ],
            path: "Sources/Clock"
        ),
        .target(
            name: "Clock Concurrency",
            dependencies: [
                .target(name: "Clock"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Lock", package: "lock"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Time", package: "time"),
            ],
            path: "Sources/Clock Concurrency"
        ),
        .testTarget(
            name: "Clock Tests",
            dependencies: [
                .target(name: "Clock"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Time", package: "time"),
                .product(name: "Compiler Test Support", package: "compiler"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            path: "Tests/Clock Tests"
        ),
        .target(
            name: "Clock Dependency",
            dependencies: [
                .target(name: "Clock Concurrency"),
                .product(name: "Dependency", package: "dependency", condition: .when(traits: ["Dependency"])),
                .product(name: "Time", package: "time", condition: .when(traits: ["Dependency"])),
            ],
            path: "Sources/Clock Dependency"
        ),
        .testTarget(
            name: "Clock Dependency Tests",
            dependencies: [
                .target(name: "Clock Concurrency"),
                .target(name: "Clock Dependency"),
                .product(name: "Dependency Test Support", package: "dependency", condition: .when(traits: ["Dependency"])),
                .product(name: "Time", package: "time"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            path: "Tests/Clock Dependency Tests"
        ),
        .target(
            name: "Clock Test Support",
            dependencies: [
                .target(name: "Clock"),
                .target(name: "Clock Concurrency"),
            ],
            path: "Tests/Support"
        ),
        .testTarget(
            name: "Clock Concurrency Tests",
            dependencies: [
                .target(name: "Clock Concurrency"),
                .target(name: "Clock Test Support"),
                .product(name: "Time", package: "time"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ],
            path: "Tests/Clock Concurrency Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
