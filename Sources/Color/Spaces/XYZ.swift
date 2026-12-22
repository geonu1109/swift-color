/// CIE 1931 XYZ (D65 white point), the space every conversion goes through.
public struct XYZ: ColorRepresentation {
    public var x: Double
    public var y: Double
    public var z: Double
    @Clamped<UnitInterval> public var alpha: Double

    public init(x: Double, y: Double, z: Double, alpha: Double = 1) {
        self.x = x
        self.y = y
        self.z = z
        self.alpha = alpha
    }

    public func toXYZ() -> XYZ { self }
    public static func fromXYZ(_ xyz: XYZ) -> XYZ { xyz }

    public func mixed(with other: XYZ, amount: Double) -> XYZ {
        let t = amount.clamped(to: 0...1)
        return XYZ(
            x: lerp(x, other.x, t),
            y: lerp(y, other.y, t),
            z: lerp(z, other.z, t),
            alpha: lerp(alpha, other.alpha, t)
        )
    }
}

extension XYZ: CustomStringConvertible {
    public var description: String { describe("xyz-d65", x, y, z, alpha: alpha) }
}
