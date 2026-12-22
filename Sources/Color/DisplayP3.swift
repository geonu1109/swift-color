import LinearAlgebra

/// Display P3, the wide-gamut space of Apple displays.
///
/// Components are nominally `0...1`. Values outside that range are kept, and mean
/// the color is outside the P3 gamut.
public struct DisplayP3: ColorProtocol {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double {
        didSet { alpha = alpha.clamped(to: 0...1) }
    }

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha.clamped(to: 0...1)
    }

    public init(xyz: XYZ) {
        self.init((Self.toXYZ.inverse * xyz.vector).map(SRGB.encode), alpha: xyz.alpha)
    }

    public var xyz: XYZ { XYZ(Self.toXYZ.matrix * vector.map(SRGB.decode), alpha: alpha) }

    /// Linear Display P3 to XYZ, from CSS Color 4.
    private static let toXYZ = LinearMap(Matrix([
        [0.4865709486482162, 0.26566769316909306, 0.19821728523436247],
        [0.2289745640697488, 0.6917385218365064,  0.079286914093745],
        [0.0,                0.04511338185890264, 1.043944368900976],
    ]))

    public func mixed(with other: DisplayP3, amount: Double) -> DisplayP3 {
        interpolated(to: other, amount: amount)
    }
}

extension DisplayP3: VectorColor {
    var vector: Vector3 { Vector3([red, green, blue]) }

    init(_ vector: Vector3, alpha: Double) {
        self.init(red: vector[0], green: vector[1], blue: vector[2], alpha: alpha)
    }
}

extension DisplayP3: CustomStringConvertible {
    public var description: String { describe("display-p3", red, green, blue, alpha: alpha) }
}
