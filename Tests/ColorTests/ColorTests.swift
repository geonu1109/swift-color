import Testing
import Foundation
@testable import Color

private func isClose(_ lhs: Double, _ rhs: Double, tolerance: Double = 0.001) -> Bool {
    abs(lhs - rhs) <= tolerance
}

private func isClose(_ lhs: Angle, _ rhs: Angle, tolerance: Double = 0.001) -> Bool {
    abs(lhs.signedDistance(to: rhs).degrees) <= tolerance
}

/// A minimal user-defined space (a single gray value), used to check that a
/// space conformed outside the library is treated exactly like a built-in one.
private struct GraySpace: ColorRepresentation {
    var value: Double
    @Clamped<UnitInterval> var alpha: Double = 1

    static let spaceIdentifier = "gray"
    static let coordinateNames = ["value"]
    static let coordinateBounds: [ClosedRange<Double>?] = [0...1]

    var coordinates: [Double] { [value] }

    init(value: Double, alpha: Double = 1) {
        self.value = value
        self.alpha = alpha
    }

    init(coordinates: [Double], alpha: Double) throws {
        let c = try requireCoordinates(coordinates, for: Self.self)
        self.init(value: c[0], alpha: alpha)
    }

    func toXYZ() -> XYZ { SRGB(red: value, green: value, blue: value, alpha: alpha).toXYZ() }

    static func fromXYZ(_ xyz: XYZ) -> GraySpace {
        let s = SRGB.fromXYZ(xyz)
        return GraySpace(value: (s.red + s.green + s.blue) / 3, alpha: xyz.alpha)
    }
}

private extension ColorSpace {
    static let gray = ColorSpace("gray")
}

@Suite("Authored space is preserved")
struct StorageTests {
    @Test("Reading back the stored space is exact (no round-trip drift)")
    func exactSameSpace() {
        let srgb = SRGB(red: 0.2, green: 0.5, blue: 0.9, alpha: 0.8)
        let color = Color(srgb)
        // Same space → returns the stored value verbatim.
        #expect(color.srgb == srgb)

        let p3 = DisplayP3(red: 1, green: 0, blue: 0)
        #expect(Color(p3).displayP3 == p3)
    }

    @Test("alpha is editable without disturbing the color")
    func alpha() {
        let color = Color(OKLCH(lightness: 0.7, chroma: 0.1, hue: .degrees(200))).alpha(0.3)
        #expect(isClose(color.alpha, 0.3))
        #expect(isClose(color.oklch.lightness, 0.7))
    }

    @Test("space reports the color space the value is stored in")
    func authoredSpace() {
        #expect(Color(SRGB.red).space == .sRGB)
        #expect(Color(hex: "#3B82F6")!.space == .sRGB)
        #expect(Color(OKLCH(lightness: 0.7, chroma: 0.1, hue: .degrees(200))).space == .oklch)
        #expect(Color(DisplayP3(red: 1, green: 0, blue: 0)).space == .displayP3)
        // A space conformed outside the library keeps its own identity.
        #expect(Color(GraySpace(value: 0.4)).space == .gray)
    }

    @Test("representation(as:) answers which space a value came in as")
    func storedRepresentation() {
        let authored = OKLCH(lightness: 0.7, chroma: 0.1, hue: .degrees(200))
        let color = Color(authored)
        #expect(color.representation(as: OKLCH.self) == authored)
        // converted(to:) always converts, so only this can tell you the answer.
        #expect(color.representation(as: SRGB.self) == nil)
        #expect(Color(GraySpace(value: 0.4)).representation(as: GraySpace.self)?.value == 0.4)
    }
}

@Suite("Cross-space conversions")
struct ConversionTests {
    @Test("sRGB ↔ any space round-trips")
    func roundTrips() {
        let color = Color(red: 0.3, green: 0.6, blue: 0.85)
        for restored in [
            Color(color.oklch), Color(color.oklab), Color(color.hsl),
            Color(color.hsb), Color(color.displayP3), Color(color.xyz),
            Color(color.linearSRGB),
        ] {
            let rgb = restored.srgb
            #expect(isClose(rgb.red, 0.3))
            #expect(isClose(rgb.green, 0.6))
            #expect(isClose(rgb.blue, 0.85))
        }
    }

