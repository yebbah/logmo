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

    func testPriorityIsStoredBesideTheNoteAndRowGoesWhenBothAreEmpty() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = c.mainContext, id = UUID(), week = Metrics.weekStart(of: Date())
        WeekNoteStore.save(ctx, campaignID: id, week: week, text: "Busy week")
        WeekNoteStore.save(ctx, campaignID: id, week: week, priority: "Four lifting days")
        var all = try ctx.fetch(FetchDescriptor<WeekNote>())
        XCTAssertEqual(all.count, 1); XCTAssertEqual(all[0].text, "Busy week"); XCTAssertEqual(all[0].priority, "Four lifting days")
        WeekNoteStore.save(ctx, campaignID: id, week: week, text: "")
        all = try ctx.fetch(FetchDescriptor<WeekNote>())
        XCTAssertEqual(all.count, 1); XCTAssertEqual(all[0].priority, "Four lifting days")       // the priority alone keeps the row
        WeekNoteStore.save(ctx, campaignID: id, week: week, priority: "  ")
        XCTAssertTrue(try ctx.fetch(FetchDescriptor<WeekNote>()).isEmpty)
    }

    func testAMondayReviewOfThisWeekStillReachesAPlanAssessedOnLastWeek() {
        let id = UUID(), cal = Calendar.current
        let thisWeek = Metrics.weekStart(of: Date()), lastWeek = cal.date(byAdding: .day, value: -7, to: thisWeek)!
        let notes = [WeekNoteInfo(campaignID: id, weekStart: lastWeek, text: "Sunday's note", priority: "old priority"),
                     WeekNoteInfo(campaignID: id, weekStart: thisWeek, text: "", priority: "new priority")]
        let r = WeekNoteRules.forPlanning(notes, campaignID: id, window: lastWeek, current: thisWeek)
        XCTAssertEqual(r.note, "Sunday's note")              // this week's is empty, so the assessed week's stands
        XCTAssertEqual(r.priority, "new priority")           // the later one wins
        let same = WeekNoteRules.forPlanning(notes, campaignID: id, window: thisWeek, current: thisWeek)
        XCTAssertEqual(same.priority, "new priority"); XCTAssertNil(same.note)
    }

    func testPriorityReachesTheFactsTheWhyAndTheInstructions() {
        let cal = Calendar.current, today = cal.startOfDay(for: Date()), thisWeek = Metrics.weekStart(of: today)
        let c = CampaignInfo(number: 2, kind: .cut, targetWeightKg: 70, start: cal.date(byAdding: .day, value: -30, to: thisWeek)!, plannedWeeks: 8, startWeightKg: 80)
        let n = WeekNoteInfo(campaignID: c.id, weekStart: thisWeek, text: "Ate out three times", priority: "Get back to four lifting days")
        let s = SuggestionRules.summary(campaign: c, snaps: [], current: GoalSet(), window: .thisWeekSoFar, includeCycle: false, includeSick: false, today: today, weekNotes: [n])
        let a = SuggestionRules.assess(s)
        XCTAssertEqual(s.priority, "Get back to four lifting days")
        XCTAssertTrue(AIAdvisor.facts(s, a).contains("priority for next week (their own words): \"Get back to four lifting days\""))
        XCTAssertTrue(AIAdvisor.prompt(for: s, assessment: a).contains("Ate out three times"))
        XCTAssertTrue(SuggestionRules.why(s, a, calories: 2000, steps: 8000, workouts: 3).contains { $0.text.contains("Your priority for next week") })
        XCTAssertTrue(AIAdvisor.instructions.contains("priority for next week"))
        let p = SuggestionRules.compose(s, a, calories: 2000, steps: 8000, workouts: 3)
        XCTAssertTrue(p.why.contains { $0.text.contains("Ate out three times") })
    }

    func testAWeeksPriorityIsWhatWasWrittenOnTheReviewBeforeIt() {
        let id = UUID(), cal = Calendar.current
        let thisWeek = Metrics.weekStart(of: Date()), lastWeek = cal.date(byAdding: .day, value: -7, to: thisWeek)!
        let notes = [WeekNoteInfo(campaignID: id, weekStart: lastWeek, text: "", priority: "Walk after dinner"),
                     WeekNoteInfo(campaignID: id, weekStart: thisWeek, text: "Busy", priority: "Four lifting days")]
        XCTAssertEqual(WeekNoteRules.weekPriority(notes, campaignID: id, week: thisWeek), "Walk after dinner")      // set last week, for this week
        XCTAssertEqual(WeekNoteRules.priority(notes, campaignID: id, week: thisWeek), "Four lifting days")          // set this week, for next week
        XCTAssertNil(WeekNoteRules.weekPriority(notes, campaignID: id, week: lastWeek))
        XCTAssertNil(WeekNoteRules.weekPriority(notes, campaignID: UUID(), week: thisWeek))                          // never another campaign's
    }

    func testThePriorityForTheWeekReachesTheReviewFacts() {
        let cal = Calendar.current, today = cal.startOfDay(for: Date()), ws = Metrics.weekStart(of: today)
        let c = CampaignInfo(number: 2, kind: .cut, targetWeightKg: 70, start: cal.date(byAdding: .day, value: -30, to: ws)!, plannedWeeks: 8, startWeightKg: 80)
        let r = ReviewRules.review(campaign: c, snaps: [], timeline: GoalTimeline([], campaigns: [c]), measurements: [], trend: [], maintenance: nil, week: ws, today: today,
                                   required: [], includeCycle: false, includeSick: false, useLb: false, weekNote: nil, weekPriority: "Walk after dinner")
        XCTAssertEqual(r.weekPriority, "Walk after dinner")
        XCTAssertTrue(r.facts.contains("priority for this week"))
    }

    func testThePriorityWrittenInTheWeekEditorIsTheSameAsTheReviewsNextWeekBox() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = c.mainContext, id = UUID(), cal = Calendar.current
        let thisWeek = Metrics.weekStart(of: Date()), lastWeek = cal.date(byAdding: .day, value: -7, to: thisWeek)!
        WeekNoteStore.saveWeekPriority(ctx, campaignID: id, week: thisWeek, priority: "Four lifting days")        // typed in this week's editor
        var rows = try ctx.fetch(FetchDescriptor<WeekNote>())
        XCTAssertEqual(rows.count, 1); XCTAssertEqual(rows[0].weekStart, lastWeek)                                // kept with last week's review
        XCTAssertEqual(WeekNoteRules.weekPriority(rows.map(\.info), campaignID: id, week: thisWeek), "Four lifting days")
        WeekNoteStore.save(ctx, campaignID: id, week: lastWeek, text: "Good week")                                // the review's note joins the same row
        rows = try ctx.fetch(FetchDescriptor<WeekNote>())
        XCTAssertEqual(rows.count, 1); XCTAssertEqual(rows[0].text, "Good week"); XCTAssertEqual(rows[0].priority, "Four lifting days")
        WeekNoteStore.saveWeekPriority(ctx, campaignID: id, week: thisWeek, priority: "")
        XCTAssertEqual(try ctx.fetch(FetchDescriptor<WeekNote>()).first?.priority, "")
    }

    func testAPriorityNeverCrossesFromOneCampaignIntoTheNext() {
        let old = UUID(), new = UUID(), cal = Calendar.current
        let firstWeek = Metrics.weekStart(of: Date()), lastWeekOfOld = cal.date(byAdding: .day, value: -7, to: firstWeek)!
        let notes = [WeekNoteInfo(campaignID: old, weekStart: lastWeekOfOld, text: "Done", priority: "Start the new cut strong")]
        XCTAssertNil(WeekNoteRules.weekPriorityInfo(notes, campaignID: new, week: firstWeek))
        XCTAssertEqual(WeekNoteRules.weekPriority(notes, campaignID: old, week: firstWeek), "Start the new cut strong")
    }

    func testThereIsNoNextWeekToSetAPriorityForOnACampaignsLastWeek() {
        let cal = Calendar.current
        let start = Metrics.weekStart(of: Date())
        let c = CampaignInfo(number: 2, kind: .cut, start: start, plannedWeeks: 2)                 // weeks starting `start` and `start + 7`
        XCTAssertTrue(WeekNoteRules.hasNextWeek(c, after: start))
        XCTAssertFalse(WeekNoteRules.hasNextWeek(c, after: cal.date(byAdding: .day, value: 7, to: start)!))
        XCTAssertTrue(WeekNoteRules.hasNextWeek(CampaignInfo(number: 1, kind: .maintenance, start: start), after: start))   // open-ended
    }

    func testWithNothingWrittenThePreviousWeeksPriorityIsCarriedToThisWeekAndNextOnly() {
        let id = UUID(), cal = Calendar.current
        let thisWeek = Metrics.weekStart(of: Date())
        func at(_ w: Int) -> Date { cal.date(byAdding: .day, value: 7 * w, to: thisWeek)! }
        // written on last week's review for this week
        let notes = [WeekNoteInfo(campaignID: id, weekStart: at(-1), text: "", priority: "Protein first")]
        XCTAssertEqual(WeekNoteRules.weekPriorityInfo(notes, campaignID: id, week: at(0)), WeekNoteRules.WeekPriority(text: "Protein first", carried: false))
        // next week has nothing written: it starts from this week's
        let next = WeekNoteRules.weekPriorityInfo(notes, campaignID: id, week: at(1))
        XCTAssertEqual(next?.text, "Protein first"); XCTAssertEqual(next?.carried, true)
        // weeks further ahead stay empty
        XCTAssertNil(WeekNoteRules.weekPriorityInfo(notes, campaignID: id, week: at(2)))
        XCTAssertNil(WeekNoteRules.weekPriorityInfo(notes, campaignID: id, week: at(3)))
        // what was written for a week always wins
        let own = notes + [WeekNoteInfo(campaignID: id, weekStart: at(0), text: "", priority: "Four lifting days")]
        XCTAssertEqual(WeekNoteRules.weekPriorityInfo(own, campaignID: id, week: at(1)), WeekNoteRules.WeekPriority(text: "Four lifting days", carried: false))
        XCTAssertNil(WeekNoteRules.weekPriorityInfo(own, campaignID: id, week: at(3)))
    }

    func testACarriedPriorityIsOnlyOneWeekDeep() {
        let id = UUID(), cal = Calendar.current
        let thisWeek = Metrics.weekStart(of: Date())
        // written for the week two weeks ago; nothing since
        let notes = [WeekNoteInfo(campaignID: id, weekStart: cal.date(byAdding: .day, value: -21, to: thisWeek)!, text: "", priority: "Old")]
        XCTAssertNil(WeekNoteRules.weekPriorityInfo(notes, campaignID: id, week: thisWeek))
    }
}
