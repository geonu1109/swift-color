import Foundation
import LinearAlgebra

/// OKLab, a perceptually uniform space.
///
/// `lightness` is nominally `0...1`. `a` runs from green to red and `b` from blue
/// to yellow.
public struct OKLab: ColorProtocol {
    public var lightness: Double
    public var a: Double
    public var b: Double
    public var alpha: Double {
        didSet { alpha = alpha.clamped(to: 0...1) }
    }

    public init(lightness: Double, a: Double, b: Double, alpha: Double = 1) {
        self.lightness = lightness
        self.a = a
        self.b = b
        self.alpha = alpha.clamped(to: 0...1)
    }

    public init(xyz: XYZ) {
        let cones = Self.xyzToCones.matrix * xyz.vector
        self.init(Self.conesToLab.matrix * cones.map(cbrt), alpha: xyz.alpha)
    }

    public var xyz: XYZ {
        let cones = (Self.conesToLab.inverse * vector).map { $0 * $0 * $0 }
        return XYZ(Self.xyzToCones.inverse * cones, alpha: alpha)
    }

    public func mixed(with other: OKLab, amount: Double) -> OKLab {
        interpolated(to: other, amount: amount)
    }

    /// XYZ to LMS cone responses, from CSS Color 4.
    private static let xyzToCones = LinearMap(Matrix([
        [0.8190224379967030, 0.3619062600528904, -0.1288737815209879],
        [0.0329836539323885, 0.9292868615863434, 0.0361446663506424],
        [0.0481771893596242, 0.2642395317527308, 0.6335478284694309],
    ]))

    /// Cube roots of LMS cone responses to OKLab, from CSS Color 4.
    private static let conesToLab = LinearMap(Matrix([
        [0.2104542683093140, 0.7936177747023054, -0.0040720430116193],
        [1.9779985324311684, -2.4285922420485799, 0.4505937096174110],
        [0.0259040424655478, 0.7827717124575296, -0.8086757549230774],
    ]))
}

extension OKLab: VectorColor {
    var vector: Vector3 { Vector3([lightness, a, b]) }

    init(_ vector: Vector3, alpha: Double) {
        self.init(lightness: vector[0], a: vector[1], b: vector[2], alpha: alpha)
    }
}

extension OKLab: CustomStringConvertible {
    public var description: String { describe("oklab", lightness, a, b, alpha: alpha) }
}
