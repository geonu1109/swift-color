import LinearAlgebra

/// sRGB without gamma encoding, so components are proportional to light.
public struct LinearSRGB: ColorProtocol {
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
        self.init(Self.toXYZ.inverse * xyz.vector, alpha: xyz.alpha)
    }

    public var xyz: XYZ { XYZ(Self.toXYZ.matrix * vector, alpha: alpha) }

    /// From CSS Color 4.
    private static let toXYZ = LinearMap(Matrix([
        [0.41239079926595934, 0.357584339383878,   0.1804807884018343],
        [0.21263900587151027, 0.715168678767756,   0.07219231536073371],
        [0.01933081871559182, 0.11919477979462598, 0.9505321522496607],
    ]))

    public func mixed(with other: LinearSRGB, amount: Double) -> LinearSRGB {
        interpolated(to: other, amount: amount)
    }
}

extension LinearSRGB: VectorColor {
    var vector: Vector3 { Vector3([red, green, blue]) }

    init(_ vector: Vector3, alpha: Double) {
        self.init(red: vector[0], green: vector[1], blue: vector[2], alpha: alpha)
    }
}

extension LinearSRGB: CustomStringConvertible {
    public var description: String { describe("srgb-linear", red, green, blue, alpha: alpha) }
}
