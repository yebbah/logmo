import XCTest
@testable import logmo

extension WeekSuggestionTests {
    private var profile: MaintenanceProfile { MaintenanceProfile(sex: .male, age: 35, heightCm: 178, activity: .moderate) }   // about 2,700 kcal

    private func paced(_ kind: CampaignKind, _ snaps: [DaySnapshot], profile p: MaintenanceProfile? = nil, pace: SuggestionPace = .conservative,
                       measurements: [MeasureEntry] = [], goals g: GoalSet? = nil) -> WeekSummary {
        let c = CampaignInfo(number: 1, kind: kind, targetWeightKg: kind == .cut ? 76 : nil, start: day(2), plannedWeeks: 12)
        return SuggestionRules.summary(campaign: c, snaps: snaps, current: g ?? goals, window: .thisWeekSoFar, includeCycle: true, includeSick: true,
                                       today: day(22), profile: p, pace: pace, measurements: measurements, calendar: cal)
    }

    func testACutOffersAFasterPaceBelowTheConservativeOne() {
        let o = SuggestionRules.options(paced(.cut, data(), profile: profile))
        let agg = try! XCTUnwrap(o.aggressive)
        XCTAssertLessThan(agg.caloriesPerDay, o.conservative.caloriesPerDay)
        XCTAssertGreaterThanOrEqual(agg.caloriesPerDay, 1200)
        XCTAssertGreaterThanOrEqual(Double(agg.caloriesPerDay), 0.75 * 2700 - 60)                 // never more than a quarter below maintenance
        XCTAssertGreaterThanOrEqual(o.conservative.caloriesPerDay - agg.caloriesPerDay, 0)
        XCTAssertLessThanOrEqual(2100 - agg.caloriesPerDay, SuggestionRules.aggressiveStepLimit)   // one week's move is limited
        XCTAssertEqual(agg.pace, .aggressive); XCTAssertEqual(o.conservative.pace, .conservative)
        XCTAssertLessThan(agg.expectedKgPerWeek!, o.conservative.expectedKgPerWeek!)
    }

    func testThePreferredPaceDecidesTheLeadingSuggestion() {
        let s = paced(.cut, data(), profile: profile, pace: .aggressive)
        let o = SuggestionRules.options(s)
        XCTAssertEqual(SuggestionRules.baseline(s).caloriesPerDay, o.aggressive!.caloriesPerDay)
    }

    func testNoFasterPaceWithoutAnEstimateOfMaintenanceOrOnMaintenanceOrWhenSick() {
        XCTAssertNil(SuggestionRules.options(paced(.cut, data())).aggressive)                                  // no profile, under four weeks of logs
        XCTAssertTrue(SuggestionRules.options(paced(.cut, data())).aggressiveNote!.contains("maintenance"))
        let m = SuggestionRules.options(paced(.maintenance, data(weightPerDay: 0), profile: profile))
        XCTAssertNil(m.aggressive); XCTAssertTrue(m.aggressiveNote!.contains("one pace"))
        let sick = SuggestionRules.options(paced(.cut, data(sick: [20, 21]), profile: profile))
        XCTAssertNil(sick.aggressive); XCTAssertTrue(sick.aggressiveNote!.contains("sick"))
    }

    func testWhyIsPlainLanguageAndMentionsMeasurementsAsASecondOpinion() {
        let ms = [MeasureEntry(day: day(3), values: [.navel: 85.0, .chest: 97, .biceps: 33]), MeasureEntry(day: day(17), values: [.navel: 83.5, .chest: 97, .biceps: 33])]
        let p = SuggestionRules.baseline(paced(.cut, data(), profile: profile, measurements: ms))
        let why = p.why.map(\.text).joined(separator: " ")
        XCTAssertTrue(why.contains("down about 0.49 kg a week"))
        XCTAssertTrue(why.contains("waist at the navel is down 1.5 cm over 14 days"))
        XCTAssertTrue(why.contains("fat rather than muscle"))
        XCTAssertTrue(why.contains("never change goals on their own"))
        XCTAssertTrue(why.contains("above your target"))                                                  // 76 kg target
        XCTAssertFalse(p.why.isEmpty)
    }

    func testAWaistThatGrowsOnACutIsFlaggedNotCelebrated() {
        let ms = [MeasureEntry(day: day(3), values: [.navel: 85.0]), MeasureEntry(day: day(17), values: [.navel: 86.5])]
        let p = SuggestionRules.baseline(paced(.cut, data(), measurements: ms))
        XCTAssertTrue(p.why.contains { $0.kind == .warn && $0.text.contains("waist at the navel is up 1.5 cm") })
    }