    @Test("sRGB red matches OKLCH reference (Ottosson)")
    func referenceOKLCH() {
        let oklch = Color(SRGB.red).oklch
        #expect(isClose(oklch.lightness, 0.6279, tolerance: 0.002))
        #expect(isClose(oklch.chroma, 0.2577, tolerance: 0.002))
        #expect(isClose(oklch.hue, .degrees(29.23), tolerance: 0.5))
    }

    @Test("sRGB red matches XYZ (D65) reference")
    func referenceXYZ() {
        let xyz = Color(SRGB.red).xyz
        #expect(isClose(xyz.x, 0.4124, tolerance: 0.001))
        #expect(isClose(xyz.y, 0.2126, tolerance: 0.001))
        #expect(isClose(xyz.z, 0.0193, tolerance: 0.001))
    }

    @Test("Primary hues map to expected HSL/HSB")
    func hslHsb() {
        #expect(isClose(Color(SRGB.red).hsl.hue, .zero, tolerance: 0.01))
        #expect(isClose(Color(SRGB.red).hsl.saturation, 1))
        #expect(isClose(Color(SRGB.red).hsl.lightness, 0.5))
        #expect(isClose(Color(SRGB.green).hsb.hue, .degrees(120), tolerance: 0.01))
        #expect(isClose(Color(SRGB.blue).hsb.brightness, 1))
    }

    @Test("sRGB red is a less saturated red in Display P3")
    func sRGBtoP3() {
        // sRGB's gamut is inside P3, so pure sRGB red sits within P3.
        let p3 = Color(SRGB.red).displayP3
        #expect(isClose(p3.red, 0.9175, tolerance: 0.01))
        #expect(isClose(p3.green, 0.2003, tolerance: 0.01))
        #expect(isClose(p3.blue, 0.1387, tolerance: 0.01))
    }

    @Test("Custom ColorRepresentation conformance interoperates")
    func customSpace() {
        // Any representation conforming to ColorRepresentation converts via XYZ for free.
        let viaProtocol: OKLCH = SRGB(red: 1, green: 0, blue: 0).converted(to: OKLCH.self)
        #expect(isClose(viaProtocol.hue, .degrees(29.23), tolerance: 0.5))
    }

    @Test("Custom representation is stored as-is, read back exactly, and Hashable")
    func customStorage() {
        let gray = GraySpace(value: 0.4, alpha: 0.8)
        let color = Color(gray)

        #expect(color.converted(to: GraySpace.self) == gray)

        // Hashable: equal customs compare equal, different ones don't.
        #expect(Color(GraySpace(value: 0.4, alpha: 0.8)) == color)
        #expect(Color(GraySpace(value: 0.5, alpha: 0.8)) != color)
    }
}

@Suite("Hue is cyclic, so equal directions are equal values")
struct HueTests {
    @Test("Two spellings of the same hue are the same colour")
    func normalization() {
        let wrapped = OKLCH(lightness: 0.7, chroma: 0.1, hue: .degrees(400))
        let plain = OKLCH(lightness: 0.7, chroma: 0.1, hue: .degrees(40))
        #expect(wrapped.hue.degrees == 40)
        #expect(wrapped == plain)
        #expect(Color(wrapped) == Color(plain))
        #expect(Color(wrapped).hashValue == Color(plain).hashValue)
        #expect(Color(wrapped).hexString == Color(plain).hexString)
    }

    @Test("Negative hues wrap too, in every cylindrical space")
    func negativeHues() {
        #expect(HSL(hue: .degrees(-30), saturation: 0.5, lightness: 0.5).hue.degrees == 330)
        #expect(HSV(hue: .degrees(-30), saturation: 0.5, value: 0.5).hue.degrees == 330)
        #expect(OKLCH(lightness: 0.5, chroma: 0.1, hue: .degrees(-30)).hue.degrees == 330)
    }

    @Test("Assignment normalizes as well as initialization")
    func assignment() {
        var value = OKLCH(lightness: 0.5, chroma: 0.1, hue: .zero)
        value.hue = .degrees(725)
        #expect(value.hue.degrees == 5)
    }
}

