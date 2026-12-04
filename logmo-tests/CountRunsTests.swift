import XCTest
import SwiftData
@testable import logmo

@MainActor
final class CountRunsTests: XCTestCase {
    func testRunsCountOnlyWhenTheCampaignSaysSo() {
        XCTAssertNil(HealthWorkouts.summary(strength: nil, run: 40, countRuns: false))
        XCTAssertEqual(HealthWorkouts.summary(strength: nil, run: 40, countRuns: true), .init(minutes: 40, title: "Health recorded a run", hasRun: true))
        XCTAssertEqual(HealthWorkouts.summary(strength: 50, run: 40, countRuns: false), .init(minutes: 50, title: "Health recorded a strength workout", hasRun: false))
        XCTAssertEqual(HealthWorkouts.summary(strength: 50, run: 40, countRuns: true)?.minutes, 90)
        XCTAssertNil(HealthWorkouts.summary(strength: nil, run: nil, countRuns: true))
    }

    func testTheSettingChangesWhileRunningOrUpcomingButNotAfterTheCampaignEnded() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = c.mainContext, cal = Calendar.current, today = cal.startOfDay(for: Date())
        func day(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: today)! }
        let running = Campaign(CampaignInfo(number: 2, kind: .cut, start: day(-7), plannedWeeks: 4, startWeightKg: 82))
        let future = Campaign(CampaignInfo(number: 3, kind: .bulk, start: day(40), plannedWeeks: 4, startWeightKg: 80))
        let done = Campaign(CampaignInfo(number: 1, kind: .cut, start: day(-60), plannedWeeks: 4, end: day(-33), startWeightKg: 85))
        [running, future, done].forEach(ctx.insert)
        XCTAssertFalse(running.countRuns)
        XCTAssertNoThrow(try CampaignStore.setCountRuns(ctx, running, true, today: today).get())
        XCTAssertTrue(running.countRuns); XCTAssertTrue(running.info.countRuns)
        XCTAssertNoThrow(try CampaignStore.setCountRuns(ctx, future, true, today: today).get())
        XCTAssertThrowsError(try CampaignStore.setCountRuns(ctx, done, true, today: today).get())
        XCTAssertFalse(done.countRuns)
        XCTAssertNoThrow(try CampaignStore.setCountRuns(ctx, running, false, today: today).get())
        XCTAssertFalse(running.countRuns)
    }

    func testTheSettingSurvivesABackupAndAnOldBackupMeansOff() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = c.mainContext, today = Calendar.current.startOfDay(for: Date())
        ctx.insert(Campaign(CampaignInfo(number: 1, kind: .maintenance, start: today, plannedWeeks: 4, startWeightKg: 70, countRuns: true)))
        let data = try Backup.encode(try Backup.make(ctx))
        try DataReset.deleteAll(ctx)
        try Backup.restore(try Backup.decode(data), into: ctx)
        XCTAssertTrue(try ctx.fetch(FetchDescriptor<Campaign>())[0].countRuns)
    }

    func testHealthRunMinutesAreKeptAndShowInTheReviewOnlyForACampaignThatCountsThem() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = c.mainContext, today = Calendar.current.startOfDay(for: Date())
        HealthSync.apply([HealthDay(day: today, runMinutes: 45)], to: ctx, topics: Set(HealthTopic.allCases), today: today)
        let log = try ctx.fetch(FetchDescriptor<DayLog>())[0]
        XCTAssertEqual(log.healthRunMinutes, 45)
        XCTAssertEqual(log.snapshot.runMinutes, 45)
    }
}
