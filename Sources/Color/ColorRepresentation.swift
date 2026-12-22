/// A color expressed in a specific color space, such as ``SRGB`` or ``OKLCH``.
///
/// A conforming type only says how it maps to and from CIE XYZ (D65).
/// Conversion to every other space, gamut mapping and metrics follow from that.
public protocol ColorRepresentation: Sendable, Hashable {
    /// Opacity, `0...1`.
    var alpha: Double { get set }

    func toXYZ() -> XYZ

    static func fromXYZ(_ xyz: XYZ) -> Self

    /// Blends toward another color in this space. `amount` is limited to `0...1`:
    /// `0` returns this color and `1` returns `other`.
    func mixed(with other: Self, amount: Double) -> Self
}

extension ColorRepresentation {
    /// Converts to another space. Converting to the same space returns the value unchanged.
    ///
    /// Components may fall outside the target's gamut. Use ``gamutMapped(to:)``
    /// for a color that can be displayed.
    public func converted<Target: ColorRepresentation>(to type: Target.Type = Target.self) -> Target {
        (self as? Target) ?? Target.fromXYZ(toXYZ())
    }
}

/// A CSS-like description, such as `oklch(0.7 0.15 250 / 1)`.
func describe(_ space: String, _ components: Double..., alpha: Double) -> String {
    func formatted(_ value: Double) -> String {
        let rounded = (value * 1000).rounded() / 1000
        guard rounded == rounded.rounded(), abs(rounded) < 1e15 else { return "\(rounded)" }
        return "\(Int(rounded))"
    }
    return "\(space)(\(components.map(formatted).joined(separator: " ")) / \(formatted(alpha)))"
}
