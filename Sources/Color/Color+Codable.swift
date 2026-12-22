/// `Color` encodes as `{ "colorSpace": <tag>, "components": { … }, "alpha": <n> }`.
///
/// `colorSpace` is the space's ``ColorRepresentation/spaceIdentifier``,
/// `components` holds only that space's color coordinates (so the shape matches
/// the space), and `alpha` is a top-level sibling because opacity is
/// space-independent. Example:
/// `{"colorSpace":"oklch","components":{"lightness":0.7,"chroma":0.15,"hue":250},"alpha":1}`.
///
/// The whole form is derived from the representation, so a space you conformed
/// yourself encodes with full fidelity under its own tag rather than being
/// silently downgraded. Reading one back needs the type registered, since a tag
/// cannot be turned into a type on its own:
///
/// ```swift
/// let decoder = JSONDecoder()
/// decoder.userInfo[.colorSpaces] = Color.SpaceRegistry().registering(LMS.self)
/// ```
///
/// The eight built-in spaces are always registered, so the common case needs no
/// setup. An unregistered tag throws ``ColorCodingError/unknownColorSpace(_:)``
/// rather than decoding to something subtly wrong.
extension Color: Codable {
    private enum CodingKeys: String, CodingKey {
        case colorSpace, components, alpha
    }

    /// A string-keyed `CodingKey` for the variable `components` object.
    private struct ComponentKey: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init(_ stringValue: String) { self.stringValue = stringValue }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    public func encode(to encoder: any Encoder) throws {
        let representation = storage.representation
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(representation.spaceIdentifier, forKey: .colorSpace)
        var components = container.nestedContainer(keyedBy: ComponentKey.self, forKey: .components)
        for (name, value) in zip(representation.coordinateNames, representation.coordinates) {
            try components.encode(value, forKey: ComponentKey(name))
        }
        try container.encode(representation.alpha, forKey: .alpha)
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let tag = try container.decode(String.self, forKey: .colorSpace)
        let alpha = try container.decodeIfPresent(Double.self, forKey: .alpha) ?? 1

        let registry = decoder.userInfo[.colorSpaces] as? SpaceRegistry ?? SpaceRegistry()
        guard let entry = registry.entry(for: tag) else {
            throw ColorCodingError.unknownColorSpace(tag)
        }

        let components = try container.nestedContainer(keyedBy: ComponentKey.self, forKey: .components)
        var coordinates: [Double] = []
        coordinates.reserveCapacity(entry.coordinateNames.count)
        for name in entry.coordinateNames {
            coordinates.append(try components.decode(Double.self, forKey: ComponentKey(name)))
        }
        self = try entry.make(coordinates, alpha)
    }
}

public extension Color {
    /// The color spaces ``Color``'s decoder knows how to rebuild.
    ///
    /// The eight built-in spaces are always present. Add your own conformances
    /// so they can be read back, and hand the registry to the decoder through
    /// `userInfo[.colorSpaces]`.
    struct SpaceRegistry: Sendable {
        struct Entry: Sendable {
            let coordinateNames: [String]
            let make: @Sendable ([Double], Double) throws -> Color
        }

        private var entries: [String: Entry]

        /// A registry holding just the built-in spaces.
        public init() {
            entries = Self.builtIn
        }

        /// Teach the registry a space you conformed yourself.
        public mutating func register<Space: ColorRepresentation>(_ type: Space.Type) {
            entries[Space.spaceIdentifier] = Self.entry(for: Space.self)
        }

        /// A copy that also knows `type`, so registries can be built inline.
        public func registering<Space: ColorRepresentation>(_ type: Space.Type) -> SpaceRegistry {
            var copy = self
            copy.register(Space.self)
            return copy
        }

        /// The identifiers this registry recognizes.
        public var identifiers: Set<String> { Set(entries.keys) }

        func entry(for identifier: String) -> Entry? { entries[identifier] }

        private static func entry<Space: ColorRepresentation>(for type: Space.Type) -> Entry {
            Entry(coordinateNames: Space.coordinateNames) { coordinates, alpha in
                Color(try Space(coordinates: coordinates, alpha: alpha))
            }
        }

        private static let builtIn: [String: Entry] = {
            var result: [String: Entry] = [:]
            func add<Space: ColorRepresentation>(_ type: Space.Type) {
                result[Space.spaceIdentifier] = entry(for: Space.self)
            }
            add(SRGB.self)
            add(LinearSRGB.self)
            add(DisplayP3.self)
            add(HSL.self)
            add(HSV.self)
            add(OKLab.self)
            add(OKLCH.self)
            add(XYZ.self)
            // Accepted as an alias so JSON written before the tag gained its
            // CSS-style `-d65` suffix still reads back.
            result["xyz"] = entry(for: XYZ.self)
            return result
        }()
    }
}

public extension CodingUserInfoKey {
    /// Supplies the ``Color/SpaceRegistry`` a decoder should use for ``Color``.
    static let colorSpaces = CodingUserInfoKey(rawValue: "swift-color.colorSpaces")!
}
