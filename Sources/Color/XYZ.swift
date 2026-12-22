import LinearAlgebra

/// CIE 1931 XYZ (D65), the space every conversion goes through.
public struct XYZ: ColorProtocol {
    public var x: Double
    public var y: Double
    public var z: Double
    public var alpha: Double {
        didSet { alpha = alpha.clamped(to: 0...1) }
    }

    public init(x: Double, y: Double, z: Double, alpha: Double = 1) {
        self.x = x
        self.y = y
        self.z = z
        self.alpha = alpha.clamped(to: 0...1)
    }

    public init(xyz: XYZ) { self = xyz }

    public var xyz: XYZ { self }

    public func mixed(with other: XYZ, amount: Double) -> XYZ {
        interpolated(to: other, amount: amount)
    }
}

extension XYZ: VectorColor {
    var vector: Vector3 { Vector3([x, y, z]) }

    init(_ vector: Vector3, alpha: Double) {
        self.init(x: vector[0], y: vector[1], z: vector[2], alpha: alpha)
    }
}

extension XYZ: CustomStringConvertible {
    public var description: String { describe("xyz-d65", x, y, z, alpha: alpha) }
}
