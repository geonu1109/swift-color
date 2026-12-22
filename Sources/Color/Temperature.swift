import LinearAlgebra

extension XYZ {
    /// The white of a black body at `temperature` kelvin, with a luminance of `1`.
    ///
    /// Lower temperatures are more orange and higher ones more blue. `temperature` is
    /// limited to `1667...25000`, the range of the approximation by Kim et al. (2002).
    public init(temperature: Double) {
        let kelvin = temperature.clamped(to: 1667...25000)
        let t = 1000 / kelvin

        let x = kelvin <= 4000
            ? ((-0.2661239 * t - 0.2343589) * t + 0.8776956) * t + 0.179910
            : ((-3.0258469 * t + 2.1070379) * t + 0.2226347) * t + 0.240390

        let y = switch kelvin {
        case ...2222: ((-1.1063814 * x - 1.34811020) * x + 2.18555832) * x - 0.20219683
        case ...4000: ((-0.9549476 * x - 1.37418593) * x + 2.09137015) * x - 0.16748867
        default: ((3.0817580 * x - 5.87338670) * x + 3.75112997) * x - 0.37001483
        }

        self.init(x: x / y, y: 1, z: (1 - x - y) / y)
    }
}

extension ColorProtocol {
    /// Shifts the color as if the light changed from `source` to `target` kelvin.
    ///
    /// A lower `target` than `source` makes the color warmer, and a higher one cooler.
    /// Both are limited to `1667...25000`. RGB components may fall outside `0...1`.
    public func adapted(from source: Double, to target: Double) -> Self {
        guard source != target else { return self }

        let sourceCones = bradford.matrix * XYZ(temperature: source).vector
        let targetCones = bradford.matrix * XYZ(temperature: target).vector
        var cones = bradford.matrix * xyz.vector
        for i in 0..<3 { cones[i] *= targetCones[i] / sourceCones[i] }
        return Self(xyz: XYZ(bradford.inverse * cones, alpha: alpha))
    }
}

/// XYZ to the cone responses of the Bradford chromatic adaptation transform.
private let bradford = LinearMap(Matrix([
    [0.8951, 0.2664, -0.1614],
    [-0.7502, 1.7135, 0.0367],
    [0.0389, -0.0685, 1.0296],
]))