@Suite("Component ranges")
struct BoundsTests {
    @Test("alpha is clamped the same way whichever path sets it")
    func alphaIsAlwaysClamped() {
        // Constructing directly and going through the modifier now agree.
        #expect(Color(SRGB(red: 0, green: 0, blue: 0, alpha: 2)).alpha == 1)
        #expect(Color(SRGB.black).alpha(2).alpha == 1)
        #expect(Color(SRGB(red: 0, green: 0, blue: 0, alpha: -1)).alpha == 0)
        #expect(Color(SRGB.black).alpha(-1).alpha == 0)
        #expect(Color(OKLCH(lightness: 0.5, chroma: 0.1, hue: .zero, alpha: 5)).alpha == 1)
    }

    @Test("Negative chroma is held at zero, since it has no meaning")
    func chromaFloor() {
        #expect(OKLCH(lightness: 0.5, chroma: -0.3, hue: .degrees(90)).chroma == 0)
        #expect(Color(SRGB.red).chroma(-1).oklch.chroma == 0)
    }

    @Test("Out-of-gamut components are preserved, because that is the whole point")
    func componentsArePreserved() {
        let wide = LinearSRGB(red: 1.8, green: -0.3, blue: 0.2)
        #expect(wide.red == 1.8)
        #expect(wide.green == -0.3)
        #expect(Color(wide).linearSRGB.red == 1.8)
        #expect(!wide.isWithinBounds())
        #expect(wide.clampedToBounds().red == 1)
        #expect(wide.clampedToBounds().green == 0)
    }
}

@Suite("Gamut")
struct GamutTests {
    @Test("Wide-gamut colors are detected and perceptually mapped")
    func gamutMapping() {
        // A saturated P3 green outside sRGB.
        let wide = Color(DisplayP3(red: 0, green: 1, blue: 0))
        #expect(!wide.isInSRGBGamut)

        let mapped = wide.gamutMappedToSRGB()
        #expect(mapped.isInSRGBGamut)
        // Hue is preserved far better than a hard clip.
        #expect(isClose(mapped.oklch.hue, wide.oklch.hue, tolerance: 5))
    }

    @Test("In-gamut colors are unchanged by mapping")
    func inGamutUnchanged() {
        #expect(Color(SRGB.red).isInSRGBGamut)
        #expect(isClose(Color(SRGB.red).gamutMappedToSRGB().srgb.red, 1))
    }

    @Test("Gamut questions can be asked of any space, not just sRGB")
    func perSpaceGamut() {
        let p3Green = Color(DisplayP3(red: 0, green: 1, blue: 0))
        #expect(!p3Green.isInGamut(of: SRGB.self))
        #expect(p3Green.isInGamut(of: DisplayP3.self))

        // Something outside P3 as well, mapped into P3 rather than into sRGB.
        let veryWide = Color(OKLCH(lightness: 0.85, chroma: 0.4, hue: .degrees(145)))
        #expect(!veryWide.isInGamut(of: DisplayP3.self))
        let mapped = veryWide.gamutMapped(to: DisplayP3.self)
        #expect(mapped.isInGamut(of: DisplayP3.self))
        // Mapping into P3 keeps more chroma than mapping into the smaller sRGB gamut.
        #expect(mapped.oklch.chroma > veryWide.gamutMapped(to: SRGB.self).oklch.chroma)

        // A user-defined space works the same way.
        #expect(Color(SRGB.gray).isInGamut(of: GraySpace.self))
    }

    @Test("Unbounded spaces contain everything")
    func unboundedSpaces() {
        let extreme = Color(XYZ(x: 5, y: -2, z: 3))
        #expect(extreme.isInGamut(of: XYZ.self))
    }

    @Test("hexString never traps and round-trips in-gamut colors")
    func hex() {
        #expect(Color(hex: "#3B82F6")?.hexString == "#3B82F6")
        #expect(Color(hex: "#FFF")?.hexString == "#FFFFFF")
        // Out of gamut → valid clamped hex, no crash.
        let wide = Color(OKLCH(lightness: 0.9, chroma: 0.4, hue: .degrees(145)))
        #expect(wide.hexString.count == 7)
    }
}

