import LinearAlgebra

// HSL and HSB(HSV) are cylindrical re-encodings of gamma-encoded sRGB, so they
// convert to/from SRGB directly and reach XYZ through it.

private func hueToRGB(hue: Angle, chroma: Double, m: Double) -> (Double, Double, Double) {
    let hp = hue.normalized.degrees / 60
    let x = chroma * (1 - abs(hp.truncatingRemainder(dividingBy: 2) - 1))
    let (r, g, b): (Double, Double, Double)
    switch hp {
    case 0..<1: (r, g, b) = (chroma, x, 0)
    case 1..<2: (r, g, b) = (x, chroma, 0)
    case 2..<3: (r, g, b) = (0, chroma, x)
    case 3..<4: (r, g, b) = (0, x, chroma)
    case 4..<5: (r, g, b) = (x, 0, chroma)
    default: (r, g, b) = (chroma, 0, x)
    }
    return (r + m, g + m, b + m)
}

private func hueChroma(
    red: Double,
    green: Double,
    blue: Double
) -> (hue: Angle, chroma: Double, max: Double, min: Double) {
    let maximum = max(red, green, blue)
    let minimum = min(red, green, blue)
    // Converting a grey through XYZ leaves float noise between the channels,
    // which would otherwise give it an arbitrary hue.
    let difference = maximum - minimum
    let chroma = difference < 1e-9 ? 0 : difference
    let degrees: Double
    if chroma == 0 {
        degrees = 0
    } else if maximum == red {
        degrees = 60 * ((green - blue) / chroma)
    } else if maximum == green {
        degrees = 60 * ((blue - red) / chroma + 2)
    } else {
        degrees = 60 * ((red - green) / chroma + 4)
    }
    return (Angle(degrees: degrees), chroma, maximum, minimum)
}

/// Hue–saturation–lightness, an encoding of sRGB. `saturation` and `lightness`
/// are nominally `0...1`; `hue` is an ``Angle``, always normalized to `[0°, 360°)`.
public struct HSL: ColorRepresentation {
    @Normalized public var hue: Angle
    public var saturation: Double
    public var lightness: Double
    @Clamped<UnitInterval> public var alpha: Double

    public init(hue: Angle, saturation: Double, lightness: Double, alpha: Double = 1) {
        self.hue = hue
        self.saturation = saturation
        self.lightness = lightness
        self.alpha = alpha
    }

    public var srgb: SRGB {
        let chroma = (1 - abs(2 * lightness - 1)) * saturation
        let (r, g, b) = hueToRGB(hue: hue, chroma: chroma, m: lightness - chroma / 2)
        return SRGB(red: r, green: g, blue: b, alpha: alpha)
    }

    public func toXYZ() -> XYZ { srgb.toXYZ() }

    public static func fromXYZ(_ xyz: XYZ) -> HSL {
        let rgb = SRGB.fromXYZ(xyz)
        let (hue, chroma, maximum, minimum) = hueChroma(red: rgb.red, green: rgb.green, blue: rgb.blue)
        let lightness = (maximum + minimum) / 2
        let denominator = 1 - abs(2 * lightness - 1)
        let saturation = denominator == 0 ? 0 : chroma / denominator
        return HSL(hue: hue, saturation: saturation, lightness: lightness, alpha: xyz.alpha)
    }

    private var meaningfulHue: Angle? { saturation == 0 ? nil : hue }

    /// Blends toward another color, taking the shorter way round the hue circle.
    public func mixed(with other: HSL, amount: Double) -> HSL {
        mixed(with: other, amount: amount, along: .shorter)
    }

    /// Blends toward another color, taking the hue round the circle along `arc`.
    public func mixed(with other: HSL, amount: Double, along arc: Arc) -> HSL {
        let t = amount.clamped(to: 0...1)
        return HSL(
            hue: mixedHue(meaningfulHue, other.meaningfulHue, t, along: arc),
            saturation: lerp(saturation, other.saturation, t),
            lightness: lerp(lightness, other.lightness, t),
            alpha: lerp(alpha, other.alpha, t)
        )
    }
}

extension HSL: CustomStringConvertible {
    public var description: String { describe("hsl", hue.degrees, saturation, lightness, alpha: alpha) }
}

/// Hue–saturation–value, an encoding of sRGB. `saturation` and `value` are
/// nominally `0...1`; `hue` is an ``Angle``, always normalized to `[0°, 360°)`.
/// Apple/Adobe call this **HSB** (with `value` spelled `brightness`); see the
/// ``HSB`` alias.
public struct HSV: ColorRepresentation {
    @Normalized public var hue: Angle
    public var saturation: Double
    public var value: Double
    @Clamped<UnitInterval> public var alpha: Double

    public init(hue: Angle, saturation: Double, value: Double, alpha: Double = 1) {
        self.hue = hue
        self.saturation = saturation
        self.value = value
        self.alpha = alpha
    }

    /// Apple/Adobe spelling: `brightness` is the same channel as `value`.
    public init(hue: Angle, saturation: Double, brightness: Double, alpha: Double = 1) {
        self.init(hue: hue, saturation: saturation, value: brightness, alpha: alpha)
    }

    /// Alias for ``value`` using Apple/Adobe's "brightness" terminology.
    public var brightness: Double {
        get { value }
        set { value = newValue }
    }

    public var srgb: SRGB {
        let chroma = value * saturation
        let (r, g, b) = hueToRGB(hue: hue, chroma: chroma, m: value - chroma)
        return SRGB(red: r, green: g, blue: b, alpha: alpha)
    }

    public func toXYZ() -> XYZ { srgb.toXYZ() }

    public static func fromXYZ(_ xyz: XYZ) -> HSV {
        let rgb = SRGB.fromXYZ(xyz)
        let (hue, chroma, maximum, _) = hueChroma(red: rgb.red, green: rgb.green, blue: rgb.blue)
        let saturation = maximum == 0 ? 0 : chroma / maximum
        return HSV(hue: hue, saturation: saturation, value: maximum, alpha: xyz.alpha)
    }

    private var meaningfulHue: Angle? { saturation == 0 ? nil : hue }

    /// Blends toward another color, taking the shorter way round the hue circle.
    public func mixed(with other: HSV, amount: Double) -> HSV {
        mixed(with: other, amount: amount, along: .shorter)
    }

    /// Blends toward another color, taking the hue round the circle along `arc`.
    public func mixed(with other: HSV, amount: Double, along arc: Arc) -> HSV {
        let t = amount.clamped(to: 0...1)
        return HSV(
            hue: mixedHue(meaningfulHue, other.meaningfulHue, t, along: arc),
            saturation: lerp(saturation, other.saturation, t),
            value: lerp(value, other.value, t),
            alpha: lerp(alpha, other.alpha, t)
        )
    }
}

extension HSV: CustomStringConvertible {
    public var description: String { describe("hsv", hue.degrees, saturation, value, alpha: alpha) }
}

/// `HSB` (hue, saturation, brightness) is Apple's and Adobe's name for ``HSV``.
public typealias HSB = HSV
