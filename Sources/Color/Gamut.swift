import LinearAlgebra

extension ColorRepresentation {
    /// Whether an RGB space can represent this color.
    public func isInGamut<Space: RGBRepresentation>(of space: Space.Type) -> Bool {
        converted(to: Space.self).isInGamut
    }

    /// Converts to an RGB space, changing the color as little as possible if the
    /// space cannot represent it. The components are always in `0...1`.
    ///
    /// Follows CSS Color 4: chroma is reduced in OKLCH, keeping lightness and hue,
    /// until the color fits or clipping it makes no noticeable difference.
    public func gamutMapped<Space: RGBRepresentation>(to space: Space.Type) -> Space {
        let exact = converted(to: Space.self)
        if exact.isInGamut { return exact.clamped() }

        var current = converted(to: OKLCH.self)
        if current.lightness >= 1 { return Space(red: 1, green: 1, blue: 1, alpha: alpha) }
        if current.lightness <= 0 { return Space(red: 0, green: 0, blue: 0, alpha: alpha) }

        let noticeable = 0.02
        let epsilon = 0.0001
        var low = 0.0
        // No displayable color has a chroma near 1.
        var high = min(current.chroma, 1)
        var lowIsInGamut = true

        while high - low > epsilon {
            current.chroma = (low + high) / 2
            let candidate = current.converted(to: Space.self)

            if lowIsInGamut, candidate.isInGamut {
                low = current.chroma
                continue
            }

            let clipped = candidate.clamped()
            let difference = clipped.difference(to: current)
            if difference < noticeable {
                if noticeable - difference < epsilon { return clipped }
                lowIsInGamut = false
                low = current.chroma
            } else {
                high = current.chroma
            }
        }
        current.chroma = low
        return current.converted(to: Space.self).clamped()
    }
}
