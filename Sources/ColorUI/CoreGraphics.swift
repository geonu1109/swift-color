#if canImport(CoreGraphics)
import Color
import CoreGraphics

extension ColorProtocol {
    /// A `CGColor` in Display P3, gamut-mapped if P3 cannot represent the color.
    public var cgColor: CGColor {
        let p3 = displayable
        return CGColor(
            colorSpace: CGColorSpace(name: CGColorSpace.displayP3)!,
            components: [p3.red, p3.green, p3.blue, p3.alpha]
        )!
    }
}
#endif
