import LinearAlgebra

/// Hue, saturation and value, an encoding of ``SRGB``. Also known as ``HSB``.
public struct HSV: ColorProtocol {
    @Normalized public var hue: Angle
    public var saturation: Double
    public var value: Double
    public var alpha: Double {
        didSet { alpha = alpha.clamped(to: 0...1) }
    }

    public init(hue: Angle, saturation: Double, value: Double, alpha: Double = 1) {
        self.hue = hue
        self.saturation = saturation
        self.value = value
        self.alpha = alpha.clamped(to: 0...1)
    }

    public init(xyz: XYZ) { self.init(SRGB(xyz: xyz)) }

    public init(_ srgb: SRGB) {
        let (hue, chroma, maximum, _) = srgb.hueAndChroma
        self.init(
            hue: hue,
            saturation: maximum == 0 ? 0 : chroma / maximum,
            value: maximum,
            alpha: srgb.alpha
        )
    }

    public var srgb: SRGB {
        let chroma = value * saturation
        return SRGB(hue: hue, chroma: chroma, minimum: value - chroma, alpha: alpha)
    }

    public var xyz: XYZ { srgb.xyz }

    /// Blends toward another color, taking the shorter way round the hue circle.
    public func mixed(with other: HSV, amount: Double) -> HSV {
        mixed(with: other, amount: amount, along: .shorter)
    }

    /// Blends toward another color, taking the hue round the circle along `arc`.
    public func mixed(with other: HSV, amount: Double, along arc: Arc) -> HSV {
        let t = amount.clamped(to: 0...1)
        return HSV(
            hue: mixedHue(definedHue, other.definedHue, t, along: arc),
            saturation: lerp(saturation, other.saturation, t),
            value: lerp(value, other.value, t),
            alpha: lerp(alpha, other.alpha, t)
        )
    }

    /// `nil` for grays.
    private var definedHue: Angle? { saturation == 0 ? nil : hue }
}

/// Apple's and Adobe's name for ``HSV``, where `value` is called `brightness`.
public typealias HSB = HSV

extension HSV {
    public init(hue: Angle, saturation: Double, brightness: Double, alpha: Double = 1) {
        self.init(hue: hue, saturation: saturation, value: brightness, alpha: alpha)
    }

    /// The same component as ``value``.
    public var brightness: Double {
        get { value }
        set { value = newValue }
    }
}

extension HSV: CustomStringConvertible {
    public var description: String { describe("hsv", hue.degrees, saturation, value, alpha: alpha) }
}