@Suite("Codable & bridging")
struct CodableBridgingTests {
    @Test("Codable preserves the authored space losslessly")
    func codable() throws {
        for original in [
            Color(OKLCH(lightness: 0.7, chroma: 0.18, hue: .degrees(264), alpha: 0.5)),
            Color(DisplayP3(red: 1, green: 0.2, blue: 0.1)),
            Color(red: 0.3, green: 0.6, blue: 0.9),
            Color(HSL(hue: .degrees(210), saturation: 0.8, lightness: 0.4)),
            Color(XYZ(x: 0.4, y: 0.2, z: 0.1)),
        ] {
            let data = try JSONEncoder().encode(original)
            let decoded = try JSONDecoder().decode(Color.self, from: data)
            #expect(decoded == original)
        }
    }

    @Test("Codable JSON shape: colorSpace tag, nested components, top-level alpha")
    func codableShape() throws {
        let enc = JSONEncoder(); enc.outputFormatting = [.sortedKeys]
        let json = String(decoding: try enc.encode(Color(DisplayP3(red: 1, green: 0, blue: 0, alpha: 0.5))), as: UTF8.self)
        #expect(json == #"{"alpha":0.5,"colorSpace":"display-p3","components":{"blue":0,"green":0,"red":1}}"#)
    }

    @Test("A hue encodes as a bare number of degrees")
    func hueShape() throws {
        let enc = JSONEncoder(); enc.outputFormatting = [.sortedKeys]
        let json = String(decoding: try enc.encode(Color(OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(250)))), as: UTF8.self)
        #expect(json == #"{"alpha":1,"colorSpace":"oklch","components":{"chroma":0.15,"hue":250,"lightness":0.7}}"#)
    }

    @Test("A registered custom space round-trips with full fidelity")
    func customSpaceCodable() throws {
        let original = Color(GraySpace(value: 0.4, alpha: 0.8))
        let data = try JSONEncoder().encode(original)

        // It encodes under its own tag rather than being downgraded to XYZ.
        let text = String(decoding: data, as: UTF8.self)
        #expect(text.contains(#""colorSpace":"gray""#))
        #expect(text.contains(#""value":0.4"#))

        let decoder = JSONDecoder()
        decoder.userInfo[.colorSpaces] = Color.SpaceRegistry().registering(GraySpace.self)
        let decoded = try decoder.decode(Color.self, from: data)
        #expect(decoded == original)
        #expect(decoded.space == .gray)
    }

    @Test("An unregistered space fails loudly instead of decoding to something else")
    func unregisteredSpace() throws {
        let data = try JSONEncoder().encode(Color(GraySpace(value: 0.4)))
        #expect(throws: ColorCodingError.unknownColorSpace("gray")) {
            try JSONDecoder().decode(Color.self, from: data)
        }
    }

    @Test("The pre-suffix `xyz` tag still decodes")
    func xyzTagAlias() throws {
        let json = #"{"colorSpace":"xyz","components":{"x":0.4,"y":0.2,"z":0.1},"alpha":1}"#
        let decoded = try JSONDecoder().decode(Color.self, from: Data(json.utf8))
        #expect(decoded.space == .xyz)
        #expect(isClose(decoded.xyz.x, 0.4))
    }

    @Test("Wrong coordinate counts are reported, not trusted")
    func coordinateCountMismatch() {
        #expect(throws: ColorCodingError.coordinateCountMismatch(space: "srgb", expected: 3, actual: 2)) {
            try SRGB(coordinates: [1, 0], alpha: 1)
        }
    }

    @Test("description is CSS-like and derived from the space itself")
    func descriptions() {
        #expect(Color(SRGB.red).description == "srgb(1 0 0 / 1)")
        #expect(Color(OKLCH(lightness: 0.7, chroma: 0.15, hue: .degrees(250))).description == "oklch(0.7 0.15 250 / 1)")
        #expect(Color(XYZ(x: 0.4, y: 0.2, z: 0.1)).description == "xyz-d65(0.4 0.2 0.1 / 1)")
        // A user-defined space prints in the same form, under its own name.
        #expect(Color(GraySpace(value: 0.4, alpha: 0.5)).description == "gray(0.4 / 0.5)")
    }

    #if canImport(AppKit) && !targetEnvironment(macCatalyst)
    @Test("NSColor bridge round-trips within sRGB")
    func nsColorBridge() {
        let color = Color(hex: "#3B82F6")!
        #expect(Color(color.nsColor).hexString == "#3B82F6")
    }
    #endif
}

