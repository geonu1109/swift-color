#if canImport(AppKit) && !targetEnvironment(macCatalyst)
import AppKit
import Color

extension NSColor {
    /// Creates a color in Display P3, gamut-mapped if P3 cannot represent it.
    public convenience init(_ color: some ColorRepresentation) {
        let p3 = color.gamutMapped(to: DisplayP3.self)
        self.init(displayP3Red: p3.red, green: p3.green, blue: p3.blue, alpha: p3.alpha)
    }
}

extension SRGB {
    /// Reads an `NSColor`, or returns `nil` if it has no RGB components, such as a pattern.
    ///
    /// Components of wide-gamut colors fall outside `0...1`.
    public init?(_ color: NSColor) {
        guard let color = color.usingColorSpace(.extendedSRGB) else { return nil }
        self.init(
            red: color.redComponent,
            green: color.greenComponent,
            blue: color.blueComponent,
            alpha: color.alphaComponent
        )
    }
}
#endif
