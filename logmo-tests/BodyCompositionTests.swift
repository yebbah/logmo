import XCTest
@testable import logmo

final class BodyCompositionTests: XCTestCase {
    let cal = Calendar.current
    func assertClose(_ a: [Double], _ b: [Double], file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a.count, b.count, file: file, line: line)
        for (x, y) in zip(a, b) { XCTAssertEqual(x, y, accuracy: 0.0001, file: file, line: line) }
    }
    func day(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: cal.startOfDay(for: Date(timeIntervalSince1970: 1_800_000_000)))! }

    func testFatMassIsPercentOfThatDaysWeight() {
        let trend = [TrendPoint(date: day(0), weightKg: nil, trendKg: 80), TrendPoint(date: day(1), weightKg: 79, trendKg: 79.6)]
        let r = [BodyComposition.Reading(date: day(0), weightKg: nil, fatPercent: 20, leanKg: 64),     // no weigh-in: the trend is used
                 BodyComposition.Reading(date: day(1), weightKg: 79, fatPercent: 19, leanKg: 64.2)]
        let s = BodyComposition.series(readings: r, trend: trend, from: day(0), to: day(1))
        assertClose(s.fat.map(\.kg), [16.0, 79 * 0.19])
        assertClose(s.lean.map(\.kg), [64, 64.2])
        XCTAssertEqual(s.weight.count, 2)
        XCTAssertTrue(s.hasBody)
    }

    func testWeighInsAreChangesFromTheTrendStart() {
        let trend = [TrendPoint(date: day(0), weightKg: 81, trendKg: 80), TrendPoint(date: day(1), weightKg: nil, trendKg: 79.8)]
        let r = [BodyComposition.Reading(date: day(0), weightKg: 81, fatPercent: nil, leanKg: nil)]
        let s = BodyComposition.series(readings: r, trend: trend, from: day(0), to: day(1))
        assertClose(BodyComposition.weighInChanges(s).map(\.kg), [1.0])      // 81 against a trend that started at 80
        let marked = [BodyComposition.Reading(date: day(0), weightKg: 81, fatPercent: nil, leanKg: nil, onPeriod: true, isSick: false)]
        let m = BodyComposition.weighInChanges(BodyComposition.series(readings: marked, trend: trend, from: day(0), to: day(1)))
        XCTAssertTrue(m[0].onPeriod); XCTAssertFalse(m[0].isSick)
    }

    func testChangesAreFromTheFirstPoint() {
        let c = BodyComposition.changes([.init(date: day(0), kg: 16), .init(date: day(5), kg: 15.2)])
        assertClose(c.map(\.kg), [0, -0.8])
        XCTAssertEqual(BodyComposition.changes([]), [])
    }

    func testReadingsOutsideTheRangeAreLeftOut() {
        let r = [BodyComposition.Reading(date: day(-5), weightKg: 80, fatPercent: 20, leanKg: 64)]
        let s = BodyComposition.series(readings: r, trend: [], from: day(0), to: day(3))
        XCTAssertFalse(s.hasBody)
    }

    func testNoFatMassWithoutAnyWeight() {
        let r = [BodyComposition.Reading(date: day(0), weightKg: nil, fatPercent: 20, leanKg: nil)]
        XCTAssertTrue(BodyComposition.series(readings: r, trend: [], from: day(0), to: day(0)).fat.isEmpty)
    }
}

final class SimulatorPrefillTests: XCTestCase {
    let cal = Calendar.current
    func testDaysBeforeTodayAreFilledFromLogs() {
        let mon = Metrics.weekStart(of: Date(timeIntervalSince1970: 1_800_000_000))
        func d(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: mon)! }
        let snaps = [DaySnapshot(date: d(0), logged: [], calories: 2100, steps: 9000),
                     DaySnapshot(date: d(1), logged: [], calories: 1900, steps: nil),
                     DaySnapshot(date: d(3), logged: [], calories: 2000, steps: 8000),
                     DaySnapshot(date: d(4), logged: [], calories: 800, steps: 1000)]     // "today" (Friday): left out
        let r = PlanSimulator.logged(snaps, weekStart: mon, today: d(4))
        XCTAssertEqual(r[0].calories, 2100); XCTAssertEqual(r[0].steps, 9000)
        XCTAssertEqual(r[1].calories, 1900); XCTAssertNil(r[1].steps)
        XCTAssertNil(r[2].calories)          // nothing logged
        XCTAssertEqual(r[3].calories, 2000)
        XCTAssertNil(r[4].calories)          // today is still being logged
        XCTAssertNil(r[6].calories)
    }
}
