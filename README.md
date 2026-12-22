# swift-color

**English** · [한국어](README.ko.md)

Color spaces for Swift. Each space is its own value type, and any of them converts to any other.

```swift
import Color

var brand = OKLCH(lightness: 0.6, chroma: 0.15, hue: .degrees(250))
brand.hue += .degrees(30)

brand.gamutMapped(to: SRGB.self).hexString
```

Supported spaces: `SRGB`, `LinearSRGB`, `DisplayP3`, `HSL`, `HSV`, `OKLab`, `OKLCH`, `XYZ`, and your own.

## Installation

Swift Package Manager — add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/geonu1109/swift-color.git", from: "2.0.0"),
],
```

then list the products you need in your target:

```swift
.target(name: "YourTarget", dependencies: [
    .product(name: "Color", package: "swift-color"),
    .product(name: "ColorUI", package: "swift-color"),
]),
```

| Product | Contents |
|---|---|
| `Color` | Color spaces, conversion, gamut mapping and metrics |
| `ColorUI` | Conversion to SwiftUI, UIKit, AppKit and CoreGraphics colors |

In Xcode: **File ▸ Add Package Dependencies…**, then paste the repository URL.

## Usage

### Create and adjust

```swift
let blue = SRGB(hex: "#3B82F6")!

var accent = blue.converted(to: OKLCH.self)
accent.lightness = 0.8
accent.chroma *= 0.5
accent.hue += .degrees(180)
accent.alpha = 0.9
```

`SRGB.red` and similar are the standard sRGB colors. `OKLCH.red` and similar share one lightness and chroma, so they look equally bright.

### Convert

```swift
let p3 = blue.converted(to: DisplayP3.self)
let hsl: HSL = blue.converted()
```

A color that an RGB space cannot represent keeps components outside `0...1`, so nothing is lost by converting.

### Fit a color to a display

```swift
let vivid = OKLCH(lightness: 0.7, chroma: 0.4, hue: .degrees(140))

vivid.isInGamut(of: SRGB.self)              // false
vivid.gamutMapped(to: SRGB.self)            // lowers chroma to keep lightness and hue
vivid.converted(to: SRGB.self).clamped()    // clips each component, which is faster
```

### Mix

```swift
let red = OKLCH.red

red.mixed(with: .blue, amount: 0.5)
red.mixed(with: .blue, amount: 0.5, along: .longer)   // the long way round the hue circle
```

Both colors have to be in the same space, and that space decides how the blend looks. `OKLCH` keeps blends colorful, and `OKLab` takes the straight line between two colors. A gray has no hue, so blending with one keeps the other color's hue.

### Compare

```swift
blue.contrastRatio(to: SRGB.white)   // WCAG, 1...21
blue.difference(to: OKLCH.blue)      // ΔEOK, about 0.02 is just noticeable
```

### Use with UI frameworks

```swift
import Color
import ColorUI
import SwiftUI

struct Badge: View {
    var body: some View {
        Text("New").foregroundStyle(Color(OKLCH.blue))
    }
}
```

`UIColor(_:)`, `NSColor(_:)` and `cgColor` work the same way. They produce Display P3 colors, so wide-gamut colors stay vivid, and colors P3 cannot represent are gamut-mapped. `SRGB(_:)` reads a `UIColor` or `NSColor` back.

`Color` and SwiftUI both declare `Angle`. In a file that imports both, write `SwiftUI::Angle` or `LinearAlgebra::Angle` when you name the type.

### Add a color space

Map it to and from CIE XYZ (D65), and it converts to and from every other space:

```swift
struct LinearRec2020: RGBRepresentation {
    var red, green, blue: Double
    var alpha: Double

    static let toXYZ = Matrix<3, 3, Double>([
        [0.6369580483, 0.1446169036, 0.1688809752],
        [0.2627002120, 0.6779980715, 0.0593017165],
        [0.0000000000, 0.0280726930, 1.0609850577],
    ])
    static let fromXYZ = toXYZ.inverse!

    func toXYZ() -> XYZ {
        let v = Self.toXYZ * Vector([red, green, blue])
        return XYZ(x: v[0], y: v[1], z: v[2], alpha: alpha)
    }

    static func fromXYZ(_ xyz: XYZ) -> LinearRec2020 {
        let v = fromXYZ * Vector([xyz.x, xyz.y, xyz.z])
        return LinearRec2020(red: v[0], green: v[1], blue: v[2], alpha: xyz.alpha)
    }
}
```

RGB spaces that conform to `RGBRepresentation` also work with `isInGamut(of:)` and `gamutMapped(to:)`. Other spaces conform to `ColorRepresentation` and add `mixed(with:amount:)`.

## Component rules

- `alpha` stays in `0...1`, `OKLCH.chroma` stays at `0` or above, and hues wrap, so 370° equals 10°.
- Other components are kept as given.
- Every space uses the D65 white point.

## Requirements

Swift 6.3+ · macOS 26 / iOS 26 / tvOS 26 / watchOS 26 / visionOS 26. The only dependency is `swift-linear-algebra`.

## License

[MIT](LICENSE)
