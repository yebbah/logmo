import XCTest
import SwiftData
@testable import logmo

final class RecoveryScoreTests: XCTestCase {
    func testBaselineNeedsEnoughEarlierDays() {
        let cal = Calendar.current, today = cal.startOfDay(for: Date())
        var r: [Date: Double] = [:]
        for i in 1...4 { r[cal.date(byAdding: .day, value: -i, to: today)!] = 50 }
        XCTAssertNil(RecoveryScore.baseline(r, before: today))
        r[cal.date(byAdding: .day, value: -5, to: today)!] = 60
        XCTAssertEqual(RecoveryScore.baseline(r, before: today)!, 52, accuracy: 1e-9)
        r[today] = 999                                   // the day itself never counts toward its own usual
        XCTAssertEqual(RecoveryScore.baseline(r, before: today)!, 52, accuracy: 1e-9)
    }

    func testATypicalDayIsMildAndAStrainedDayIsHigh() {
        XCTAssertEqual(RecoveryScore.stress(strain: RecoveryScore.strain(hrv: 50, hrvBaseline: 50, restingHR: 55, restingBaseline: 55)), 2)
        // HRV 30% under usual and resting heart rate 10 bpm over: two units each
        XCTAssertEqual(RecoveryScore.stress(strain: RecoveryScore.strain(hrv: 35, hrvBaseline: 50, restingHR: 65, restingBaseline: 55)), 5)
        // well recovered
        XCTAssertEqual(RecoveryScore.stress(strain: RecoveryScore.strain(hrv: 60, hrvBaseline: 50, restingHR: 52, restingBaseline: 55)), 1)
        XCTAssertNil(RecoveryScore.stress(strain: RecoveryScore.strain(hrv: nil, hrvBaseline: nil, restingHR: nil, restingBaseline: nil)))
    }

    func testFatigueAddsLastNightsSleep() {
        XCTAssertEqual(RecoveryScore.fatigue(strain: 0, sleepScore: 5), 1)
        XCTAssertEqual(RecoveryScore.fatigue(strain: 0, sleepScore: 1), 3)
        XCTAssertEqual(RecoveryScore.fatigue(strain: nil, sleepScore: 2), 3)
        XCTAssertNil(RecoveryScore.fatigue(strain: nil, sleepScore: nil))
    }
}

@MainActor
final class RecoverySyncTests: XCTestCase {
    var container: ModelContainer?
    func makeContext() throws -> ModelContext {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        container = c; return c.mainContext
    }
    var today: Date { Calendar.current.startOfDay(for: Date()) }
    func health() -> HealthDay { var h = HealthDay(day: today, hrv: 35); h.stressScore = 4; h.fatigueScore = 3; return h }

    func testStressAndFatigueFillTheRatingsAsHealthValues() throws {
        let context = try makeContext()
        HealthSync.apply([health()], to: context, topics: [.recovery], today: today)
        let log = try context.fetch(FetchDescriptor<DayLog>())[0]
        XCTAssertEqual(log.stress, 4); XCTAssertEqual(log.fatigue, 3); XCTAssertEqual(log.imported, [.stress, .fatigue])
    }

    func testAnOverriddenRatingStaysUntilSyncIsPressed() throws {
        let context = try makeContext()
        HealthSync.apply([health()], to: context, topics: [.recovery], today: today)
        let log = try context.fetch(FetchDescriptor<DayLog>())[0]
        var d = DayDraft(log, unit: .kg); d.ratings[.stress] = 1
        d.apply(to: log, unit: .kg)
        XCTAssertEqual(log.overridden, [.stress])
        HealthSync.apply([health()], to: context, topics: [.recovery], today: today)          // an ordinary refresh
        XCTAssertEqual(log.stress, 1); XCTAssertEqual(log.fatigue, 3)
        HealthSync.apply([health()], to: context, topics: [.recovery], today: today, overwriteDay: today)   // Sync pressed
        XCTAssertEqual(log.stress, 4); XCTAssertTrue(log.overridden.isEmpty)
    }

    func testATypedRatingIsNotReplacedByARefresh() throws {
        let context = try makeContext()
        let log = DayLog(day: today); log.fatigue = 5; context.insert(log); try context.save()
        HealthSync.apply([health()], to: context, topics: [.recovery], today: today)
        XCTAssertEqual(log.fatigue, 5); XCTAssertEqual(log.stress, 4)
    }

    func testSleepIsScoredAtAnyTimeOfDay() {
        XCTAssertEqual(SleepScore.score(asleepMinutes: 480).score, 5)
    }
}
