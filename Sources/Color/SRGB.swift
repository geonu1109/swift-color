import Foundation
import LinearAlgebra

/// Gamma-encoded sRGB, the default space of the web and most images.
///
/// Components are nominally `0...1`. Values outside that range are kept, and mean
/// the color is outside the sRGB gamut.
public struct SRGB: ColorProtocol {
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

    public init(xyz: XYZ) { self.init(LinearSRGB(xyz: xyz)) }

    public init(_ linear: LinearSRGB) {
        self.init(linear.vector.map(Self.encode), alpha: linear.alpha)
    }

    public var linear: LinearSRGB { LinearSRGB(vector.map(Self.decode), alpha: alpha) }

    public var xyz: XYZ { linear.xyz }

    public func mixed(with other: SRGB, amount: Double) -> SRGB {
        interpolated(to: other, amount: amount)
    }
}

extension SRGB: VectorColor {
    var vector: Vector3 { Vector3([red, green, blue]) }

    init(_ vector: Vector3, alpha: Double) {
        self.init(red: vector[0], green: vector[1], blue: vector[2], alpha: alpha)
    }
}

extension SRGB: CustomStringConvertible {
    public var description: String { describe("srgb", red, green, blue, alpha: alpha) }
}

// MARK: - Transfer function

/// The sRGB transfer function, which Display P3 shares. Negative values mirror
/// positive ones.
extension SRGB {
    static func decode(_ encoded: Double) -> Double {
        let magnitude = abs(encoded)
        let linear = magnitude <= 0.04045 ? magnitude / 12.92 : pow((magnitude + 0.055) / 1.055, 2.4)
        return Double(signOf: encoded, magnitudeOf: linear)
    }

    static func encode(_ linear: Double) -> Double {
        let magnitude = abs(linear)
        let encoded = magnitude <= 0.0031308 ? magnitude * 12.92 : 1.055 * pow(magnitude, 1 / 2.4) - 0.055
        return Double(signOf: linear, magnitudeOf: encoded)
    }
}
