import XCTest
@testable import logmo

final class WeightOverlayTests: XCTestCase {
    var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
    func day(_ n: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: n))! }

    func testASmallWobbleIsNotBlownUp() {
        let r = WeightOverlay.range([80.0, 80.1])!
        XCTAssertEqual(r.hi - r.lo, 0.5, accuracy: 1e-9)
        XCTAssertEqual((r.lo + r.hi) / 2, 80.05, accuracy: 1e-9)
    }
    func testABiggerSwingKeepsItsOwnSpread() {
        let r = WeightOverlay.range([79.0, 82.0, 80.5])!
        XCTAssertEqual(r.lo, 79.0, accuracy: 1e-9); XCTAssertEqual(r.hi, 82.0, accuracy: 1e-9)
        XCTAssertNil(WeightOverlay.range([]))
    }
    func testWeightSitsBetweenTheEightAndNinetyTwoPercentMarks() {
        let r = (lo: 79.0, hi: 82.0)
        XCTAssertEqual(WeightOverlay.position(79.0, in: r, yMax: 10000), 800, accuracy: 1e-6)
        XCTAssertEqual(WeightOverlay.position(82.0, in: r, yMax: 10000), 9200, accuracy: 1e-6)
        XCTAssertEqual(WeightOverlay.position(80.5, in: r, yMax: 10000), 5000, accuracy: 1e-6)
    }
    func testTheWeekChangeNeedsBothEnds() {
        let pts = (3...10).map { TrendPoint(date: day($0), weightKg: nil, trendKg: 80.0 - Double($0 - 3) * 0.1) }
        XCTAssertEqual(WeightOverlay.change(pts, end: day(10), days: 7, calendar: cal)!, -0.7, accuracy: 1e-9)
        XCTAssertNil(WeightOverlay.change(pts, end: day(10), days: 14, calendar: cal))
    }
}
