#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#endif

/// OKLab (Björn Ottosson, 2020) — a perceptually uniform space. `lightness` is
/// nominally `0...1`; `a` (green–red) and `b` (blue–yellow) are unbounded but small.
public struct OKLab: ColorRepresentation {
    public var lightness: Double
    public var a: Double
    public var b: Double
    @Clamped<UnitInterval> public var alpha: Double

    public init(lightness: Double, a: Double, b: Double, alpha: Double = 1) {
        self.lightness = lightness
        self.a = a
        self.b = b
        self.alpha = alpha
    }

    public static let spaceIdentifier = "oklab"
    public static let coordinateNames = ["lightness", "a", "b"]
    public static let coordinateBounds: [ClosedRange<Double>?] = [0...1, nil, nil]

    public var coordinates: [Double] { [lightness, a, b] }

    public init(coordinates: [Double], alpha: Double) throws {
        let c = try requireCoordinates(coordinates, for: Self.self)
        self.init(lightness: c[0], a: c[1], b: c[2], alpha: alpha)
    }

    /// Linear sRGB ⇄ LMS cone responses. `matrix`: linear sRGB → LMS. OKLab
    /// reaches the XYZ hub through linear sRGB, so its maps are to the adjacent
    /// space in the chain, not to XYZ directly.
    static let lms = LinearMap(
        matrix: Matrix3x3(
            Vector3(0.4122214708, 0.5363325363, 0.0514459929),
            Vector3(0.2119034982, 0.6806995451, 0.1073969566),
            Vector3(0.0883024619, 0.2817188376, 0.6299787005)
        ),
        inverse: Matrix3x3(
            Vector3(4.0767416621,  -3.3077115913, 0.2309699292),
            Vector3(-1.2684380046, 2.6097574011,  -0.3413193965),
            Vector3(-0.0041960863, -0.7034186147, 1.7076147010)
        )
    )

    /// Nonlinear LMS′ ⇄ OKLab. `matrix`: LMS′ → OKLab. (The cube/cube-root
    /// between LMS and LMS′ is applied by the conversions below.)
    static let lab = LinearMap(
        matrix: Matrix3x3(
            Vector3(0.2104542553, 0.7936177850,  -0.0040720468),
            Vector3(1.9779984951, -2.4285922050, 0.4505937099),
            Vector3(0.0259040371, 0.7827717662,  -0.8086757660)
        ),
        inverse: Matrix3x3(
            Vector3(1.0, 0.3963377774,  0.2158037573),
            Vector3(1.0, -0.1055613458, -0.0638541728),
            Vector3(1.0, -0.0894841775, -1.2914855480)
        )
    )

    public func toXYZ() -> XYZ {
        let p = Self.lab.inverse * Vector3(lightness, a, b)              // OKLab → LMS′
        let lms = Self.lms.inverse * Vector3(p.x * p.x * p.x, p.y * p.y * p.y, p.z * p.z * p.z)
        return LinearSRGB(red: lms.x, green: lms.y, blue: lms.z, alpha: alpha).toXYZ()
    }

    public static func fromXYZ(_ xyz: XYZ) -> OKLab {
        let linear = LinearSRGB.fromXYZ(xyz)
        let lms = Self.lms.matrix * Vector3(linear.red, linear.green, linear.blue)  // linear sRGB → LMS
        let lab = Self.lab.matrix * Vector3(cbrt(lms.x), cbrt(lms.y), cbrt(lms.z))
        return OKLab(lightness: lab.x, a: lab.y, b: lab.z, alpha: xyz.alpha)
    }
}

/// OKLCH — the cylindrical form of OKLab (the CSS `oklch()` space). `lightness`
/// is nominally `0...1`, `chroma` is held at `0` or above, and `hue` is an
/// ``Angle``, always normalized to `[0°, 360°)`.
public struct OKLCH: ColorRepresentation {
    public var lightness: Double
    @Clamped<NonNegative> public var chroma: Double
    @Normalized public var hue: Angle
    @Clamped<UnitInterval> public var alpha: Double

