import Color
import Testing

@Suite("Color temperature")
struct TemperatureTests {
    @Test("Matches published black body chromaticities", arguments: [
        (2000, 0.5267, 0.4133), (2856, 0.4476, 0.4074), (4000, 0.3805, 0.3768), (6500, 0.3135, 0.3237),
        (10000, 0.2807, 0.2884),
    ])
    func blackBody(kelvin: Double, x: Double, y: Double) {
        let white = XYZ(temperature: kelvin)
        let sum = white.x + white.y + white.z
        #expect(abs(white.x / sum - x) < 1e-3)
        #expect(abs(white.y / sum - y) < 1e-3)
        #expect(white.y == 1)
    }

    @Test("Temperature is limited to the supported range")
    func range() {
        #expect(XYZ(temperature: 0) == XYZ(temperature: 1667))
        #expect(XYZ(temperature: 1e6) == XYZ(temperature: 25000))
    }

    @Test("Maps one white to the other")
    func white() {
        let adapted = XYZ(temperature: 6500).adapted(from: 6500, to: 3000)
        #expect(adapted.difference(to: XYZ(temperature: 3000)) < 1e-9)
    }

    @Test("Lower is warmer, higher is cooler")
    func direction() {
        let warm = SRGB.gray.adapted(from: 6500, to: 4000)
        let cool = SRGB.gray.adapted(from: 6500, to: 10000)
        #expect(warm.red > warm.blue)
        #expect(cool.blue > cool.red)
    }

    @Test("Undoes itself and keeps alpha")
    func reversible() {
        let color = SRGB(red: 0.2, green: 0.5, blue: 0.9, alpha: 0.4)
        expectClose(color.adapted(from: 6500, to: 3000).adapted(from: 3000, to: 6500), color)
        #expect(color.adapted(from: 5000, to: 5000) == color)
    }
}
