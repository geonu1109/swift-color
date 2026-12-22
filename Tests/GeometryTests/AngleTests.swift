import Testing
import Foundation
@testable import Geometry

private func isClose(_ lhs: Double, _ rhs: Double, tolerance: Double = 1e-9) -> Bool {
    abs(lhs - rhs) <= tolerance
}

@Suite("Angle stores what you give it")
struct AngleStorageTests {
    @Test("Degrees round-trip exactly, so Hashable and JSON stay well behaved")
    func exactDegrees() {
        #expect(Angle.degrees(264).degrees == 264)
        #expect(Angle.degrees(400).normalized.degrees == 40)
        #expect(Angle.degrees(-30).normalized.degrees == 330)
    }

    @Test("An accumulated rotation is not folded away")
    func rotationIsPreserved() {
        // A direction wraps; an amount of rotation must not.
        #expect(Angle.degrees(720) != Angle.zero)
        #expect(Angle.degrees(720).normalized == Angle.zero)
        #expect((Angle.degrees(350) + Angle.degrees(20)).degrees == 370)
    }

    @Test("Unit conversions")
    func units() {
        #expect(isClose(Angle.degrees(180).radians, .pi))
        #expect(isClose(Angle.radians(.pi).degrees, 180))
        #expect(Angle.turns(0.25).degrees == 90)
        #expect(Angle.halfTurn.degrees == 180)
    }

    @Test("Direction of a vector follows atan2's range")
    func fromVector() {
        #expect(isClose(Angle(x: 1, y: 0).degrees, 0))
        #expect(isClose(Angle(x: 0, y: 1).degrees, 90))
        #expect(isClose(Angle(x: -1, y: 0).degrees, 180))
        #expect(isClose(Angle(x: 0, y: -1).degrees, -90))
    }
}

@Suite("Cyclic operations survive the wrap point")
struct AngleCyclicTests {
    @Test("signedDistance takes the short way, where plain subtraction does not")
    func signedDistance() {
        let a = Angle.degrees(350)
        let b = Angle.degrees(10)
        #expect((b - a).degrees == -340)                    // 뺄셈은 감김을 모릅니다.
        #expect(a.signedDistance(to: b).degrees == 20)      // 이쪽이 옳습니다.
        #expect(b.signedDistance(to: a).degrees == -20)
        #expect(a.absoluteDistance(to: b).degrees == 20)
    }

    @Test("normalizedSigned matches the atan2 convention")
    func signedRange() {
        #expect(Angle.degrees(190).normalizedSigned.degrees == -170)
        #expect(Angle.degrees(180).normalizedSigned.degrees == 180)
        #expect(Angle.degrees(-190).normalizedSigned.degrees == 170)
    }

    @Test("Sector containment wraps around zero")
    func sector() {
        #expect(Angle.degrees(5).isBetween(.degrees(350), and: .degrees(10)))
        #expect(Angle.degrees(355).isBetween(.degrees(350), and: .degrees(10)))
        #expect(!Angle.degrees(180).isBetween(.degrees(350), and: .degrees(10)))
        #expect(Angle.degrees(45).isBetween(.degrees(0), and: .degrees(90)))
        #expect(!Angle.degrees(135).isBetween(.degrees(0), and: .degrees(90)))
    }
}

@Suite("Arc-aware interpolation")
struct AngleInterpolationTests {
    @Test("The four CSS Color 4 arcs")
    func arcs() {
        let a = Angle.degrees(350)
        let b = Angle.degrees(10)
        #expect(a.mixed(with: b, amount: 0.5, along: .shorter).normalized.degrees == 0)
        #expect(a.mixed(with: b, amount: 0.5, along: .longer).normalized.degrees == 180)
        #expect(a.mixed(with: b, amount: 0.5, along: .increasing).normalized.degrees == 0)
        #expect(a.mixed(with: b, amount: 0.5, along: .decreasing).normalized.degrees == 180)
    }

    @Test("Endpoints are preserved")
    func endpoints() {
        let a = Angle.degrees(20)
        let b = Angle.degrees(200)
        for arc in [Arc.shorter, .longer, .increasing, .decreasing] {
            #expect(a.mixed(with: b, amount: 0, along: arc).normalized == a.normalized)
            #expect(a.mixed(with: b, amount: 1, along: arc).normalized == b.normalized)
        }
    }
}

@Suite("@Normalized enforces the invariant on every path")
struct NormalizedTests {
    private struct Turret: Hashable, Codable {
        @Normalized var heading: Angle
        var accumulatedRotation: Angle
    }

    @Test("Initialization, assignment and key-path writes all normalize")
    func allPaths() {
        var turret = Turret(heading: .degrees(400), accumulatedRotation: .degrees(720))
        #expect(turret.heading.degrees == 40)
        #expect(turret.accumulatedRotation.degrees == 720)   // 회전 누적은 접지 않습니다.

        turret.heading = .degrees(-30)
        #expect(turret.heading.degrees == 330)

        turret[keyPath: \Turret.heading] = .degrees(725)
        #expect(turret.heading.degrees == 5)
    }

    @Test("Two spellings of the same direction are the same value")
    func equality() {
        let a = Turret(heading: .degrees(400), accumulatedRotation: .zero)
        let b = Turret(heading: .degrees(40), accumulatedRotation: .zero)
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
    }

    @Test("Codable stays a flat number in degrees and normalizes on the way in")
    func codable() throws {
        let json = #"{"heading":400,"accumulatedRotation":720}"#
        let turret = try JSONDecoder().decode(Turret.self, from: Data(json.utf8))
        #expect(turret.heading.degrees == 40)
        #expect(turret.accumulatedRotation.degrees == 720)

        let encoded = try JSONEncoder().encode(turret)
        let text = String(data: encoded, encoding: .utf8)!
        #expect(text.contains("40"))
        #expect(!text.contains("wrappedValue"))
    }
}
