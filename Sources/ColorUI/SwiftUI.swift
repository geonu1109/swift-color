#if canImport(SwiftUI)
import Color
import SwiftUI

extension SwiftUI::Color {
    /// Creates a color in Display P3, gamut-mapped if P3 cannot represent it.
    ///
    /// Colors inside sRGB look the same as they would in sRGB.
    public init(_ color: some ColorRepresentation) {
        let p3 = color.gamutMapped(to: DisplayP3.self)
        self.init(.displayP3, red: p3.red, green: p3.green, blue: p3.blue, opacity: p3.alpha)
    }
}
#endif
