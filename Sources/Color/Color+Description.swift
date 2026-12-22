import Foundation

extension Color: CustomStringConvertible {
    /// A CSS-like description in the color's stored space, e.g.
    /// `oklch(0.628 0.258 29.2 / 1)` or `srgb(1 0 0 / 1)`.
    ///
    /// Derived from the representation's own coordinate description, so a space
    /// you conformed yourself prints in the same form under its own name.
    public var description: String {
        let representation = storage.representation
        let coordinates = representation.coordinates.map(Self.formatted).joined(separator: " ")
        return "\(representation.spaceIdentifier)(\(coordinates) / \(Self.formatted(representation.alpha)))"
    }

    /// Three decimal places, with trailing zeros trimmed, so `1.0` prints as `1`
    /// and a hue prints as `29.2` rather than `29.200`.
    private static func formatted(_ value: Double) -> String {
        let rounded = (value * 1000).rounded() / 1000
        if rounded == rounded.rounded(), abs(rounded) < 1e15 {
            return String(Int(rounded))
        }
        var text = String(format: "%.3f", rounded)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }
}

extension Color: CustomDebugStringConvertible {
    public var debugDescription: String { "Color(\(description), hex: \(hexString))" }
}
