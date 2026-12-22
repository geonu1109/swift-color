public extension Color {
    /// Whether the color lies within `space`'s gamut, i.e. whether every
    /// coordinate falls inside the nominal range the space declares.
    ///
    /// Works for any space, including ones you conformed yourself, because the
    /// ranges come from ``ColorRepresentation/coordinateBounds`` rather than
    /// being hard-coded here.
    ///
    /// ```swift
    /// let vivid = Color(DisplayP3(red: 1, green: 0, blue: 0))
    /// vivid.isInGamut(of: SRGB.self)       // false
    /// vivid.isInGamut(of: DisplayP3.self)  // true
    /// ```
    func isInGamut<Space: ColorRepresentation>(
        of space: Space.Type = SRGB.self,
        tolerance: Double = 0.0001
    ) -> Bool {
        converted(to: Space.self).isWithinBounds(tolerance: tolerance)
    }

    /// Hard-clip into `space` by clamping each coordinate to its nominal range.
    /// Fast, but can shift hue and crush saturated colors.
    func clamped<Space: ColorRepresentation>(to space: Space.Type = SRGB.self) -> Color {
        Color(converted(to: Space.self).clampedToBounds())
    }

    /// Map into `space`'s gamut perceptually, following the CSS Color 4
    /// algorithm: reduce chroma in OKLCH (keeping lightness and hue) until the
    /// color is displayable, using ΔEOK to stay visually as close as possible.
    func gamutMapped<Space: ColorRepresentation>(to space: Space.Type = SRGB.self) -> Color {
        if isInGamut(of: Space.self) { return self }

        var current = oklch
        if current.lightness >= 1 { return Color(SRGB(red: 1, green: 1, blue: 1, alpha: alpha)).clamped(to: Space.self) }
        if current.lightness <= 0 { return Color(SRGB(red: 0, green: 0, blue: 0, alpha: alpha)).clamped(to: Space.self) }

        let jnd = 0.02
        let epsilon = 0.0001
        var low = 0.0
        var high = current.chroma
        var lowIsInGamut = true

        while high - low > epsilon {
            let chroma = (low + high) / 2
            current.chroma = chroma
            let candidate = Color(current)

            if lowIsInGamut, candidate.isInGamut(of: Space.self) {
                low = chroma
                continue
            }

            let clipped = candidate.clamped(to: Space.self)
            let deltaE = deltaEOK(clipped.oklab, candidate.oklab)
            if deltaE < jnd {
                if jnd - deltaE < epsilon { return clipped }
                lowIsInGamut = false
                low = chroma
            } else {
                high = chroma
            }
        }
        current.chroma = low
        return Color(current).clamped(to: Space.self)
    }

    /// Whether the color lies within the sRGB gamut.
    var isInSRGBGamut: Bool { isInGamut(of: SRGB.self) }

    /// Hard-clip into sRGB by clamping each component to `0...1`.
    func clampedToSRGB() -> Color { clamped(to: SRGB.self) }

    /// Map into the sRGB gamut perceptually. See ``gamutMapped(to:)``.
    func gamutMappedToSRGB() -> Color { gamutMapped(to: SRGB.self) }
}

/// Euclidean distance between two colors in OKLab — a good perceptual difference
/// metric (a value near 0.02 is roughly one just-noticeable difference).
func deltaEOK(_ a: OKLab, _ b: OKLab) -> Double {
    let dl = a.lightness - b.lightness
    let da = a.a - b.a
    let db = a.b - b.b
    return (dl * dl + da * da + db * db).squareRoot()
}
