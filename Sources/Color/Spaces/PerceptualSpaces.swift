import LinearAlgebra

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

    /// CIE XYZ (D65) ⇄ LMS cone responses. `matrix`: XYZ → LMS. CSS Color 4
    /// reference values.
    static let lms = LinearMap(Matrix([
        [0.8190224379967030, 0.3619062600528904, -0.1288737815209879],
        [0.0329836539323885, 0.9292868615863434, 0.0361446663506424],
        [0.0481771893596242, 0.2642395317527308, 0.6335478284694309],
    ]))

    /// Nonlinear LMS′ ⇄ OKLab. `matrix`: LMS′ → OKLab. (The cube/cube-root
    /// between LMS and LMS′ is applied by the conversions below.)
    static let lab = LinearMap(Matrix([
        [0.2104542683093140, 0.7936177747023054, -0.0040720430116193],
        [1.9779985324311684, -2.4285922420485799, 0.4505937096174110],
        [0.0259040424655478, 0.7827717124575296, -0.8086757549230774],
    ]))

    public func toXYZ() -> XYZ {
        let p = Self.lab.inverse * Vector([lightness, a, b])             // OKLab → LMS′
        let v = Self.lms.inverse * Vector([p[0] * p[0] * p[0], p[1] * p[1] * p[1], p[2] * p[2] * p[2]])
        return XYZ(x: v[0], y: v[1], z: v[2], alpha: alpha)
    }

    public static func fromXYZ(_ xyz: XYZ) -> OKLab {
        let lms = Self.lms.matrix * Vector([xyz.x, xyz.y, xyz.z])
        let lab = Self.lab.matrix * Vector([cbrt(lms[0]), cbrt(lms[1]), cbrt(lms[2])])
        return OKLab(lightness: lab[0], a: lab[1], b: lab[2], alpha: xyz.alpha)
    }

    public func mixed(with other: OKLab, amount: Double) -> OKLab {
        let t = amount.clamped(to: 0...1)
        return OKLab(
            lightness: lerp(lightness, other.lightness, t),
            a: lerp(a, other.a, t),
            b: lerp(b, other.b, t),
            alpha: lerp(alpha, other.alpha, t)
        )
    }
}

extension OKLab: CustomStringConvertible {
    public var description: String { describe("oklab", lightness, a, b, alpha: alpha) }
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

    public var okLab: OKLab {
        // Below this chroma the hue is just atan2 of float noise (an achromatic
        // colour has no meaningful hue), so the round trip pins greys to a = b = 0.
        guard chroma > achromaticChroma else {
            return OKLab(lightness: lightness, a: 0, b: 0, alpha: alpha)
        }
        return OKLab(lightness: lightness, a: chroma * hue.cosine, b: chroma * hue.sine, alpha: alpha)
    }

    public func toXYZ() -> XYZ { okLab.toXYZ() }

    public static func fromXYZ(_ xyz: XYZ) -> OKLCH {
        let lab = OKLab.fromXYZ(xyz)
        let chroma = Vector([lab.a, lab.b]).length
        let hue = chroma <= achromaticChroma ? Angle.zero : Angle.atan2(y: lab.b, x: lab.a)
        return OKLCH(lightness: lab.lightness, chroma: chroma, hue: hue, alpha: xyz.alpha)
    }

    private var meaningfulHue: Angle? { chroma <= achromaticChroma ? nil : hue }

    /// Blends toward another color, taking the shorter way round the hue circle.
    public func mixed(with other: OKLCH, amount: Double) -> OKLCH {
        mixed(with: other, amount: amount, along: .shorter)
    }

    /// Blends toward another color, taking the hue round the circle along `arc`.
    public func mixed(with other: OKLCH, amount: Double, along arc: Arc) -> OKLCH {
        let t = amount.clamped(to: 0...1)
        return OKLCH(
            lightness: lerp(lightness, other.lightness, t),
            chroma: lerp(chroma, other.chroma, t),
            hue: mixedHue(meaningfulHue, other.meaningfulHue, t, along: arc),
            alpha: lerp(alpha, other.alpha, t)
        )
    }
}

extension OKLCH: CustomStringConvertible {
    public var description: String { describe("oklch", lightness, chroma, hue.degrees, alpha: alpha) }
}

/// At or below this chroma a colour is treated as achromatic and its hue is pinned
/// to zero, so greys are stable instead of following float noise. The threshold is
/// the one CSS Color 4 uses for OKLCH.
private let achromaticChroma = 4e-6

// MARK: - A perceptually-uniform OKLCH palette

/// Named hues at a shared lightness (`0.7`) and chroma (`0.15`), so they read as
/// equally bright and colorful — the kind of balanced palette OKLCH is for, and
/// which sRGB primaries are not — plus achromatic `white`…`black` (chroma 0),
/// with `gray` at the palette's `0.7` lightness.
///
/// Some of these hues (e.g. `yellow`, `cyan`) fall outside the sRGB gamut.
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
