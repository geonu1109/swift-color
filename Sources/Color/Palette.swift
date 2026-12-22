/// The standard sRGB colors.
extension SRGB {
    public static let red = SRGB(red: 1, green: 0, blue: 0)
    public static let green = SRGB(red: 0, green: 1, blue: 0)
    public static let blue = SRGB(red: 0, green: 0, blue: 1)
    public static let cyan = SRGB(red: 0, green: 1, blue: 1)
    public static let magenta = SRGB(red: 1, green: 0, blue: 1)
    public static let yellow = SRGB(red: 1, green: 1, blue: 0)

    public static let white = SRGB(red: 1, green: 1, blue: 1)
    public static let lightGray = SRGB(red: 2 / 3, green: 2 / 3, blue: 2 / 3)
    public static let gray = SRGB(red: 0.5, green: 0.5, blue: 0.5)
    public static let darkGray = SRGB(red: 1 / 3, green: 1 / 3, blue: 1 / 3)
    public static let black = SRGB(red: 0, green: 0, blue: 0)

    /// Fully transparent.
    public static let clear = SRGB(red: 0, green: 0, blue: 0, alpha: 0)
}

/// Hues that share one lightness and chroma, so they look equally bright, and grays.
///
/// Some, such as `yellow` and `cyan`, are outside the sRGB gamut.
extension OKLCH {
    public static let red = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(29))
    public static let yellow = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(102))
    public static let green = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(142))
    public static let cyan = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(195))
    public static let blue = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(264))
    public static let magenta = OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(328))

    public static let white = OKLCH(lightness: 1, chroma: 0, hue: .zero)
    public static let lightGray = OKLCH(lightness: 0.85, chroma: 0, hue: .zero)
    public static let gray = OKLCH(lightness: 0.7, chroma: 0, hue: .zero)
    public static let darkGray = OKLCH(lightness: 0.45, chroma: 0, hue: .zero)
    public static let black = OKLCH(lightness: 0, chroma: 0, hue: .zero)
}
