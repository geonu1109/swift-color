import LinearAlgebra

/// The cylindrical form of ``OKLab``.
///
/// `lightness` is nominally `0...1` and `chroma` is never negative.
public struct OKLCH: ColorProtocol {
    public var lightness: Double
    public var chroma: Double {
        didSet { chroma = chroma.clamped(to: 0...(.greatestFiniteMagnitude)) }
    }
    @Normalized public var hue: Angle
    public var alpha: Double {
        didSet { alpha = alpha.clamped(to: 0...1) }
    }

    public init(lightness: Double, chroma: Double, hue: Angle, alpha: Double = 1) {
        self.lightness = lightness
        self.chroma = chroma.clamped(to: 0...(.greatestFiniteMagnitude))
        self.hue = hue
        self.alpha = alpha.clamped(to: 0...1)
    }

    public init(xyz: XYZ) { self.init(OKLab(xyz: xyz)) }

    public init(_ okLab: OKLab) {
        let chroma = Vector([okLab.a, okLab.b]).length
        self.init(
            lightness: okLab.lightness,
            chroma: chroma,
            hue: chroma > Self.grayChroma ? .atan2(y: okLab.b, x: okLab.a) : .zero,
            alpha: okLab.alpha
        )
    }

    public var okLab: OKLab {
        let chroma = definedHue == nil ? 0 : chroma
        return OKLab(lightness: lightness, a: chroma * hue.cosine, b: chroma * hue.sine, alpha: alpha)
    }

    public var xyz: XYZ { okLab.xyz }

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
            hue: mixedHue(definedHue, other.definedHue, t, along: arc),
            alpha: lerp(alpha, other.alpha, t)
        )
    }

    /// `nil` for grays.
    private var definedHue: Angle? { chroma > Self.grayChroma ? hue : nil }

    /// Colors up to this chroma are grays. From CSS Color 4.
    private static let grayChroma = 4e-6
}

extension OKLCH: CustomStringConvertible {
    public var description: String { describe("oklch", lightness, chroma, hue.degrees, alpha: alpha) }
}
