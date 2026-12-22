import LinearAlgebra

typealias Vector3 = Vector<3, Double>

/// A 3×3 matrix and its inverse.
struct LinearMap {
    let matrix: Matrix<3, 3, Double>
    let inverse: Matrix<3, 3, Double>

    /// Traps if `matrix` is singular.
    init(_ matrix: Matrix<3, 3, Double>) {
        self.matrix = matrix
        inverse = matrix.inverse!
    }
}

/// A color whose three components can be treated as a vector.
protocol VectorColor: ColorProtocol {
    var vector: Vector3 { get }

    init(_ vector: Vector3, alpha: Double)
}

extension VectorColor {
    func interpolated(to other: Self, amount: Double) -> Self {
        let t = amount.clamped(to: 0...1)
        return Self(vector + (other.vector - vector) * t, alpha: lerp(alpha, other.alpha, t))
    }
}

extension Vector3 {
    func map(_ transform: (Double) -> Double) -> Vector3 {
        Vector3([transform(self[0]), transform(self[1]), transform(self[2])])
    }
}

extension Double {
    /// NaN becomes the lower bound.
    func clamped(to range: ClosedRange<Double>) -> Double {
        isNaN ? range.lowerBound : min(max(self, range.lowerBound), range.upperBound)
    }
}

func lerp(_ from: Double, _ to: Double, _ amount: Double) -> Double {
    from + (to - from) * amount
}

/// Blends two hues. A gray has no hue (`nil`), so it takes the other color's.
func mixedHue(_ from: Angle?, _ to: Angle?, _ amount: Double, along arc: Arc) -> Angle {
    guard let from, let to else { return from ?? to ?? .zero }
    return from.mixed(with: to, amount: amount, along: arc)
}
