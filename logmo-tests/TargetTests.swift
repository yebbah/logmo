import XCTest
import SwiftData
@testable import logmo

final class TargetProjectionTests: XCTestCase {
    func testCutOnCourseShortAndWrongWay() {
        // 5 kg above target, losing 0.5 kg a week: 10 weeks
        let ok = TargetProjection.make(kind: .cut, gapKg: 5, ratePerWeek: -0.5, weeksLeft: 12)!
        XCTAssertEqual(ok.state, .onCourse); XCTAssertEqual(ok.weeksToTarget, 10)
        let short = TargetProjection.make(kind: .cut, gapKg: 5, ratePerWeek: -0.5, weeksLeft: 6)!
        XCTAssertEqual(short.state, .short); XCTAssertEqual(short.kgShortAtEnd!, 2, accuracy: 1e-9)
        XCTAssertEqual(TargetProjection.make(kind: .cut, gapKg: 5, ratePerWeek: 0.3, weeksLeft: 6)?.state, .wrongWay)
        XCTAssertEqual(TargetProjection.make(kind: .cut, gapKg: 5, ratePerWeek: nil, weeksLeft: 6)?.state, .wrongWay)
        XCTAssertEqual(TargetProjection.make(kind: .cut, gapKg: 0.05, ratePerWeek: -0.5, weeksLeft: 6)?.state, .reached)
    }

    func testBulkAndMaintenance() {
        XCTAssertEqual(TargetProjection.make(kind: .bulk, gapKg: -2, ratePerWeek: 0.25, weeksLeft: nil)?.state, .onCourse)
        XCTAssertNil(TargetProjection.make(kind: .maintenance, gapKg: 3, ratePerWeek: 0, weeksLeft: 4))
        XCTAssertNil(TargetProjection.make(kind: .cut, gapKg: nil, ratePerWeek: -0.5, weeksLeft: 4))
    }

    func testWeeksLeftAndSentence() {
        let cal = Calendar.current, s = cal.startOfDay(for: Date())
        let c = CampaignInfo(number: 1, kind: .cut, start: s, plannedWeeks: 8)
        XCTAssertEqual(TargetProjection.weeksLeft(c, after: s, calendar: cal), 8)
        XCTAssertEqual(TargetProjection.weeksLeft(c, after: cal.date(byAdding: .day, value: 55, to: s)!, calendar: cal), 0)
        let p = TargetProjection.make(kind: .cut, gapKg: 5, ratePerWeek: -0.5, weeksLeft: 6)!
        XCTAssertTrue(p.sentence(targetKg: 70, wt: { String(format: "%.1f kg", $0) }).contains("2.0 kg from your 70.0 kg target"))
    }
}

@MainActor
final class TargetRuleTests: XCTestCase {
    func err(_ r: Result<Void, CampaignError>) -> CampaignError? { if case .failure(let e) = r { return e }; return nil }

    func testCutAndBulkNeedATargetOnTheRightSide() {
        XCTAssertNotNil(CampaignRules.targetProblem(kind: .cut, targetKg: nil, startKg: 80))
        XCTAssertNotNil(CampaignRules.targetProblem(kind: .cut, targetKg: 85, startKg: 80))
        XCTAssertNil(CampaignRules.targetProblem(kind: .cut, targetKg: 75, startKg: 80))
        XCTAssertNotNil(CampaignRules.targetProblem(kind: .bulk, targetKg: 75, startKg: 80))
        XCTAssertNil(CampaignRules.targetProblem(kind: .bulk, targetKg: 85, startKg: 80))
        XCTAssertNil(CampaignRules.targetProblem(kind: .maintenance, targetKg: nil, startKg: 80))
    }

    func testStoreRefusesATargetOnTheWrongSideAndSetsOneLater() throws {
        let c = try ModelContainer(for: DayLog.self, WeekGoal.self, Campaign.self, WeekNote.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = c.mainContext
        let today = Calendar.current.startOfDay(for: Date())
        XCTAssertEqual(err(CampaignStore.start(ctx, kind: .cut, targetKg: 85, start: today, weeks: 8, startWeightKg: 80, today: today)), .invalidTarget)
        XCTAssertNil(err(CampaignStore.start(ctx, kind: .cut, targetKg: 75, start: today, weeks: 8, startWeightKg: 80, today: today)))
        let m = try ctx.fetch(FetchDescriptor<Campaign>()).first { !$0.isDefault }!
        XCTAssertNil(err(CampaignStore.setTarget(ctx, m, kg: 72)))
        XCTAssertEqual(m.targetWeightKg, 72)
        XCTAssertEqual(err(CampaignStore.setTarget(ctx, m, kg: 90)), .invalidTarget)
    }
}