@Suite("Modifiers & palette")
struct ModifierPaletteTests {
    @Test("lightness/chroma/hue set absolute OKLCH values; only the targeted channel changes")
    func absoluteSetters() {
        let base = Color(OKLCH(lightness: 0.5, chroma: 0.1, hue: .degrees(30)))
        #expect(isClose(base.lightness(0.8).oklch.lightness, 0.8))
        #expect(isClose(base.chroma(0.2).oklch.chroma, 0.2))
        #expect(isClose(base.hue(.degrees(200)).oklch.hue, .degrees(200), tolerance: 0.01))
        #expect(isClose(base.lightness(5).oklch.lightness, 1))            // clamps to 0...1
        #expect(isClose(base.lightness(0.8).oklch.hue, .degrees(30), tolerance: 0.01)) // hue untouched
    }

    @Test("alpha modifier and property agree")
    func alphaModifier() {
        #expect(isClose(Color(SRGB.red).alpha(0.4).alpha, 0.4))
    }

    @Test("grayscale removes chroma; complementary rotates hue 180°")
    func grayscaleAndComplementary() {
        #expect(isClose(Color(SRGB.red).grayscale().oklch.chroma, 0, tolerance: 0.0001))
        let base = Color(OKLCH(lightness: 0.6, chroma: 0.2, hue: .degrees(40)))
        #expect(isClose(base.complementary.oklch.hue, .degrees(220), tolerance: 0.01))
    }

    @Test("Rotating past 360° wraps rather than accumulating")
    func hueRotation() {
        let base = Color(OKLCH(lightness: 0.6, chroma: 0.2, hue: .degrees(350)))
        #expect(isClose(base.rotatedHue(by: .degrees(20)).oklch.hue, .degrees(10), tolerance: 0.01))
        #expect(isClose(base.rotatedHue(by: .degrees(-20)).oklch.hue, .degrees(330), tolerance: 0.01))
    }

    @Test("Named sRGB palette on the SRGB type")
    func srgbPalette() {
        #expect(Color(SRGB.red).hexString == "#FF0000")
        #expect(Color(SRGB.cyan).hexString == "#00FFFF")
        #expect(Color(SRGB.gray).hexString == "#808080")
        // grays form a light → dark lightness ramp
        #expect(Color(SRGB.lightGray).oklch.lightness > Color(SRGB.gray).oklch.lightness)
        #expect(Color(SRGB.gray).oklch.lightness > Color(SRGB.darkGray).oklch.lightness)
        #expect(isClose(Color(SRGB.clear).alpha, 0))
    }

    @Test("OKLCH palette: chromatic hues at shared L/C, achromatic at zero chroma")
    func oklchPalette() {
        for preset in [OKLCH.red, .yellow, .green, .cyan, .blue, .magenta] {
            #expect(isClose(preset.lightness, 0.7))
            #expect(isClose(preset.chroma, 0.15))
        }
        #expect(OKLCH.red.hue != OKLCH.blue.hue)
        #expect(isClose(Color(OKLCH.blue).oklch.chroma, 0.15)) // usable as a Color

        // Achromatic presets: zero chroma on a light → dark ramp.
        for achromatic in [OKLCH.white, .lightGray, .gray, .darkGray, .black] {
            #expect(isClose(achromatic.chroma, 0))
        }
        #expect(OKLCH.white.lightness > OKLCH.gray.lightness)
        #expect(OKLCH.gray.lightness > OKLCH.black.lightness)
    }
}

@Suite("Mixing")
struct MixingTests {
    @Test("Mixing blends perceptually and takes the short hue arc by default")
    func mixing() {
        let mid = Color(OKLCH.black).mixed(with: Color(OKLCH.white), amount: 0.5, in: OKLab.self)
        #expect(isClose(mid.oklab.lightness, 0.5, tolerance: 0.01))

        let a = Color(OKLCH(lightness: 0.6, chroma: 0.2, hue: .degrees(350)))
        let b = Color(OKLCH(lightness: 0.6, chroma: 0.2, hue: .degrees(10)))
        #expect(isClose(a.mixed(with: b, amount: 0.5).oklch.hue, .zero, tolerance: 0.5))
    }

