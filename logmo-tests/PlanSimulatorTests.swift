import XCTest
@testable import logmo

final class PlanSimulatorTests: XCTestCase {
    func testEatingAtBurnIsFlat() throws {
        let r = try XCTUnwrap(PlanSimulator.simulate(PlanSimulator.even(calories: 2500, steps: 8000), maintenance: 2500, baselineSteps: 8000, weightKg: 70))
        XCTAssertEqual(r.weekBalance, 0); XCTAssertEqual(r.kgPerWeek, 0, accuracy: 0.001)
        XCTAssertEqual(r.avgCalories, 2500); XCTAssertEqual(r.avgSteps, 8000)
    }
    func testDeficitOf500ADayIsAboutHalfAKiloAWeek() throws {
        let r = try XCTUnwrap(PlanSimulator.simulate(PlanSimulator.even(calories: 2000, steps: 8000), maintenance: 2500, baselineSteps: 8000, weightKg: 70))
        XCTAssertEqual(r.weekBalance, -3500); XCTAssertEqual(r.kgPerWeek, -0.4545, accuracy: 0.001)
    }
    func testSurplusOnABigStepDayKeepsTheWeekTheSame() throws {
        // 7,000 more steps on one day burns about 280 kcal (70 kg), so eating 280 more that day changes nothing.
        var days = PlanSimulator.even(calories: 2000, steps: 8000)
        let flat = try XCTUnwrap(PlanSimulator.simulate(days, maintenance: 2500, baselineSteps: 8000, weightKg: 70))
        days[5] = .init(calories: 2280, steps: 15000)
        let r = try XCTUnwrap(PlanSimulator.simulate(days, maintenance: 2500, baselineSteps: 8000, weightKg: 70))
        XCTAssertEqual(r.weekBalance, flat.weekBalance)
        XCTAssertEqual(r.avgCalories, 2040)
        XCTAssertEqual(r.avgSteps, 9000)
    }
    func testHeavierBodiesBurnMorePerStep() {
        XCTAssertGreaterThan(PlanSimulator.kcalPerStep(weightKg: 100), PlanSimulator.kcalPerStep(weightKg: 60))
    }
    func testFit() {
        XCTAssertEqual(PlanSimulator.fit(kind: .cut, kgPerWeek: -0.5, weightKg: 80), .fits)
        XCTAssertEqual(PlanSimulator.fit(kind: .cut, kgPerWeek: 0.2, weightKg: 80), .wrongWay)
        XCTAssertEqual(PlanSimulator.fit(kind: .cut, kgPerWeek: -1.2, weightKg: 80), .tooFast)
        XCTAssertEqual(PlanSimulator.fit(kind: .bulk, kgPerWeek: 0.3, weightKg: 80), .fits)
        XCTAssertEqual(PlanSimulator.fit(kind: .maintenance, kgPerWeek: 0.05, weightKg: 80), .fits)
    }
}
