import LinearAlgebra

extension ColorProtocol {
    /// WCAG 2 relative luminance, from `0` for black to `1` for white.
    ///
    /// WCAG defines it for sRGB, so other colors are clipped to sRGB first.
    public var relativeLuminance: Double {
        let linear = converted(to: SRGB.self).clamped().linear
        return 0.2126 * linear.red + 0.7152 * linear.green + 0.0722 * linear.blue
    }

    /// WCAG 2 contrast ratio, from `1` to `21`.
    ///
    /// WCAG AA asks for at least 4.5 for body text and 3 for large text.
    public func contrastRatio(to other: some ColorProtocol) -> Double {
        let (a, b) = (relativeLuminance, other.relativeLuminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// Perceptual difference (ΔEOK). About `0.02` is just noticeable.
    public func difference(to other: some ColorProtocol) -> Double {
        (converted(to: OKLab.self).vector - other.converted(to: OKLab.self).vector).length
    }
}
