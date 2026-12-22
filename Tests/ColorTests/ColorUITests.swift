#if canImport(CoreGraphics)
import Color
import ColorUI
import CoreGraphics
import Testing

@Suite("UI colors")
struct ColorUITests {
    @Test("CGColor is Display P3")
    func cgColor() {
        let color = DisplayP3(red: 1, green: 0.5, blue: 0, alpha: 0.5).cgColor
        #expect(color.colorSpace?.name == CGColorSpace.displayP3)
        #expect(color.components == [1, 0.5, 0, 0.5])
    }
}
#endif

#if canImport(AppKit) && !targetEnvironment(macCatalyst)
import AppKit

extension ColorUITests {
    @Test("NSColor round-trips")
    func nsColor() throws {
        let color = SRGB(red: 0.2, green: 0.5, blue: 0.9, alpha: 0.4)
        let result = try #require(SRGB(NSColor(color)))
        #expect(result.difference(to: color) < 1e-3)
        #expect(abs(result.alpha - 0.4) < 1e-6)
    }
}
#endif
