import XCTest
import SwiftData
@testable import logmo

@MainActor
final class TrackWeightTests: XCTestCase {
    var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
    func day(_ n: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: 11, day: n))! }
    /// Everything logged except the weigh-in.
    func noWeigh(_ n: Int) -> DaySnapshot {
        DaySnapshot(date: day(n), weightKg: nil, logged: [.food, .water, .steps, .checkIn], complete: [.food, .water, .steps, .checkIn],
                    calories: 2000, proteinG: 150, waterMl: 2500, steps: 9000)
    }

    func testAWeighInIsNotNeededInACampaignThatDoesNotTrackWeight() {
        let goals = GoalSet(proteinDaily: 140)
        var off = goals; off.weighIn = false
        let req = Set(Tracker.allCases)
        XCTAssertFalse(Metrics.dayComplied(noWeigh(2), required: req, goals: goals))          // tracking: the missing weigh-in fails the day
        XCTAssertTrue(Metrics.dayComplied(noWeigh(2), required: req, goals: off))              // not tracking: the day complies
        XCTAssertNil(Metrics.dayGoalStatus(noWeigh(2), goals: off).weight)
        XCTAssertEqual(Metrics.dayGoalStatus(noWeigh(2), goals: goals).weight, false)
        XCTAssertTrue(Metrics.dayGoalStatus(noWeigh(2), goals: off).allMet)
    }

    func testTheBookMarksTheGoalsOfACampaignThatDoesNotTrackWeight() {
        var c = CampaignInfo(number: 1, kind: .cut, start: day(2), plannedWeeks: 4, end: day(29), startWeightKg: 80)
        let stored = [StoredGoal(campaignID: c.id, weekStart: day(2), goals: GoalSet(proteinDaily: 140))]
        XCTAssertTrue(GoalRules.book(campaigns: [c], goals: stored, calendar: cal).goals(forDay: day(3), calendar: cal)?.weighIn == true)
        c.trackWeight = false
        let book = GoalRules.book(campaigns: [c], goals: stored, calendar: cal)
        XCTAssertEqual(book.goals(forDay: day(3), calendar: cal)?.weighIn, false)
        XCTAssertEqual(book.goals(forDay: day(3), calendar: cal)?.proteinDaily, 140)
        // no goals set at all: the day still carries the flag, so the required weigh-in is dropped
        let bare = GoalRules.book(campaigns: [c], goals: [], calendar: cal)
        let tl = GoalTimeline(byWeek: [:], book: bare)
        let strip = Metrics.complianceStrip([noWeigh(3)], from: day(3), to: day(3), today: day(5), required: Set(Tracker.allCases), timeline: tl, calendar: cal)
        XCTAssertEqual(strip, [.complied])
        XCTAssertTrue(Metrics.dayMissReasons([noWeigh(3)], day: day(3), today: day(5), required: Set(Tracker.allCases), goals: tl.goals(forDay: day(3), calendar: cal), calendar: cal).isEmpty)
    }

    func testTheSettingChangesWhileRunningOrUpcomingButNotAfterTheCampaignEndedAndSurvivesABackup() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = c.mainContext, today = Calendar.current.startOfDay(for: Date())
        func d(_ n: Int) -> Date { Calendar.current.date(byAdding: .day, value: n, to: today)! }
        let running = Campaign(CampaignInfo(number: 2, kind: .cut, start: d(-7), plannedWeeks: 4, startWeightKg: 82))
        let done = Campaign(CampaignInfo(number: 1, kind: .cut, start: d(-60), plannedWeeks: 4, end: d(-33), startWeightKg: 85))
        [running, done].forEach(ctx.insert)
        XCTAssertTrue(running.trackWeight)
        XCTAssertNoThrow(try CampaignStore.setTrackWeight(ctx, running, false, today: today).get())
        XCTAssertFalse(running.trackWeight); XCTAssertFalse(running.info.trackWeight)
        XCTAssertThrowsError(try CampaignStore.setTrackWeight(ctx, done, false, today: today).get())
        XCTAssertTrue(done.trackWeight)
        let data = try Backup.encode(try Backup.make(ctx))
        try DataReset.deleteAll(ctx)
        try Backup.restore(try Backup.decode(data), into: ctx)
        let back = try ctx.fetch(FetchDescriptor<Campaign>()).first { $0.number == 2 }!
        XCTAssertFalse(back.trackWeight)
    }

    func testTheReminderDoesNotWaitForAWeighInWhenWeightIsNotTracked() {
        var off = GoalSet(); off.weighIn = false
        let req: Set<Tracker> = [.weight]
        let none = DaySnapshot(date: day(3), weightKg: nil, logged: [.food], complete: [.food])
        XCTAssertTrue(DailyReminderRules.needsReminder(day: none, goals: GoalSet(), required: req))
        XCTAssertFalse(DailyReminderRules.needsReminder(day: none, goals: off, required: req))
    }
}
