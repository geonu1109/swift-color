import LinearAlgebra

/// The hue geometry ``HSL`` and ``HSV`` share.
extension SRGB {
    init(hue: Angle, chroma: Double, minimum: Double, alpha: Double) {
        let sector = hue.normalized.degrees / 60
        let second = chroma * (1 - abs(sector.truncatingRemainder(dividingBy: 2) - 1))
        let (red, green, blue) = switch sector {
        case 0..<1: (chroma, second, 0.0)
        case 1..<2: (second, chroma, 0.0)
        case 2..<3: (0.0, chroma, second)
        case 3..<4: (0.0, second, chroma)
        case 4..<5: (second, 0.0, chroma)
        default: (chroma, 0.0, second)
        }
        self.init(red: red + minimum, green: green + minimum, blue: blue + minimum, alpha: alpha)
    }

    /// The hue is zero for grays.
    var hueAndChroma: (hue: Angle, chroma: Double, maximum: Double, minimum: Double) {
        let maximum = max(red, green, blue)
        let minimum = min(red, green, blue)
        let chroma = maximum - minimum

        // Grays converted through XYZ carry rounding noise, not a real hue.
        guard chroma >= 1e-9 else { return (.zero, 0, maximum, minimum) }

        let sector = switch maximum {
        case red: (green - blue) / chroma
        case green: (blue - red) / chroma + 2
        default: (red - green) / chroma + 4
        }
        return (.degrees(60 * sector), chroma, maximum, minimum)
    }
}
