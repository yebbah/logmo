import XCTest
import SwiftData
@testable import logmo

final class RemarkTests: XCTestCase {
    let cal = Calendar.current
    var today: Date { cal.startOfDay(for: Date()) }
    func day(_ back: Int) -> Date { cal.date(byAdding: .day, value: -back, to: today)! }
    func history(steps: Int = 8000) -> [DaySnapshot] {
        (1...10).map { DaySnapshot(date: day($0), weightKg: nil, logged: [], steps: steps, remark: nil) }
    }

    func testCleanTrimsAndCaps() {
        XCTAssertNil(RemarkRules.clean("  \n "))
        XCTAssertEqual(RemarkRules.clean("  hotel buffet "), "hotel buffet")
        XCTAssertEqual(RemarkRules.clean(String(repeating: "a", count: 400))?.count, RemarkRules.maxLength)
    }

    func testLowStepsFlaggedOnlyOnAFinishedDay() {
        let args = { (isToday: Bool) in RemarkRules.outliers(steps: 2100, waterMl: nil, calories: nil, weightKg: nil, isToday: isToday,
                                                           history: self.history(), goals: nil, day: self.today) }
        XCTAssertEqual(args(false).count, 1)
        XCTAssertTrue(args(false)[0].contains("unusually low"))
        XCTAssertTrue(args(true).isEmpty)                    // today is still being walked
    }

    func testHighStepsAndNormalDays() {
        XCTAssertEqual(RemarkRules.outliers(steps: 16000, waterMl: nil, calories: nil, weightKg: nil, isToday: true, history: history(), goals: nil, day: today).count, 1)
        XCTAssertTrue(RemarkRules.outliers(steps: 7500, waterMl: nil, calories: nil, weightKg: nil, isToday: false, history: history(), goals: nil, day: today).isEmpty)
    }

    func testLowWaterAndExcessCaloriesUseTheGoals() {
        var g = GoalSet(); g.waterDailyMl = 2500; g.caloriesWeekly = 14000        // 2000 a day
        let r = RemarkRules.outliers(steps: nil, waterMl: 900, calories: 3000, weightKg: nil, isToday: false, history: [], goals: g, day: today)
        XCTAssertEqual(r.count, 2)
        XCTAssertTrue(r.contains { $0.hasPrefix("Water was low") }); XCTAssertTrue(r.contains { $0.contains("well over") })
        XCTAssertTrue(RemarkRules.outliers(steps: nil, waterMl: 2000, calories: 2200, weightKg: nil, isToday: false, history: [], goals: g, day: today).isEmpty)
    }

    func testRemarksFlowIntoTheSuggestionFactsAndWhy() {
        let snaps = [DaySnapshot(date: day(2), weightKg: nil, logged: [.steps], steps: 2000, remark: "Travel day, mostly in the car")]
        XCTAssertEqual(RemarkRules.remarks(snaps, from: day(6), to: day(0)).map(\.text), ["Travel day, mostly in the car"])
        XCTAssertTrue(RemarkRules.remarks(snaps, from: day(1), to: day(0)).isEmpty)
    }
}

@MainActor
final class RemarkStorageTests: XCTestCase {
    func testRemarksSaveFromTheDraftAndSurviveBackupAndCSV() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = c.mainContext
        let log = DayLog(day: Date()); context.insert(log)
        var d = DayDraft(log, unit: .kg); d.remarks = "  Birthday dinner "
        XCTAssertFalse(d.isEmpty)
        d.apply(to: log, unit: .kg)
        XCTAssertEqual(log.remarks, "Birthday dinner")
        XCTAssertEqual(log.snapshot.remark, "Birthday dinner")
        XCTAssertTrue(CSVExport.header.hasSuffix("remarks"))
        XCTAssertTrue(CSVExport.render([log.exportRow]).contains("Birthday dinner"))
        d.remarks = ""; d.apply(to: log, unit: .kg)
        XCTAssertNil(log.remarks)
    }
}
