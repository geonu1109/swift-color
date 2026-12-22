public extension Color {
    /// Blend toward another color.
    ///
    /// The interpolation space is a *type*, not a fixed list of cases, so any
    /// space works — including ones you conformed yourself.
    ///
    /// - Parameters:
    ///   - other: The color to blend toward.
    ///   - amount: `0` returns `self`, `1` returns `other`.
    ///   - space: The space to interpolate in. Defaults to ``OKLCH``, which is
    ///     perceptually even.
    ///   - arc: For a space with a hue, which way round the circle to travel.
    ///     Defaults to ``Arc/shorter``, the CSS Color 4 default; pass
    ///     ``Arc/longer`` for a gradient that deliberately takes the long way.
    ///
    /// ```swift
    /// red.mixed(with: blue, amount: 0.5)                        // via OKLCH
    /// red.mixed(with: blue, amount: 0.5, in: SRGB.self)         // naive, matches CSS/UIColor
    /// red.mixed(with: blue, amount: 0.5, along: .longer)        // the long way round
    /// ```
    func mixed<Space: ColorRepresentation>(
        with other: Color,
        amount: Double,
        in space: Space.Type = OKLCH.self,
        along arc: Arc = .shorter
    ) -> Color {
        let t = amount.clamped(to: 0...1)
        let start = converted(to: Space.self)
        let end = other.converted(to: Space.self)
        return Color(start.interpolated(toward: end, amount: t, along: arc))
    }

    /// Return a copy with OKLCH lightness set to `value` (clamped to `0...1`).
    func lightness(_ value: Double) -> Color {
        var components = oklch
        components.lightness = value.clamped(to: 0...1)
        return Color(components)
    }

    /// Return a copy with OKLCH chroma set to `value`. Negative values are held
    /// at `0` by ``OKLCH/chroma``.
    func chroma(_ value: Double) -> Color {
        var components = oklch
        components.chroma = value
        return Color(components)
    }

    /// Return a copy with OKLCH hue set to `angle`.
    func hue(_ angle: Angle) -> Color {
        var components = oklch
        components.hue = angle
        return Color(components)
    }

    /// Return a fully desaturated copy of the same lightness.
    func grayscale() -> Color {
        var components = oklch
        components.chroma = 0
        return Color(components)
    }

    /// Return a copy with its hue rotated by `delta`.
    func rotatedHue(by delta: Angle) -> Color {
        var components = oklch
        components.hue = components.hue + delta
        return Color(components)
    }

    /// The complementary color (hue rotated 180°).
    var complementary: Color { rotatedHue(by: .halfTurn) }
}
