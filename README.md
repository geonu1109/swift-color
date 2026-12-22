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

### Change color temperature

```swift
blue.adapted(from: 6500, to: 4000)    // warmer
blue.adapted(from: 6500, to: 10000)   // cooler
XYZ(temperature: 3000)                // the white of a 3000 K light
```

Temperatures are in kelvin, limited to `1667...25000`. Results may be outside the gamut of an RGB space, so use `gamutMapped(to:)` before displaying them.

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

Hues are `Angle` values from `LinearAlgebra`. `.degrees(250)` works with `import Color` alone; add `import LinearAlgebra` to name the type.

### Add a color space

Map it to and from CIE XYZ (D65), and it converts to and from every other space:

```swift
struct CMY: ColorProtocol {
    var cyan, magenta, yellow: Double
    var alpha: Double

    var xyz: XYZ {
        SRGB(red: 1 - cyan, green: 1 - magenta, blue: 1 - yellow, alpha: alpha).xyz
    }

    func mixed(with other: CMY, amount: Double) -> CMY {
        CMY(xyz: SRGB(xyz: xyz).mixed(with: SRGB(xyz: other.xyz), amount: amount).xyz)
    }
}

extension CMY {
    init(xyz: XYZ) {
        let rgb = SRGB(xyz: xyz)
        self.init(cyan: 1 - rgb.red, magenta: 1 - rgb.green, yellow: 1 - rgb.blue, alpha: rgb.alpha)
    }
}
```

## Component rules

- `alpha` stays in `0...1`, `OKLCH.chroma` stays at `0` or above, and hues wrap, so 370° equals 10°.
- Other components are kept as given.
- Every space uses the D65 white point.

## Requirements

Swift 6.3+ · macOS 26 / iOS 26 / tvOS 26 / watchOS 26 / visionOS 26. The only dependency is `swift-linear-algebra`.

## License

[MIT](LICENSE)
