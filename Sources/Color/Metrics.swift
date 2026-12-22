import LinearAlgebra

extension ColorRepresentation {
    /// The WCAG 2.x relative luminance, from `0` for black to `1` for white.
    ///
    /// WCAG defines it for sRGB, so other colors are clipped to sRGB first.
    public var relativeLuminance: Double {
        let linear = converted(to: SRGB.self).clamped().linear
        return 0.2126 * linear.red + 0.7152 * linear.green + 0.0722 * linear.blue
    }

    /// The WCAG contrast ratio, from `1` to `21`.
    ///
    /// WCAG AA asks for at least 4.5 for body text and 3 for large text.
    public func contrastRatio(to other: some ColorRepresentation) -> Double {
        let a = relativeLuminance
        let b = other.relativeLuminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// The perceptual difference (ΔEOK, the distance in OKLab).
    ///
    /// About `0.02` is just noticeable.
    public func difference(to other: some ColorRepresentation) -> Double {
        let a = converted(to: OKLab.self)
        let b = other.converted(to: OKLab.self)
        return (Vector([a.lightness, a.a, a.b]) - Vector([b.lightness, b.a, b.b])).length
    }
}
