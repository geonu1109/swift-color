import Foundation

extension SRGB {
    /// Parses `#RGB`, `#RGBA`, `#RRGGBB` or `#RRGGBBAA`. The `#` is optional.
    public init?(hex string: String) {
        var digits = string.trimmingCharacters(in: .whitespacesAndNewlines)
        if digits.hasPrefix("#") { digits.removeFirst() }
        if digits.count == 3 || digits.count == 4 {
            digits = digits.map { "\($0)\($0)" }.joined()
        }
        if digits.count == 6 { digits += "FF" }
        guard digits.count == 8, digits.allSatisfy(\.isHexDigit),
              let value = UInt32(digits, radix: 16) else { return nil }

        func component(_ shift: UInt32) -> Double { Double(value >> shift & 0xFF) / 255 }
        self.init(red: component(24), green: component(16), blue: component(8), alpha: component(0))
    }

    /// `#RRGGBB`, or `#RRGGBBAA` if the color is not opaque.
    ///
    /// Colors outside the sRGB gamut are gamut-mapped first.
    public var hexString: String {
        let color = gamutMapped(to: SRGB.self)
        let components = [color.red, color.green, color.blue] + (alpha < 1 ? [alpha] : [])
        return "#" + components.map { String(format: "%02X", Int(($0 * 255).rounded())) }.joined()
    }
}
