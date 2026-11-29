import XCTest
import SwiftData
@testable import logmo

final class CampaignStoryTests: XCTestCase {
    let cal = Calendar.current
    var monday: Date { Metrics.weekStart(of: cal.date(byAdding: .day, value: -28, to: cal.startOfDay(for: Date()))!) }
    func ws(_ i: Int) -> Date { cal.date(byAdding: .day, value: 7 * i, to: monday)! }
    func row(_ i: Int, complied: Int, phase: WeekPlanRow.Phase = .past, change: Double? = nil, reason: String? = nil) -> WeekPlanRow {
        WeekPlanRow(weekStart: ws(i), phase: phase, goals: nil, previous: nil, isSet: true, days: 7, compliedDays: complied, strip: [],
                    outcome: .met, reason: reason, trendKg: nil, trendChangeKg: change)
    }
    func report() -> CampaignReport {
        CampaignReport(days: 28, daysLogged: 26, daysWeighed: 20, startTrendKg: 82, endTrendKg: 79.5, avgWeeklyChangeKg: -0.6, fastestWeekKg: -1,
                       compliance: Compliance(windowDays: 28, compliedDays: 17, perTracker: [:], goalDays: 12),
                       weeklyGoalsMet: 2, weeklyGoals: 4, averages: Averages(), ratingAverages: [:])
    }
    var campaign: CampaignInfo { CampaignInfo(number: 2, kind: .cut, targetWeightKg: 78, start: monday, plannedWeeks: 4, end: cal.date(byAdding: .day, value: 27, to: monday)!) }

    func testStoryNamesTheResultTheBestAndHardestWeeksAndTheNotes() {
        let c = campaign
        let rows = [row(0, complied: 6, change: -0.6), row(1, complied: 5, change: -0.5), row(2, complied: 1, change: 0.1, reason: "water was short"), row(3, complied: 4, change: -0.7)]
        let notes = [WeekNoteInfo(campaignID: c.id, weekStart: ws(2), text: "Travelled for work, ate out all week")]
        let day = DaySnapshot(date: cal.date(byAdding: .day, value: 2, to: ws(1))!, weightKg: nil, logged: [], remark: "Birthday dinner")
        let s = CampaignStoryRules.summary(campaign: c, report: report(), weeks: rows, weekNotes: notes, snaps: [day],
                                           today: cal.date(byAdding: .day, value: 40, to: monday)!)!
        XCTAssertTrue(s.headline.contains("-2.5 kg"), s.headline)
        XCTAssertTrue(s.headline.contains("1.5 kg to your 78.0 kg target"), s.headline)
        XCTAssertTrue(s.points.contains { $0.contains("2 of 4 finished weeks") })
        XCTAssertTrue(s.points.contains { $0.contains("week 1 was the strongest") || $0.contains("Week 1 was the strongest") })
        XCTAssertTrue(s.points.contains { $0.contains("week 3 the hardest (1 of 7): water was short") })
        XCTAssertEqual(s.notable.first?.isWeekNote, true)
        XCTAssertEqual(s.notable.first?.label, "Week 3 note")
        XCTAssertEqual(s.notable.count, 2)
        XCTAssertTrue(s.notable[1].label.hasPrefix("Week 2 ·"))
    }

    func testNoStoryBeforeTheCampaignStarts() {
        var r = report(); r.days = 0
        XCTAssertNil(CampaignStoryRules.summary(campaign: campaign, report: r, weeks: [], weekNotes: [], snaps: [], today: monday))
    }
}

@MainActor
final class WeekNoteStoreTests: XCTestCase {
    func testSaveUpdateAndClearOnePerWeek() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = c.mainContext, id = UUID(), week = Metrics.weekStart(of: Date())
        WeekNoteStore.save(ctx, campaignID: id, week: week, text: "  Good week, sore knees ")
        WeekNoteStore.save(ctx, campaignID: id, week: week, text: "Good week, sore knees on Friday")
        var all = try ctx.fetch(FetchDescriptor<WeekNote>())
        XCTAssertEqual(all.count, 1); XCTAssertEqual(all[0].text, "Good week, sore knees on Friday")
        XCTAssertEqual(WeekNoteRules.note(all.map(\.info), campaignID: id, week: week), "Good week, sore knees on Friday")
        XCTAssertNil(WeekNoteRules.note(all.map(\.info), campaignID: UUID(), week: week))
        WeekNoteStore.save(ctx, campaignID: id, week: week, text: "   ")
        all = try ctx.fetch(FetchDescriptor<WeekNote>())
        XCTAssertTrue(all.isEmpty)
    }

    func testNotesSurviveBackupAndReset() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = c.mainContext, id = UUID(), week = Metrics.weekStart(of: Date())
        WeekNoteStore.save(ctx, campaignID: id, week: week, text: "Holiday week")
        let file = try Backup.make(ctx)
        XCTAssertEqual(file.weekNotes?.map(\.text), ["Holiday week"])
        try DataReset.deleteAll(ctx)
        XCTAssertTrue(try ctx.fetch(FetchDescriptor<WeekNote>()).isEmpty)
        try Backup.restore(file, into: ctx)
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<WeekNote>()).map(\.text), ["Holiday week"])
    }

    func testTheNoteReachesTheSuggestionFactsAndWhy() {
        let cal = Calendar.current, today = cal.startOfDay(for: Date())
        let thisWeek = Metrics.weekStart(of: today)
        let c = CampaignInfo(number: 2, kind: .cut, targetWeightKg: 70, start: cal.date(byAdding: .day, value: -30, to: thisWeek)!, plannedWeeks: 8, startWeightKg: 80)
        let note = WeekNoteInfo(campaignID: c.id, weekStart: thisWeek, text: "Ate out three times")
        let s = SuggestionRules.summary(campaign: c, snaps: [], current: GoalSet(), window: .thisWeekSoFar, includeCycle: false, includeSick: false,
                                        today: today, weekNotes: [note])
        XCTAssertEqual(s.weekNote, "Ate out three times")
        XCTAssertTrue(AIAdvisor.facts(s, SuggestionRules.assess(s)).contains("Ate out three times"))
        XCTAssertTrue(SuggestionRules.why(s, SuggestionRules.assess(s), calories: 2000, steps: 8000, workouts: 3).contains { $0.text.contains("Ate out three times") })
    }
}
