#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

/// An angle, stored in degrees.
///
/// The value is **not** normalized: `Angle.degrees(400)` stays 400, and
/// `Angle.degrees(720)` differs from `Angle.zero`. That is deliberate, because
/// an accumulated rotation is not the same thing as a direction. Where a value
/// has to *be* cyclic, normalize it on storage with ``Normalized``.
///
/// Cyclic questions are answered by operations rather than by the stored value:
/// ``signedDistance(to:)`` is the shortest signed difference, ``isBetween(_:and:)``
/// is a wrap-aware sector test, and ``mixed(with:amount:along:)`` interpolates
/// along a chosen arc. Reach for those instead of raw `-` and `<`, which are the
/// usual source of wraparound bugs.
///
/// ```swift
/// Angle.degrees(350).signedDistance(to: .degrees(10))   // 20°, not -340°
/// Angle.degrees(5).isBetween(.degrees(350), and: .degrees(10))   // true
/// ```
public struct Angle: Hashable, Sendable, Comparable, AdditiveArithmetic, Codable {
    /// The angle in degrees. This is the canonical storage, so a value created
    /// from degrees reads back exactly, which keeps `Hashable` and JSON
    /// round-trips well behaved.
    public var degrees: Double

    /// The angle in radians. Converting between units is lossy in binary
    /// floating point, so do not expect exact equality across units.
    public var radians: Double {
        get { degrees * .pi / 180 }
        set { degrees = newValue * 180 / .pi }
    }

    /// A full turn is 1; a quarter turn is 0.25.
    public var turns: Double {
        get { degrees / 360 }
        set { degrees = newValue * 360 }
    }

    public init(degrees: Double) {
        self.degrees = degrees
    }

    public init(radians: Double) {
        degrees = radians * 180 / .pi
    }

    /// The direction the vector `(x, y)` points in. Wraps `atan2`, so the result
    /// is in `(-180°, 180°]`.
    public init(x: Double, y: Double) {
        self.init(radians: atan2(y, x))
    }

    public static func degrees(_ value: Double) -> Angle { Angle(degrees: value) }
    public static func radians(_ value: Double) -> Angle { Angle(radians: value) }
    public static func turns(_ value: Double) -> Angle { Angle(degrees: value * 360) }

    public static let zero = Angle(degrees: 0)
    public static let quarterTurn = Angle(degrees: 90)
    public static let halfTurn = Angle(degrees: 180)
    public static let fullTurn = Angle(degrees: 360)

    public var sine: Double { sin(radians) }
    public var cosine: Double { cos(radians) }
    public var tangent: Double { tan(radians) }

    /// The unit vector pointing in this direction.
    public var unitVector: (x: Double, y: Double) { (cosine, sine) }

    // MARK: - Cyclic operations

    /// This angle folded into `[0°, 360°)`.
    public var normalized: Angle {
        var value = degrees.truncatingRemainder(dividingBy: 360)
        if value < 0 { value += 360 }
        // Sub-ULP noise just below zero can round up to exactly 360.
        if value >= 360 { value -= 360 }
        return Angle(degrees: value)
    }

    /// This angle folded into `(-180°, 180°]`, matching `atan2`'s convention.
    public var normalizedSigned: Angle {
        let value = normalized.degrees
        return Angle(degrees: value > 180 ? value - 360 : value)
    }

    /// The shortest signed difference from this angle to `other`, in `(-180°, 180°]`.
    ///
    /// Use this instead of `other - self` whenever the two angles are directions:
    /// it is correct across the wrap point, where plain subtraction is not.
    public func signedDistance(to other: Angle) -> Angle {
        (other - self).normalizedSigned
    }

    /// The shortest unsigned difference between the two angles, in `[0°, 180°]`.
    public func absoluteDistance(to other: Angle) -> Angle {
        Angle(degrees: abs(signedDistance(to: other).degrees))
    }

    /// Interpolate toward `other` along the chosen arc.
    ///
    /// Follows the CSS Color 4 hue interpolation rules, so the same vocabulary
    /// covers colour hues and plain geometry. The result is not normalized.
    public func mixed(with other: Angle, amount: Double, along arc: Arc = .shorter) -> Angle {
        var start = normalized.degrees
        var end = other.normalized.degrees
        switch arc {
        case .shorter:
            let delta = end - start
            if delta > 180 { start += 360 } else if delta < -180 { end += 360 }
        case .longer:
            let delta = end - start
            if delta > 0, delta < 180 { start += 360 } else if delta > -180, delta <= 0 { end += 360 }
        case .increasing:
            if end < start { end += 360 }
        case .decreasing:
            if start < end { start += 360 }
        }
        return Angle(degrees: start + (end - start) * amount)
    }

    /// Whether this angle lies in the sector running from `start` to `end` in the
    /// direction of increasing angle. Wrap-aware, so `350°...10°` contains `5°`.
    public func isBetween(_ start: Angle, and end: Angle) -> Bool {
        let from = start.normalized.degrees
        let to = end.normalized.degrees
        let value = normalized.degrees
        if from <= to { return value >= from && value <= to }
        return value >= from || value <= to
    }

    // MARK: - Arithmetic

    public static func < (lhs: Angle, rhs: Angle) -> Bool { lhs.degrees < rhs.degrees }
    public static func + (lhs: Angle, rhs: Angle) -> Angle { Angle(degrees: lhs.degrees + rhs.degrees) }
    public static func - (lhs: Angle, rhs: Angle) -> Angle { Angle(degrees: lhs.degrees - rhs.degrees) }
    public static prefix func - (angle: Angle) -> Angle { Angle(degrees: -angle.degrees) }
    public static func * (angle: Angle, factor: Double) -> Angle { Angle(degrees: angle.degrees * factor) }
    public static func * (factor: Double, angle: Angle) -> Angle { Angle(degrees: angle.degrees * factor) }
    public static func / (angle: Angle, divisor: Double) -> Angle { Angle(degrees: angle.degrees / divisor) }

    // MARK: - Codable

    /// Encodes as a bare number in degrees, so `{"hue": 264}` stays flat.
    public init(from decoder: any Decoder) throws {
        degrees = try decoder.singleValueContainer().decode(Double.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(degrees)
    }
}

extension Angle: CustomStringConvertible {
    public var description: String { "\(degrees)°" }
}

/// Which way round the circle an interpolation travels.
///
/// The cases and their meanings are CSS Color 4's `<hue-interpolation-method>`,
/// so a gradient that deliberately takes the long way round is expressible.
public enum Arc: Sendable, Hashable, Codable {
    /// The shorter of the two arcs. The default.
    case shorter
    /// The longer of the two arcs.
    case longer
    /// Always travels in the direction of increasing angle.
    case increasing
    /// Always travels in the direction of decreasing angle.
    case decreasing
}
