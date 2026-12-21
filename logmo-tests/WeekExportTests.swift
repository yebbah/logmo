import XCTest
@testable import logmo

final class WeekExportTests: XCTestCase {
    var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; c.firstWeekday = 2; return c }()
    // Mon 2 Nov 2026 is the first day; weeks start on Mondays.
    func day(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: cal.date(from: DateComponents(year: 2026, month: 11, day: 2))!)! }

    func campaign(weeks: Int = 8) -> CampaignInfo { CampaignInfo(number: 1, kind: .cut, start: day(0), plannedWeeks: weeks, label: "Summer cut", startWeightKg: 80) }

    func snap(_ n: Int, kg: Double? = nil, kcal: Int? = nil, steps: Int? = nil, ratings: [String: Int] = [:], remark: String? = nil) -> DaySnapshot {
        var s = DaySnapshot(date: day(n), weightKg: kg, logged: [.weight, .food, .steps], complete: [.weight, .food, .steps])
        s.calories = kcal; s.steps = steps; s.ratings = ratings; s.remark = remark; s.proteinG = 150
        return s
    }

    func export(_ snaps: [DaySnapshot], today: Int, week: Int, options: WeekExportOptions = WeekExportOptions(), notes: [WeekNoteInfo] = [], c: CampaignInfo? = nil) -> String {
        let c = c ?? campaign()
        let tl = GoalTimeline([], campaigns: [c])
        let tr = Metrics.weightTrend(snaps, through: day(today), smoothingDays: 7, seeds: CampaignRules.trendSeeds([c]), calendar: cal)
        return WeekExport.text(campaign: c, snaps: snaps, timeline: tl, trend: tr, maintenance: nil, measurements: [], notes: notes, week: day(week * 7), today: day(today),
                               required: [.weight, .food], useLb: false, options: options, calendar: cal)
    }

    func testCoversTheWeekAndTheThreeBefore() {
        let snaps = (0..<28).map { snap($0, kg: 80 - Double($0) * 0.05, kcal: 2000, steps: 8000) }
        let t = export(snaps, today: 27, week: 3)
        XCTAssertEqual(t.components(separatedBy: "## Day by day").count - 1, 4)
        XCTAssertTrue(t.contains("(latest)"))
        XCTAssertTrue(t.contains("Summer cut"))
    }

    func testThisWeekOnly() {
        let snaps = (0..<28).map { snap($0, kg: 80, kcal: 2000, steps: 8000) }
        var o = WeekExportOptions(); o.weeks = 1
        XCTAssertEqual(export(snaps, today: 27, week: 3, options: o).components(separatedBy: "## Day by day").count - 1, 1)
    }

    func testWeeksBeforeTheCampaignAreLeftOut() {
        let snaps = (0..<9).map { snap($0, kg: 80, kcal: 2000) }
        let t = export(snaps, today: 8, week: 1)
        XCTAssertEqual(t.components(separatedBy: "## Day by day").count - 1, 2)
    }

    func testMissingValuesAreDashesNotZeros() {
        let t = export([snap(0, kg: 80, kcal: nil, steps: nil)], today: 0, week: 0)
        XCTAssertTrue(t.contains("| – | 150 |") || t.contains("| 80.00 | – | 150 |"))
    }

    func testPeriodAndRecoveryFollowTheChoices() {
        var s = snap(0, kg: 80); s.onPeriod = true; s.restingHR = 55; s.hrv = 70; s.sleepMinutes = 450
        var o = WeekExportOptions(); o.includeCycle = false; o.includeRecovery = false
        var t = export([s], today: 0, week: 0, options: o)
        XCTAssertFalse(t.contains("Period")); XCTAssertFalse(t.contains("Rest HR"))
        o.includeCycle = true; o.includeRecovery = true
        t = export([s], today: 0, week: 0, options: o)
        XCTAssertTrue(t.contains("Period")); XCTAssertTrue(t.contains("| 7.5 | 55 | 70 |"))
    }

    func testNotesAreIncludedOrLeftOut() {
        let c = campaign()
        let notes = [WeekNoteInfo(campaignID: c.id, weekStart: day(0), text: "Travelled for work", priority: "")]
        let s = snap(0, kg: 80, remark: "Bad night | stressed")
        var o = WeekExportOptions()
        var t = export([s], today: 0, week: 0, options: o, notes: notes, c: c)
        XCTAssertTrue(t.contains("Travelled for work")); XCTAssertTrue(t.contains("Bad night / stressed"))
        o.includeNotes = false
        t = export([s], today: 0, week: 0, options: o, notes: notes, c: c)
        XCTAssertFalse(t.contains("Travelled for work")); XCTAssertFalse(t.contains("Bad night"))
    }

    func testStyleChangesTheRoleLine() {
        var o = WeekExportOptions(); o.style = .blunt
        XCTAssertTrue(export([snap(0, kg: 80)], today: 0, week: 0, options: o).hasPrefix(WeekExportOptions.Style.blunt.role))
    }

    func testAMissedDayExplainsWhy() {
        var s = snap(0, kg: 80); s.complete = [.weight]
        XCTAssertTrue(export([s, snap(1, kg: 80)], today: 3, week: 0).contains("missed: Not fully logged: food"))
    }
}

final class WeekExportPreviewTests: XCTestCase {
    func testSplitsHeadingsParagraphsBulletsAndTables() {
        let t = "Intro line one\nline two\n\n## Goals\n- Calories: 14000\n- Protein: 150 g\n\n## Table\n| A | B |\n|---|---|\n| 1 | 2 |\n| 3 |  |"
        let b = WeekExportPreview.blocks(t)
        XCTAssertEqual(b, [.paragraph("Intro line one line two"), .heading("Goals"), .bullets(["Calories: 14000", "Protein: 150 g"]),
                           .heading("Table"), .table(header: ["A", "B"], rows: [["1", "2"], ["3", ""]])])
    }

    func testARealExportParsesIntoTablesPerWeek() {
        let c = CampaignInfo(number: 1, kind: .cut, start: Date(timeIntervalSince1970: 1_800_000_000), plannedWeeks: 4, startWeightKg: 80)
        let cal = Calendar.current
        let day0 = cal.startOfDay(for: c.start)
        let snaps = (0..<7).map { n -> DaySnapshot in var s = DaySnapshot(date: cal.date(byAdding: .day, value: n, to: day0)!, weightKg: 80, logged: [.weight], complete: [.weight]); s.calories = 2000; return s }
        let text = WeekExport.text(campaign: c, snaps: snaps, timeline: GoalTimeline([], campaigns: [c]), trend: [], maintenance: nil, measurements: [], notes: [],
                                   week: day0, today: cal.date(byAdding: .day, value: 6, to: day0)!, required: [.weight], useLb: false, options: WeekExportOptions())
        let tables = WeekExportPreview.blocks(text).filter { if case .table = $0 { return true } else { return false } }
        XCTAssertGreaterThanOrEqual(tables.count, 3)
        if case let .table(h, rows) = tables.last! { XCTAssertTrue(rows.allSatisfy { $0.count == h.count }) } else { XCTFail() }
    }
}
