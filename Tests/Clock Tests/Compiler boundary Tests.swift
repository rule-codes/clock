#if os(macOS)
    import Compiler_Test_Support
    import Foundation
    import Standard_Library_Extensions_Test_Support
    import Testing

    private final class CompilerBoundaryBundle: NSObject {}

    private let rejections: [String: String] = [
        "InvalidCartesianScalar.swift": "static property 'cartesian' requires that 'String' conform to 'AdditiveArithmetic'",
        "InvalidClockCoordinateInstant.swift": "global function 'requireInstant' requires that 'Coordinate<1, Duration>' conform to 'InstantProtocol'",
        "InvalidCoordinateAddition.swift": "binary operator '+' cannot be applied to two 'Tagged<Time, Coordinate<1, Duration>>' operands",
        "InvalidCoordinateDimension.swift": "cannot assign value of type 'Coordinate<2, Int>' to type 'Coordinate<3, Int>'",
        "InvalidCoordinateScaling.swift": "'Tagged<Time, Coordinate<1, Duration>>",
        "InvalidCrossDomainDeadline.swift":
            "cannot convert value of type 'Tagged<Clock.Suspending, Tagged<Time, Coordinate<1, Duration>>>' to expected argument type 'Clock.Continuous.Instant' (aka 'Tagged<Clock.Continuous, Tagged<Time, Coordinate<1, Duration>>>')",
        "InvalidCrossDomainInstant.swift":
            "cannot assign value of type 'Tagged<Clock.Suspending, Tagged<Time, Coordinate<1, Duration>>>' to type 'Clock.Continuous.Instant' (aka 'Tagged<Clock.Continuous, Tagged<Time, Coordinate<1, Duration>>>')",
        "InvalidCrossDomainPosition.swift":
            "cannot assign value of type 'Tagged<Clock.Suspending, Tagged<Time, Coordinate<1, Duration>>>' to type 'Tagged<Clock.Continuous, Time.Coordinate>' (aka 'Tagged<Clock.Continuous, Tagged<Time, Coordinate<1, Duration>>>')",
        "InvalidDisplacementDimension.swift": "cannot assign value of type 'Displacement<3, Int>' to type 'Displacement<2, Int>'",
        "InvalidDurationAsInstant.swift":
            "cannot convert value of type 'Duration' to specified type 'Clock.Continuous.Instant' (aka 'Tagged<Clock.Continuous, Tagged<Time, Coordinate<1, Duration>>>')",
        "InvalidFixedComponentCount.swift": "expected '3' elements in inline array literal, but got '2'",
        "InvalidGenericCoordinateInstant.swift": "global function 'requireInstant' requires that 'Coordinate<1, Duration>' conform to 'InstantProtocol'",
        "InvalidInstantAddition.swift": "binary operator '+' cannot be applied to two 'Tagged<Clock.Continuous, Tagged<Time, Coordinate<1, Duration>>>' operands",
        "InvalidInstantScaling.swift": "'Tagged<Clock.Continuous, Tagged<Time, Coordinate<1, Duration>>>",
        "InvalidNamedAxisDimension.swift": "property 'z' requires the types '2' and '3' be equivalent",
        "InvalidPlatformAccess.swift": "type 'Clock.Continuous' has no member 'now'",
        "InvalidPointAddition.swift": "binary operator '+' cannot be applied to two 'Point<2, Int>' operands",
        "InvalidPointDomain.swift": "cannot assign value of type 'Tagged<UInt8, Point<2, Int>>' to type 'Tagged<UInt16, Point<2, Int>>'",
        "InvalidPointOrdering.swift": "global function 'ordered' requires that 'Point<2, Int>' conform to 'Comparable'",
        "InvalidPointOrigin.swift": "type 'Point<3, Int>' has no member 'origin'",
        "InvalidPointScaling.swift": "binary operator '*' cannot be applied to operands of type 'Point<2, Int>' and 'Int'",
        "InvalidRuntimeConformance.swift": "global function 'requireRuntime' requires that 'Clock.Continuous' conform to 'Clock'",
        "InvalidTemporalCoordinateInstant.swift": "global function 'requireInstant' requires that 'Coordinate<1, Duration>' conform to 'InstantProtocol'",
        "InvalidTimeInstantProtocol.swift": "global function 'requireInstant' requires that 'Coordinate<1, Duration>' conform to 'InstantProtocol'",
        "InvalidUnixEpochAccess.swift": "value of type 'Tagged<Clock.Continuous, Tagged<Time, Coordinate<1, Duration>>>' has no member 'secondsSinceUnixEpoch'",
        "InvalidUnixInstant.swift": "cannot convert value of type 'Time.Instant' to specified type 'Clock.Continuous.Instant'",
        "InvalidUntaggedCoordinate.swift":
            "cannot assign value of type 'Tagged<Time, Coordinate<1, Duration>>' to type 'Clock.Continuous.Instant' (aka 'Tagged<Clock.Continuous, Tagged<Time, Coordinate<1, Duration>>>')",
    ]

    @Test(.hang)
    func `The compiler enforces domain and dimension boundaries`() throws {
        let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Typechecking")
        let products = try Compiler.Products(holding: "Clock", above: Bundle(for: CompilerBoundaryBundle.self))
        let scratch = FileManager.default.temporaryDirectory
            .appendingPathComponent("compiler-boundary-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: scratch) }
        let arguments =
            [
                "-typecheck", "-swift-version", "6",
                "-enable-upcoming-feature", "MemberImportVisibility",
                "-enable-upcoming-feature", "InternalImportsByDefault",
                "-enable-experimental-feature", "Lifetimes",
                "-module-cache-path", scratch.appendingPathComponent("modules").path,
            ] + products.search
        let files = try FileManager.default.contentsOfDirectory(at: fixtures, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        let valid = files.filter { $0.lastPathComponent.hasPrefix("Valid") }
        let invalid = files.filter { $0.lastPathComponent.hasPrefix("Invalid") }
        try #require(!valid.isEmpty && !invalid.isEmpty, "No compiler fixtures in \(fixtures.path)")

        for fixture in valid {
            let run = try Compiler.run(arguments + [fixture.path])
            #expect(run.succeeded, "Valid client \(fixture.lastPathComponent) failed:\n\(run.output)")
        }
        #expect(Set(invalid.map(\.lastPathComponent)) == Set(rejections.keys))
        for fixture in invalid {
            let expected = try #require(
                rejections[fixture.lastPathComponent],
                "Missing diagnostic expectation: \(fixture.lastPathComponent)"
            )
            let run = try Compiler.run(arguments + [fixture.path])
            #expect(run.rejected, "\(fixture.lastPathComponent) unexpectedly typechecked")
            #expect(run.resolved, "\(fixture.lastPathComponent):\n\(run.output)")
            #expect(run.output.contains(expected), "\(fixture.lastPathComponent):\n\(run.output)")
        }
    }
#endif
