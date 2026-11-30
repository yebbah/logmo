import XCTest
@testable import logmo

final class DayRolloverTests: XCTestCase {
    var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
    func at(_ day: Int, _ hour: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour))! }

    func testAfterMidnightTheLogMovesOnToTheNewDay() {
        let shown = cal.startOfDay(for: at(29, 12))                      // left on Sunday
        let r = DayRollover.dayToShow(shown: shown, lastActive: at(29, 22), now: at(30, 7), calendar: cal)
        XCTAssertEqual(r, cal.startOfDay(for: at(30, 7)))
    }

    func testTheSameDayKeepsWhatThePersonWasLookingAt() {
        let older = cal.startOfDay(for: at(25, 12))                      // browsing an earlier day, same calendar day as last time
        XCTAssertEqual(DayRollover.dayToShow(shown: older, lastActive: at(30, 8), now: at(30, 9), calendar: cal), older)
    }

    func testAnOldDayBeingBrowsedAlsoResetsOnANewDay() {
        let older = cal.startOfDay(for: at(25, 12))
        XCTAssertEqual(DayRollover.dayToShow(shown: older, lastActive: at(29, 23), now: at(30, 0), calendar: cal), cal.startOfDay(for: at(30, 0)))
    }
}
