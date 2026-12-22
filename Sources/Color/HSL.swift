import LinearAlgebra

/// Hue, saturation and lightness, an encoding of ``SRGB``.
public struct HSL: ColorProtocol {
    @Normalized public var hue: Angle
    public var saturation: Double
    public var lightness: Double
    public var alpha: Double {
        didSet { alpha = alpha.clamped(to: 0...1) }
    }

    public init(hue: Angle, saturation: Double, lightness: Double, alpha: Double = 1) {
        self.hue = hue
        self.saturation = saturation
        self.lightness = lightness
        self.alpha = alpha.clamped(to: 0...1)
    }

    public init(xyz: XYZ) { self.init(SRGB(xyz: xyz)) }

    public init(_ srgb: SRGB) {
        let (hue, chroma, maximum, minimum) = srgb.hueAndChroma
        let lightness = (maximum + minimum) / 2
        let maximumChroma = 1 - abs(2 * lightness - 1)
        self.init(
            hue: hue,
            saturation: maximumChroma == 0 ? 0 : chroma / maximumChroma,
            lightness: lightness,
            alpha: srgb.alpha
        )
    }

    public var srgb: SRGB {
        let chroma = (1 - abs(2 * lightness - 1)) * saturation
        return SRGB(hue: hue, chroma: chroma, minimum: lightness - chroma / 2, alpha: alpha)
    }

    public var xyz: XYZ { srgb.xyz }

    /// Blends toward another color, taking the shorter way round the hue circle.
    public func mixed(with other: HSL, amount: Double) -> HSL {
        mixed(with: other, amount: amount, along: .shorter)
    }

    /// Blends toward another color, taking the hue round the circle along `arc`.
    public func mixed(with other: HSL, amount: Double, along arc: Arc) -> HSL {
        let t = amount.clamped(to: 0...1)
        return HSL(
            hue: mixedHue(definedHue, other.definedHue, t, along: arc),
            saturation: lerp(saturation, other.saturation, t),
            lightness: lerp(lightness, other.lightness, t),
            alpha: lerp(alpha, other.alpha, t)
        )
    }

    /// `nil` for grays.
    private var definedHue: Angle? { saturation == 0 ? nil : hue }
}

extension HSL: CustomStringConvertible {
    public var description: String { describe("hsl", hue.degrees, saturation, lightness, alpha: alpha) }
}
