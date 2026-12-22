/// A color in a specific color space, such as ``SRGB`` or ``OKLCH``.
///
/// Mapping to and from ``XYZ`` is enough to convert to and from every other space.
public protocol ColorProtocol: Sendable, Hashable {
    /// Opacity, `0...1`.
    var alpha: Double { get set }

    var xyz: XYZ { get }

    init(xyz: XYZ)

    /// Blends toward another color in this space. `amount` is limited to `0...1`:
    /// `0` returns this color and `1` returns `other`.
    func mixed(with other: Self, amount: Double) -> Self
}

extension ColorProtocol {
    /// Converts to another space.
    ///
    /// RGB components may fall outside `0...1`. Use `gamutMapped(to:)` for a color
    /// that can be displayed.
    public func converted<Target: ColorProtocol>(to type: Target.Type = Target.self) -> Target {
        (self as? Target) ?? Target(xyz: xyz)
    }
}