    public init(lightness: Double, chroma: Double, hue: Angle, alpha: Double = 1) {
        self.lightness = lightness
        self.chroma = chroma
        self.hue = hue
        self.alpha = alpha
    }

    public static let spaceIdentifier = "oklch"
    public static let coordinateNames = ["lightness", "chroma", "hue"]
    public static let coordinateBounds: [ClosedRange<Double>?] = [0...1, nil, 0...360]

    public var coordinates: [Double] { [lightness, chroma, hue.degrees] }

    public init(coordinates: [Double], alpha: Double) throws {
        let c = try requireCoordinates(coordinates, for: Self.self)
        self.init(lightness: c[0], chroma: c[1], hue: .degrees(c[2]), alpha: alpha)
    }

    public var okLab: OKLab {
        // Below this chroma the hue is just atan2 of float noise (an achromatic
        // colour has no meaningful hue), so the round trip pins greys to a = b = 0.
        guard chroma >= achromaticChroma else {
            return OKLab(lightness: lightness, a: 0, b: 0, alpha: alpha)
        }
        return OKLab(lightness: lightness, a: chroma * hue.cosine, b: chroma * hue.sine, alpha: alpha)
    }

    public func toXYZ() -> XYZ { okLab.toXYZ() }

    public static func fromXYZ(_ xyz: XYZ) -> OKLCH {
        let lab = OKLab.fromXYZ(xyz)
        let chroma = (lab.a * lab.a + lab.b * lab.b).squareRoot()
        let hue = chroma < achromaticChroma ? Angle.zero : Angle(x: lab.a, y: lab.b).normalized
        return OKLCH(lightness: lab.lightness, chroma: chroma, hue: hue, alpha: xyz.alpha)
    }

    /// Interpolates the hue around the circle rather than through grey.
    public func interpolated(toward other: OKLCH, amount: Double, along arc: Arc) -> OKLCH {
        OKLCH(
            lightness: lerp(lightness, other.lightness, amount),
            chroma: lerp(chroma, other.chroma, amount),
            hue: hue.mixed(with: other.hue, amount: amount, along: arc),
            alpha: lerp(alpha, other.alpha, amount)
        )
    }
}

/// Below this chroma a colour is treated as achromatic and its hue is pinned to
/// zero, so greys are stable instead of following float noise.
private let achromaticChroma = 1e-6

// MARK: - A perceptually-uniform OKLCH palette

/// Named hues at a shared lightness (`0.7`) and chroma (`0.15`), so they read as
/// equally bright and colorful — the kind of balanced palette OKLCH is for, and
/// which sRGB primaries are not — plus achromatic `white`…`black` (chroma 0),
/// with `gray` at the palette's `0.7` lightness. Wrap one in a ``Color``, e.g.
/// `Color(OKLCH.blue)`.
///
/// At `0.7`/`0.15` some hues (e.g. `yellow`, `cyan`) fall outside the sRGB
/// gamut, so reading `.srgb` can give out-of-range components — the `hexString`
/// and UI bridges gamut-map automatically.
public extension OKLCH {
    static let red = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(29))
    static let yellow = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(102))
    static let green = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(142))
    static let cyan = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(195))
    static let blue = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(264))
    static let magenta = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(328))

    // Achromatic — chroma 0. `gray` sits at the palette's 0.7 lightness (it's
    // the no-chroma member of the same palette); the rest bracket it.
    static let white = OKLCH(lightness: 1, chroma: 0, hue: .zero)
    static let lightGray = OKLCH(lightness: 0.85, chroma: 0, hue: .zero)
    static let gray = OKLCH(lightness: 0.7, chroma: 0, hue: .zero)
    static let darkGray = OKLCH(lightness: 0.45, chroma: 0, hue: .zero)
    static let black = OKLCH(lightness: 0, chroma: 0, hue: .zero)
}