    func testMeasurementsNeverMoveTheGoalsOnTheirOwn() {
        let ms = [MeasureEntry(day: day(3), values: [.navel: 85.0]), MeasureEntry(day: day(17), values: [.navel: 86.5])]
        XCTAssertEqual(SuggestionRules.baseline(paced(.cut, data(), measurements: ms)).caloriesPerDay,
                       SuggestionRules.baseline(paced(.cut, data())).caloriesPerDay)
    }
}

// MARK: - Safety limits are shown, and can be turned off

extension WeekSuggestionTests {
    private func limited(_ kind: CampaignKind, _ snaps: [DaySnapshot], off: Bool, goals g: GoalSet? = nil, pace: SuggestionPace = .conservative,
                         profile p: MaintenanceProfile? = nil) -> WeekSummary {
        let c = CampaignInfo(number: 1, kind: kind, targetWeightKg: kind == .cut ? 76 : nil, start: day(2), plannedWeeks: 12)
        return SuggestionRules.summary(campaign: c, snaps: snaps, current: g ?? goals, window: .thisWeekSoFar, includeCycle: true, includeSick: true,
                                       today: day(22), profile: p, pace: pace, limitsOff: off, calendar: cal)
    }

    func testAHoldBackBecauseOfIllnessIsListedAndOverridable() {
        let snaps = data(weightPerDay: 0, sick: [20, 21])                           // a cut that isn't moving, with two sick days
        let on = SuggestionRules.baseline(limited(.cut, snaps, off: false))
        XCTAssertEqual(on.caloriesPerDay, SuggestionRules.assess(limited(.cut, snaps, off: false)).baseCalories)
        XCTAssertTrue(on.limits.contains { $0.text.contains("held back because you were sick") && !$0.overridden })
        XCTAssertFalse(on.limitsOff)
        let off = SuggestionRules.baseline(limited(.cut, snaps, off: true))
        XCTAssertLessThan(off.caloriesPerDay, on.caloriesPerDay)                    // the cut it would otherwise hold back is shown
        XCTAssertTrue(off.limits.contains { $0.overridden && $0.text.contains("sick") })
        XCTAssertTrue(off.limitsOff)
    }

    func testTheCalorieFloorStopsALowerTargetUnlessOffAndThenOnly800Stays() {
        var g = goals; g.caloriesWeekly = 1250 * 7                                  // already near the floor (and low)
        let snaps = data(weightPerDay: 0, calories: 1250)
        let on = SuggestionRules.baseline(limited(.cut, snaps, off: false, goals: g))
        XCTAssertEqual(on.caloriesPerDay, 1250)
        XCTAssertTrue(on.limits.contains { $0.text.contains("already low") })
        let off = SuggestionRules.baseline(limited(.cut, snaps, off: true, goals: g))
        XCTAssertLessThan(off.caloriesPerDay, 1250)
        XCTAssertGreaterThanOrEqual(off.caloriesPerDay, SuggestionRules.absoluteCalorieFloor)
        var tiny = goals; tiny.caloriesWeekly = 850 * 7
        let floor = SuggestionRules.baseline(limited(.cut, data(weightPerDay: 0, calories: 850), off: true, goals: tiny))
        XCTAssertGreaterThanOrEqual(floor.caloriesPerDay, SuggestionRules.absoluteCalorieFloor)
    }

    func testTheFasterPaceSaysWhereItWasCappedAndOffLiftsTheCap() {
        let p = MaintenanceProfile(sex: .male, age: 35, heightCm: 178, activity: .moderate)
        let on = SuggestionRules.options(limited(.cut, data(), off: false, pace: .aggressive, profile: p))
        let off = SuggestionRules.options(limited(.cut, data(), off: true, pace: .aggressive, profile: p))
        if let a = on.aggressive, let b = off.aggressive {
            XCTAssertLessThanOrEqual(abs(a.caloriesPerDay - 2100), SuggestionRules.aggressiveStepLimit)
            XCTAssertLessThanOrEqual(b.caloriesPerDay, a.caloriesPerDay)
            XCTAssertTrue(a.limits.allSatisfy { !$0.overridden })
        }
    }

    func testTheLimitsReachTheModelsFacts() {
        let s = limited(.cut, data(weightPerDay: 0, sick: [20, 21]), off: true)
        let f = AIAdvisor.facts(s, SuggestionRules.assess(s))
        XCTAssertTrue(f.contains("safety limits: turned off"))
        XCTAssertTrue(f.contains("(overridden)"))
        let s2 = limited(.cut, data(weightPerDay: 0, sick: [20, 21]), off: false)
        XCTAssertTrue(AIAdvisor.facts(s2, SuggestionRules.assess(s2)).contains("safety limits: on"))
    }
}
