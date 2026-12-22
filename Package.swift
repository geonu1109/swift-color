// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "swift-color",
    platforms: [
        // The minimum for swift-linear-algebra, which uses InlineArray.
        .macOS(.v26),
        .iOS(.v26),
        .tvOS(.v26),
        .watchOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        // The directory / repo is `swift-color`, but the importable module is `Color`.
        .library(name: "Color", targets: ["Color"]),
        // Conversions to SwiftUI, UIKit, AppKit and CoreGraphics colors.
        .library(name: "ColorUI", targets: ["ColorUI"]),
    ],
    dependencies: [
        .package(url: "https://github.com/geonu1109/swift-linear-algebra.git", from: "1.0.0"),
    ],
    targets: [
        .target(
            name: "Color",
            dependencies: [.product(name: "LinearAlgebra", package: "swift-linear-algebra")]
        ),
        .target(name: "ColorUI", dependencies: ["Color"]),
        .testTarget(name: "ColorTests", dependencies: ["Color", "ColorUI"]),
    ],
    swiftLanguageModes: [.v6]
)