    @Test("The long arc is reachable, as CSS Color 4 requires")
    func longArc() {
        let a = Color(OKLCH(lightness: 0.6, chroma: 0.2, hue: .degrees(350)))
        let b = Color(OKLCH(lightness: 0.6, chroma: 0.2, hue: .degrees(10)))
        #expect(isClose(a.mixed(with: b, amount: 0.5, along: .longer).oklch.hue, .degrees(180), tolerance: 0.5))
    }

    @Test("Any space can be the interpolation space, including a user-defined one")
    func spaceIsAType() {
        let a = Color(SRGB.black)
        let b = Color(SRGB.white)
        for mixed in [
            a.mixed(with: b, amount: 0.5, in: SRGB.self),
            a.mixed(with: b, amount: 0.5, in: LinearSRGB.self),
            a.mixed(with: b, amount: 0.5, in: DisplayP3.self),
            a.mixed(with: b, amount: 0.5, in: HSL.self),
            a.mixed(with: b, amount: 0.5, in: HSV.self),
            a.mixed(with: b, amount: 0.5, in: XYZ.self),
            a.mixed(with: b, amount: 0.5, in: GraySpace.self),
        ] {
            let luminance = mixed.relativeLuminance
            #expect(luminance > 0 && luminance < 1)
        }
    }

    @Test("Endpoints and clamping")
    func endpoints() {
        let a = Color(SRGB.red)
        let b = Color(SRGB.blue)
        #expect(a.mixed(with: b, amount: 0).hexString == a.hexString)
        #expect(a.mixed(with: b, amount: 1).hexString == b.hexString)
        #expect(a.mixed(with: b, amount: -5).hexString == a.hexString)
        #expect(a.mixed(with: b, amount: 5).hexString == b.hexString)
    }
}

@Suite("Metrics & edge-case robustness")
struct MetricsTests {
    @Test("Achromatic colors have hue 0, not float noise")
    func achromaticHue() {
        #expect(isClose(Color(SRGB.white).oklch.hue, .zero))
        #expect(isClose(Color(SRGB.gray).oklch.hue, .zero))
        #expect(isClose(Color(SRGB.black).oklch.hue, .zero))
    }

    @Test("WCAG luminance and contrast ratio")
    func contrast() {
        #expect(isClose(Color(SRGB.black).contrastRatio(to: Color(SRGB.white)), 21, tolerance: 0.05))
        #expect(isClose(Color(SRGB.white).contrastRatio(to: Color(SRGB.white)), 1))
        #expect(Color(SRGB.white).relativeLuminance > Color(SRGB.black).relativeLuminance)
    }

    @Test("Perceptual difference (ΔEOK)")
    func difference() {
        #expect(isClose(Color(SRGB.red).difference(to: Color(SRGB.red)), 0))
        #expect(Color(SRGB.red).difference(to: Color(SRGB.green)) > 0.2)
    }

    @Test("NaN and infinity never trap")
    func nonFinite() {
        // A NaN alpha is a bug upstream, so it folds to fully transparent
        // rather than fully opaque, and the hex string then carries the alpha.
        #expect(Color(SRGB(red: 0, green: 0, blue: 0, alpha: .nan)).alpha == 0)
        #expect(Color(SRGB(red: .nan, green: .infinity, blue: -.infinity, alpha: .nan)).hexString.count == 9)

        // Non-finite colour coordinates still produce a valid opaque hex string.
        #expect(Color(SRGB(red: .nan, green: .infinity, blue: -.infinity)).hexString.count == 7)
        #expect(Color(OKLCH(lightness: .nan, chroma: .nan, hue: .degrees(.nan))).hexString.count == 7)
        #expect(Color(XYZ(x: .infinity, y: .nan, z: -.infinity)).hexString.count == 7)
    }

    @Test("A 3×3 colour matrix agrees with its stored inverse")
    func matrixInverses() {
        for map in [LinearSRGB.xyz, DisplayP3.xyz, OKLab.lms, OKLab.lab] {
            let product = map.matrix * map.inverse
            let identity = Matrix3x3.identity
            for (row, expected) in [
                (product.row0, identity.row0), (product.row1, identity.row1), (product.row2, identity.row2),
            ] {
                #expect(isClose(row.x, expected.x, tolerance: 1e-6))
                #expect(isClose(row.y, expected.y, tolerance: 1e-6))
                #expect(isClose(row.z, expected.z, tolerance: 1e-6))
            }
        }
    }
}
