/// The nominal range of a colour component, carried in the type so that a
/// ``Clamped`` property costs no extra storage.
public protocol ComponentBounds: Sendable {
    static var bounds: ClosedRange<Double> { get }
}

/// `0...1`. The range of opacity, and the nominal range of most colour components.
public enum UnitInterval: ComponentBounds {
    public static let bounds = 0.0...1.0
}

/// `0...∞`. Chroma has no upper bound, but negative chroma is undefined.
public enum NonNegative: ComponentBounds {
    public static let bounds = 0.0...Double.greatestFiniteMagnitude
}

/// Keeps a value inside `B`'s range, folding NaN to the lower bound.
///
/// Use it only where a value outside the range has **no meaning** — opacity, or
/// chroma below zero. Colour components are deliberately *not* clamped: a value
/// outside `0...1` says the colour is outside that space's gamut, and throwing
/// that away is the very thing this library exists to avoid. To ask about a
/// component's range without changing it, use ``ColorRepresentation/isWithinBounds``.
///
/// The invariant holds on initialization, on assignment, through key-path writes
/// and through decoding. Because the range lives in the type, a wrapped
/// property is the same 8 bytes as a bare `Double`, and synthesized `Codable`
/// still produces a flat number.
@propertyWrapper
public struct Clamped<B: ComponentBounds>: Hashable, Sendable, Codable {
    private var storage: Double

    public var wrappedValue: Double {
        get { storage }
        set { storage = newValue.clamped(to: B.bounds) }
    }

    public init(wrappedValue: Double) {
        storage = wrappedValue.clamped(to: B.bounds)
    }

    /// The range being enforced, for when you want it via `$property`.
    public var projectedValue: ClosedRange<Double> { B.bounds }

    public init(from decoder: any Decoder) throws {
        self.init(wrappedValue: try decoder.singleValueContainer().decode(Double.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(storage)
    }
}
