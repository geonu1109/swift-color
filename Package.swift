// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "swift-color",
    platforms: [
        // Nothing here needs the 2025-era standard library any more, so the
        // floor is only what SwiftUI and the concurrency runtime require.
        .macOS(.v13),
        .iOS(.v16),
        .tvOS(.v16),
        .watchOS(.v9),
        .visionOS(.v1),
    ],
    products: [
        // The directory / repo is `swift-color`, but the importable module is `Color`.
        .library(name: "Color", targets: ["Color"]),
        // Domain-independent pieces `Color` is built on, usable on their own.
        .library(name: "Geometry", targets: ["Geometry"]),
    ],
    targets: [
        .target(name: "Geometry"),
        .target(name: "Color", dependencies: ["Geometry"]),
        .testTarget(
            name: "ColorTests",
            dependencies: ["Color"]
        ),
        .testTarget(
            name: "GeometryTests",
            dependencies: ["Geometry"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
