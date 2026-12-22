// Fixed-size linear algebra for the color conversions. The dimensions are part
// of each type, so a mis-sized multiply is a compile error rather than a runtime
// surprise, and the constant 3×3 color matrices read as three rows.
//
// These are plain stored properties rather than `InlineArray` behind value
// generics: every matrix in colour science here is 3×3, and the generic version
// was the single reason the package required the 2025-era OS releases.

/// A three-component vector of `Double`s, held inline with no heap allocation.
struct Vector3 {
    var x, y, z: Double

    init(_ x: Double, _ y: Double, _ z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    subscript(_ index: Int) -> Double {
        switch index {
        case 0: x
        case 1: y
        default: z
        }
    }
}

/// A row-major 3×3 matrix. A `Matrix3x3` is a linear map from a `Vector3` to a
/// `Vector3`; `*` is the only operation the colour conversions need.
struct Matrix3x3 {
    var row0, row1, row2: Vector3

    init(_ row0: Vector3, _ row1: Vector3, _ row2: Vector3) {
        self.row0 = row0
        self.row1 = row1
        self.row2 = row2
    }

    static func * (matrix: Matrix3x3, vector: Vector3) -> Vector3 {
        func dot(_ row: Vector3) -> Double {
            row.x * vector.x + row.y * vector.y + row.z * vector.z
        }
        return Vector3(dot(matrix.row0), dot(matrix.row1), dot(matrix.row2))
    }

    /// Row-by-column product, used only to check a matrix against its inverse.
    static func * (lhs: Matrix3x3, rhs: Matrix3x3) -> Matrix3x3 {
        let columns = (
            Vector3(rhs.row0.x, rhs.row1.x, rhs.row2.x),
            Vector3(rhs.row0.y, rhs.row1.y, rhs.row2.y),
            Vector3(rhs.row0.z, rhs.row1.z, rhs.row2.z)
        )
        func row(_ r: Vector3) -> Vector3 {
            func dot(_ c: Vector3) -> Double { r.x * c.x + r.y * c.y + r.z * c.z }
            return Vector3(dot(columns.0), dot(columns.1), dot(columns.2))
        }
        return Matrix3x3(row(lhs.row0), row(lhs.row1), row(lhs.row2))
    }

    static let identity = Matrix3x3(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
}
