import Color
import Testing

@Suite("Gamut mapping")
struct GamutMappingTests {
    let vivid = OKLCH(lightness: 0.7, chroma: 0.4, hue: .degrees(140), alpha: 0.5)

    @Test("Maps into the gamut, keeping lightness and alpha")
    func maps() {
        #expect(!vivid.isInGamut(of: SRGB.self))
        #expect(!vivid.isInGamut(of: DisplayP3.self))

        let mapped = vivid.gamutMapped(to: SRGB.self)
        #expect(mapped.isInGamut)
        #expect(mapped.alpha == 0.5)
        #expect(abs(mapped.converted(to: OKLCH.self).lightness - 0.7) < 0.02)
        #expect(vivid.gamutMapped(to: DisplayP3.self).isInGamut)
    }

    @Test("Leaves displayable colors alone")
    func inGamut() {
        #expect(SRGB.blue.gamutMapped(to: SRGB.self) == .blue)
    }

    @Test("P3 red is outside sRGB")
    func wideGamut() {
        let red = DisplayP3(red: 1, green: 0, blue: 0)
        #expect(red.isInGamut(of: DisplayP3.self))
        #expect(!red.isInGamut(of: SRGB.self))
    }
}

@Suite("Mixing")
struct MixingTests {
    @Test("Amount is limited to 0...1")
    func amount() {
        #expect(SRGB.red.mixed(with: .blue, amount: -1) == .red)
        #expect(SRGB.red.mixed(with: .blue, amount: 2) == .blue)
        #expect(SRGB.black.mixed(with: .white, amount: 0.5) == .gray)
    }

    @Test("Hue follows the arc")
    func arc() {
        let a = OKLCH(lightness: 0.7, chroma: 0.1, hue: .degrees(350))
        let b = OKLCH(lightness: 0.7, chroma: 0.1, hue: .degrees(30))
        #expect(abs(a.mixed(with: b, amount: 0.5).hue.degrees - 10) < 1e-9)
        #expect(abs(a.mixed(with: b, amount: 0.5, along: .longer).hue.degrees - 190) < 1e-9)
    }

    @Test("Grays take the other color's hue")
    func grays() {
        #expect(OKLCH.white.mixed(with: .blue, amount: 0.5).hue == OKLCH.blue.hue)
    }
}

@Suite("Comparison")
struct ComparisonTests {
    @Test("Contrast and difference")
    func values() {
        #expect(abs(SRGB.black.contrastRatio(to: SRGB.white) - 21) < 1e-9)
        #expect(abs(SRGB.black.difference(to: SRGB.white) - 1) < 1e-4)
        #expect(SRGB.red.difference(to: SRGB.red) == 0)
    }
}

@Suite("Hex")
struct HexTests {
    @Test("Parses and prints", arguments: [
        ("#3B82F6", "#3B82F6"), ("abc", "#AABBCC"), (" #1234\n", "#11223344"), ("11223344", "#11223344"),
    ])
    func valid(input: String, output: String) {
        #expect(SRGB(hex: input)?.hexString == output)
    }

    @Test("Rejects malformed strings", arguments: ["", "#", "12345", "#GGGGGG", "+1234567", "##123"])
    func invalid(input: String) {
        #expect(SRGB(hex: input) == nil)
    }
}
