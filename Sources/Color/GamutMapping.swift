import LinearAlgebra

extension SRGB {
    /// Whether every component is in `0...1`, allowing for rounding error.
    public var isInGamut: Bool { vector.isInGamut }

    /// Limits every component to `0...1`.
    ///
    /// Faster than `gamutMapped(to:)`, but lightness and hue can shift.
    public func clamped() -> SRGB { clipped }
}

extension DisplayP3 {
    /// Whether every component is in `0...1`, allowing for rounding error.
    public var isInGamut: Bool { vector.isInGamut }

    /// Limits every component to `0...1`.
    ///
    /// Faster than `gamutMapped(to:)`, but lightness and hue can shift.
    public func clamped() -> DisplayP3 { clipped }
}

extension ColorProtocol {
    /// Whether sRGB can represent this color.
    public func isInGamut(of space: SRGB.Type) -> Bool { converted(to: space).isInGamut }

    /// Whether Display P3 can represent this color.
    public func isInGamut(of space: DisplayP3.Type) -> Bool { converted(to: space).isInGamut }

    /// Converts to sRGB, lowering chroma if needed to keep lightness and hue.
    /// The components are always in `0...1`.
    public func gamutMapped(to space: SRGB.Type) -> SRGB { mapped() }

    /// Converts to Display P3, lowering chroma if needed to keep lightness and hue.
    /// The components are always in `0...1`.
    public func gamutMapped(to space: DisplayP3.Type) -> DisplayP3 { mapped() }

    /// The CSS Color 4 algorithm: a binary search for the highest OKLCH chroma that
    /// fits, or that can be clipped without a noticeable difference.
    private func mapped<Target: VectorColor>() -> Target {
        let exact = converted(to: Target.self)
        if exact.vector.isInGamut { return exact.clipped }

        var color = converted(to: OKLCH.self)
        if color.lightness >= 1 { return Target(Vector3(repeating: 1), alpha: alpha) }
        if color.lightness <= 0 { return Target(.zero, alpha: alpha) }

        let noticeableDifference = 0.02
        let precision = 0.0001
        var low = 0.0
        var high = min(color.chroma, 1)  // No displayable color has a chroma near 1.
        var lowIsInGamut = true

        while high - low > precision {
            color.chroma = (low + high) / 2
            let candidate = color.converted(to: Target.self)
            if lowIsInGamut, candidate.vector.isInGamut {
                low = color.chroma
                continue
            }

            let difference = candidate.clipped.difference(to: color)
            if difference >= noticeableDifference {
                high = color.chroma
            } else if noticeableDifference - difference < precision {
                return candidate.clipped
            } else {
                low = color.chroma
                lowIsInGamut = false
            }
        }
        color.chroma = low
        return color.converted(to: Target.self).clipped
    }
}

extension VectorColor {
    fileprivate var clipped: Self { Self(vector.map { $0.clamped(to: 0...1) }, alpha: alpha) }
}

extension Vector3 {
    fileprivate var isInGamut: Bool {
        let range = -0.0001...1.0001
        return range.contains(self[0]) && range.contains(self[1]) && range.contains(self[2])
    }
}
