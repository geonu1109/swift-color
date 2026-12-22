import LinearAlgebra

/// A color made of red, green and blue components.
///
/// Components are nominally `0...1`. A value outside that range is kept: it means
/// the color is outside this space's gamut.
public protocol RGBRepresentation: ColorRepresentation {
    var red: Double { get set }
    var green: Double { get set }
    var blue: Double { get set }

    init(red: Double, green: Double, blue: Double, alpha: Double)
}

extension RGBRepresentation {
    /// Whether every component is in `0...1`, allowing for rounding error.
    public var isInGamut: Bool {
        let range = -0.0001...1.0001
        return range.contains(red) && range.contains(green) && range.contains(blue)
    }

    /// A copy with every component limited to `0...1`.
    ///
    /// Fast, but lightness and hue can shift. ``ColorRepresentation/gamutMapped(to:)``
    /// keeps them.
    public func clamped() -> Self {
        map { $0.clamped(to: 0...1) }
    }

    public func mixed(with other: Self, amount: Double) -> Self {
        let t = amount.clamped(to: 0...1)
        return Self(
            red: lerp(red, other.red, t),
            green: lerp(green, other.green, t),
            blue: lerp(blue, other.blue, t),
            alpha: lerp(alpha, other.alpha, t)
        )
    }

    func map(_ transform: (Double) -> Double) -> Self {
        Self(red: transform(red), green: transform(green), blue: transform(blue), alpha: alpha)
    }

    /// Applies a matrix from this space's components to XYZ.
    func toXYZ(by map: LinearMap) -> XYZ {
        let v = map.matrix * Vector([red, green, blue])
        return XYZ(x: v[0], y: v[1], z: v[2], alpha: alpha)
    }

    init(_ xyz: XYZ, by map: LinearMap) {
        let v = map.inverse * Vector([xyz.x, xyz.y, xyz.z])
        self.init(red: v[0], green: v[1], blue: v[2], alpha: xyz.alpha)
    }
}

/// sRGB without gamma encoding, so components are proportional to light.
public struct LinearSRGB: RGBRepresentation {
    public var red: Double
    public var green: Double
    public var blue: Double
    @Clamped<UnitInterval> public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    /// Linear sRGB → CIE XYZ (D65). CSS Color 4 reference values.
    static let xyz = LinearMap(Matrix([
        [0.41239079926595934, 0.357584339383878,   0.1804807884018343],
        [0.21263900587151027, 0.715168678767756,   0.07219231536073371],
        [0.01933081871559182, 0.11919477979462598, 0.9505321522496607],
    ]))

    public func toXYZ() -> XYZ { toXYZ(by: Self.xyz) }

    public static func fromXYZ(_ xyz: XYZ) -> LinearSRGB { LinearSRGB(xyz, by: Self.xyz) }
}

extension LinearSRGB: CustomStringConvertible {
    public var description: String { describe("srgb-linear", red, green, blue, alpha: alpha) }
}

/// Gamma-encoded sRGB, the default space of the web and most images.
public struct SRGB: RGBRepresentation {
    public var red: Double
    public var green: Double
    public var blue: Double
    @Clamped<UnitInterval> public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public var linear: LinearSRGB {
        let color = map(TransferFunction.sRGB.toLinear)
        return LinearSRGB(red: color.red, green: color.green, blue: color.blue, alpha: alpha)
    }

    public func toXYZ() -> XYZ { linear.toXYZ() }

    public static func fromXYZ(_ xyz: XYZ) -> SRGB {
        SRGB(xyz, by: LinearSRGB.xyz).map(TransferFunction.sRGB.toEncoded)
    }
}

extension SRGB: CustomStringConvertible {
    public var description: String { describe("srgb", red, green, blue, alpha: alpha) }
}

/// Display P3, the wide-gamut space of Apple displays. It uses the same transfer
/// function as sRGB with wider primaries.
public struct DisplayP3: RGBRepresentation {
    public var red: Double
    public var green: Double
    public var blue: Double
    @Clamped<UnitInterval> public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    /// Linear Display P3 → CIE XYZ (D65). CSS Color 4 reference values.
    static let xyz = LinearMap(Matrix([
        [0.4865709486482162, 0.26566769316909306, 0.19821728523436247],
        [0.2289745640697488, 0.6917385218365064,  0.079286914093745],
        [0.0,                0.04511338185890264, 1.043944368900976],
    ]))

    public func toXYZ() -> XYZ { map(TransferFunction.sRGB.toLinear).toXYZ(by: Self.xyz) }

    public static func fromXYZ(_ xyz: XYZ) -> DisplayP3 {
        DisplayP3(xyz, by: Self.xyz).map(TransferFunction.sRGB.toEncoded)
    }
}

extension DisplayP3: CustomStringConvertible {
    public var description: String { describe("display-p3", red, green, blue, alpha: alpha) }
}

// MARK: - Named sRGB colors

/// The conventional web/sRGB definitions of these named colors.
public extension SRGB {
    static let red = SRGB(red: 1, green: 0, blue: 0)
    static let green = SRGB(red: 0, green: 1, blue: 0)
    static let blue = SRGB(red: 0, green: 0, blue: 1)
    static let cyan = SRGB(red: 0, green: 1, blue: 1)
    static let magenta = SRGB(red: 1, green: 0, blue: 1)
    static let yellow = SRGB(red: 1, green: 1, blue: 0)

    static let white = SRGB(red: 1, green: 1, blue: 1)
    static let lightGray = SRGB(red: 2 / 3, green: 2 / 3, blue: 2 / 3)
    static let gray = SRGB(red: 0.5, green: 0.5, blue: 0.5)
    static let darkGray = SRGB(red: 1 / 3, green: 1 / 3, blue: 1 / 3)
    static let black = SRGB(red: 0, green: 0, blue: 0)

    /// Fully transparent.
    static let clear = SRGB(red: 0, green: 0, blue: 0, alpha: 0)
}
