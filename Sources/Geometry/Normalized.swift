/// Stores an ``Angle`` folded into `[0°, 360°)`.
///
/// Apply it to a property whose value is a *direction* rather than an amount of
/// rotation, so that `400°` and `40°` are the same stored value. The invariant
/// holds on initialization, on assignment, through key-path writes and through
/// decoding, which is what plain clamping inside an initializer cannot give you.
///
/// ```swift
/// struct Turret {
///     @Normalized var heading: Angle   // a direction, so it wraps
///     var accumulatedRotation: Angle   // an amount, so it does not
/// }
/// ```
@propertyWrapper
public struct Normalized: Hashable, Sendable, Codable {
    private var storage: Angle

    public var wrappedValue: Angle {
        get { storage }
        set { storage = newValue.normalized }
    }

    public init(wrappedValue: Angle) {
        storage = wrappedValue.normalized
    }

    /// The normalized angle, for when you want it via `$property`.
    public var projectedValue: Angle { storage }

    public init(from decoder: any Decoder) throws {
        self.init(wrappedValue: try Angle(from: decoder))
    }

    public func encode(to encoder: any Encoder) throws {
        try storage.encode(to: encoder)
    }
}
