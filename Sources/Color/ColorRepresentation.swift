/// A representation of a color in a specific color space (see ``ColorSpace``) —
/// for example ``SRGB``, ``OKLCH``, or ``XYZ``. A value is a color; the type is
/// the space it's expressed in.
///
/// A representation says how it maps to and from the CIE XYZ (D65) connection
/// space, and describes its own coordinates. Every other conversion composes
/// through XYZ automatically, and serialization, `description` and gamut
/// handling are derived from the coordinate description — so a space you conform
/// yourself is treated exactly like a built-in one, not as a degraded special
/// case.
public protocol ColorRepresentation: Sendable, Hashable, Codable {
    /// A stable identifier for the space, used as the serialized tag and in
    /// `description`. Matches the CSS colour-function name where there is one
    /// (`"srgb"`, `"display-p3"`, `"oklch"`, `"xyz-d65"`).
    static var spaceIdentifier: String { get }

    /// The names of the colour coordinates, in the same order as ``coordinates``.
    /// These become the keys inside the encoded `components` object.
    static var coordinateNames: [String] { get }

    /// The nominal range of each coordinate, in the same order as
    /// ``coordinates``; `nil` for a coordinate that is genuinely unbounded.
    ///
    /// A value outside its range is valid and is preserved: it means the colour
    /// lies outside this space's gamut. The ranges are what
    /// ``Color/isInGamut(of:tolerance:)`` and ``Color/gamutMapped(to:)`` test
    /// against, which is why they belong to the space rather than being
    /// hard-coded per algorithm.
    static var coordinateBounds: [ClosedRange<Double>?] { get }

    /// The colour coordinates, excluding alpha, in ``coordinateNames`` order.
    /// Angular coordinates are given in degrees.
    var coordinates: [Double] { get }

    /// Rebuild a value from coordinates in ``coordinateNames`` order.
    /// Throws ``ColorCodingError/coordinateCountMismatch(space:expected:actual:)``
    /// if the count is wrong.
    init(coordinates: [Double], alpha: Double) throws

    /// Opacity, `0...1`. Alpha is space-independent and is carried through
    /// conversions unchanged.
    var alpha: Double { get set }

    /// Map to the CIE XYZ (D65) connection space.
    func toXYZ() -> XYZ

    /// Reconstruct from the CIE XYZ (D65) connection space.
    static func fromXYZ(_ xyz: XYZ) -> Self

    /// Interpolate toward another value of the same space.
    ///
    /// The default implementation interpolates each coordinate linearly. A space
    /// with a cyclic coordinate overrides it so the hue takes `arc` into
    /// account; that is why the arc travels with the interpolation rather than
    /// being baked into the value.
    func interpolated(toward other: Self, amount: Double, along arc: Arc) -> Self
}

public extension ColorRepresentation {
    /// The space this type represents.
    static var space: ColorSpace { ColorSpace(spaceIdentifier) }

    // Instance-level mirrors of the static description, so the values can be
    // read through an `any ColorRepresentation` without naming its type.
    var spaceIdentifier: String { Self.spaceIdentifier }
    var coordinateNames: [String] { Self.coordinateNames }
    var coordinateBounds: [ClosedRange<Double>?] { Self.coordinateBounds }
    var space: ColorSpace { Self.space }

    /// Convert to any other representation, routing through XYZ.
    func converted<Target: ColorRepresentation>(to type: Target.Type = Target.self) -> Target {
        Target.fromXYZ(toXYZ())
    }

    /// Whether every coordinate lies within its nominal range, i.e. whether the
    /// colour is inside this space's gamut.
    func isWithinBounds(tolerance: Double = 0.0001) -> Bool {
        for (coordinate, bounds) in zip(coordinates, coordinateBounds) {
            guard let bounds else { continue }
            if coordinate < bounds.lowerBound - tolerance { return false }
            if coordinate > bounds.upperBound + tolerance { return false }
        }
        return true
    }

    /// A copy with every coordinate hard-clipped into its nominal range.
    func clampedToBounds() -> Self {
        let clipped = zip(coordinates, coordinateBounds).map { coordinate, bounds in
            bounds.map { coordinate.clamped(to: $0) } ?? coordinate
        }
        return (try? Self(coordinates: clipped, alpha: alpha)) ?? self
    }

    func interpolated(toward other: Self, amount: Double, along arc: Arc) -> Self {
        let mixed = zip(coordinates, other.coordinates).map { $0 + ($1 - $0) * amount }
        let blendedAlpha = alpha + (other.alpha - alpha) * amount
        return (try? Self(coordinates: mixed, alpha: blendedAlpha)) ?? self
    }

    /// Interpolate along the shorter arc, the CSS Color 4 default.
    func interpolated(toward other: Self, amount: Double) -> Self {
        interpolated(toward: other, amount: amount, along: .shorter)
    }
}

/// Raised while decoding a ``Color`` or rebuilding a representation.
public enum ColorCodingError: Error, Sendable, Equatable {
    /// A coordinate array of the wrong length was handed to
    /// ``ColorRepresentation/init(coordinates:alpha:)``.
    case coordinateCountMismatch(space: String, expected: Int, actual: Int)

    /// The encoded space tag is not a built-in space and was not registered.
    /// Register the type on the decoder to read it back:
    /// `decoder.userInfo[.colorSpaces] = Color.SpaceRegistry().registering(MySpace.self)`.
    case unknownColorSpace(String)
}

/// Shared by every representation's `init(coordinates:alpha:)`.
func requireCoordinates<Space: ColorRepresentation>(
    _ coordinates: [Double],
    for space: Space.Type
) throws -> [Double] {
    let expected = Space.coordinateNames.count
    guard coordinates.count == expected else {
        throw ColorCodingError.coordinateCountMismatch(
            space: Space.spaceIdentifier,
            expected: expected,
            actual: coordinates.count
        )
    }
    return coordinates
}
