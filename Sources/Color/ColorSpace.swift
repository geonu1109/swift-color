/// Identifies a color space — the coordinate system a ``Color`` is stored in.
///
/// A lightweight tag for introspection: `color.space` tells you which space a
/// value was authored in, so you know which accessor reads it back exactly (a
/// `.oklch`-stored color returns its `oklch` with no conversion round-trip).
///
/// The set of colour spaces is open, because anyone can conform
/// ``ColorRepresentation``. So this is an extensible wrapper around a stable
/// identifier rather than a closed enum: a space you define contributes its own
/// value, derived from its ``ColorRepresentation/spaceIdentifier``, and there is
/// no "custom" catch-all that erases which space it actually is.
///
/// ```swift
/// extension ColorSpace {
///     static let lms = ColorSpace("lms")   // matches LMS.spaceIdentifier
/// }
/// ```
public struct ColorSpace: Hashable, Sendable, Codable, RawRepresentable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public static let sRGB = ColorSpace("srgb")
    public static let linearSRGB = ColorSpace("srgb-linear")
    public static let displayP3 = ColorSpace("display-p3")
    public static let hsl = ColorSpace("hsl")
    public static let hsv = ColorSpace("hsv")
    public static let oklab = ColorSpace("oklab")
    public static let oklch = ColorSpace("oklch")
    public static let xyz = ColorSpace("xyz-d65")
}

extension ColorSpace: CustomStringConvertible {
    public var description: String { rawValue }
}
