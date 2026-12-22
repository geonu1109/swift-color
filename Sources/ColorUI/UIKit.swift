#if canImport(UIKit)
import Color
import UIKit

extension UIColor {
    /// Creates a color in Display P3, gamut-mapped if P3 cannot represent it.
    public convenience init(_ color: some ColorRepresentation) {
        let p3 = color.gamutMapped(to: DisplayP3.self)
        self.init(displayP3Red: p3.red, green: p3.green, blue: p3.blue, alpha: p3.alpha)
    }
}

extension SRGB {
    /// Reads a `UIColor`, or returns `nil` if it has no RGB components, such as a pattern.
    ///
    /// Components of wide-gamut colors fall outside `0...1`. A dynamic color is
    /// read for the current trait collection.
    public init?(_ color: UIColor) {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        guard color.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return nil }
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }
}
#endif
