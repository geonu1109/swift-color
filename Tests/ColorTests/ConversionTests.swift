import Color
import Testing

private let samples = [
    SRGB.red, .green, .blue, .yellow, .white, .gray, .black,
    SRGB(red: 0.2, green: 0.5, blue: 0.9, alpha: 0.4),
    SRGB(red: 1.2, green: -0.1, blue: 0.5),
]

func expectClose(_ a: SRGB, _ b: SRGB, sourceLocation: SourceLocation = #_sourceLocation) {
    let close = zip([a.red, a.green, a.blue, a.alpha], [b.red, b.green, b.blue, b.alpha])
        .allSatisfy { abs($0 - $1) < 1e-6 }
    #expect(close, "\(a) != \(b)", sourceLocation: sourceLocation)
}

@Suite("Conversion")
struct ConversionTests {
    @Test("Every space round-trips", arguments: samples)
    func roundTrip(color: SRGB) {
        func check<Space: ColorProtocol>(_: Space.Type) {
            expectClose(Space(xyz: color.xyz).converted(), color)
        }
        check(XYZ.self)
        check(LinearSRGB.self)
        check(DisplayP3.self)
        check(HSL.self)
        check(HSV.self)
        check(OKLab.self)
        check(OKLCH.self)
    }

    @Test("sRGB red matches published values")
    func referenceValues() {
        let xyz = SRGB.red.xyz
        #expect(abs(xyz.x - 0.41239) < 1e-5)
        #expect(abs(xyz.y - 0.21264) < 1e-5)
        #expect(abs(xyz.z - 0.01933) < 1e-5)

        let oklch = SRGB.red.converted(to: OKLCH.self)
        #expect(abs(oklch.lightness - 0.62796) < 1e-4)
        #expect(abs(oklch.chroma - 0.25768) < 1e-4)
        #expect(abs(oklch.hue.degrees - 29.234) < 1e-2)

        let p3 = SRGB.red.converted(to: DisplayP3.self)
        #expect(abs(p3.red - 0.91749) < 1e-4)
        #expect(abs(p3.green - 0.20029) < 1e-4)
        #expect(abs(p3.blue - 0.13856) < 1e-4)
    }

    @Test("Grays have no hue")
    func grays() {
        #expect(SRGB.gray.converted(to: OKLCH.self).hue.degrees == 0)
        #expect(SRGB.gray.converted(to: HSL.self).saturation == 0)
    }
}

@Suite("Components")
struct ComponentTests {
    @Test("Alpha, chroma and hue stay in range")
    func ranges() {
        var color = OKLCH(lightness: 0.5, chroma: -1, hue: .degrees(370), alpha: 2)
        #expect(color.chroma == 0)
        #expect(color.alpha == 1)
        #expect(color.hue.degrees == 10)

        color.chroma = -1
        color.alpha = .nan
        color.hue += .degrees(360)
        #expect(color.chroma == 0)
        #expect(color.alpha == 0)
        #expect(color.hue.degrees == 10)
    }

    @Test("Out-of-gamut components are kept")
    func unclamped() {
        #expect(SRGB(red: 1.5, green: -0.5, blue: 0).red == 1.5)
    }
}
