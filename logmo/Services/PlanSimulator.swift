import Foundation

/// "What if" for a week: type calories and steps for each day and see the week's averages and where the weight would go.
/// Nothing is stored. It is a planning aid built on the maintenance estimate, and it changes no goal until the person applies it.
enum PlanSimulator {
    struct Day: Equatable { var calories: Int; var steps: Int }

    struct Result: Equatable {
        var avgCalories: Int
        var avgSteps: Int
        var avgBurn: Int                  // estimated kcal burned a day, on average
        var dayBalances: [Int]            // eaten minus burned, for each day
        var weekBalance: Int              // the sum of those
        var kgPerWeek: Double             // + gain, - loss
    }

    /// Roughly 0.04 kcal a step for a 70 kg body, scaling with weight.
    static func kcalPerStep(weightKg: Double) -> Double { 0.04 * max(weightKg, 30) / 70 }

    /// `maintenance` is what the person burns on a day with `baselineSteps` steps. More steps burn more, fewer burn less.
    static func simulate(_ days: [Day], maintenance: Int, baselineSteps: Int, weightKg: Double) -> Result? {
        guard !days.isEmpty else { return nil }
        let per = kcalPerStep(weightKg: weightKg)
        let burns = days.map { Double(maintenance) + Double($0.steps - baselineSteps) * per }
        let balances = zip(days, burns).map { Int(($0.calories.asDouble - $1).rounded()) }
        let week = balances.reduce(0, +)
        let n = Double(days.count)
        return Result(avgCalories: Int((days.map { Double($0.calories) }.reduce(0, +) / n).rounded()),
                      avgSteps: Int((days.map { Double($0.steps) }.reduce(0, +) / n).rounded()),
                      avgBurn: Int((burns.reduce(0, +) / n).rounded()),
                      dayBalances: balances, weekBalance: week,
                      kgPerWeek: Double(week) / (Maintenance.kcalPerKgPerWeekAsDaily * 7))
    }

    /// What was logged on each of the seven days of the week starting `weekStart`, for the days before `today` only
    /// (today is still being logged). nil where nothing was logged or the day isn't over.
    static func logged(_ snaps: [DaySnapshot], weekStart: Date, today: Date, calendar cal: Calendar = .current) -> [(calories: Int?, steps: Int?)] {
        let t = cal.startOfDay(for: today)
        return (0..<7).map { i in
            guard let d = cal.date(byAdding: .day, value: i, to: cal.startOfDay(for: weekStart)), d < t,
                  let s = snaps.first(where: { cal.isDate($0.date, inSameDayAs: d) }) else { return (nil, nil) }
            return ((s.calories ?? 0) > 0 ? s.calories : nil, (s.steps ?? 0) > 0 ? s.steps : nil)
        }
    }

    /// The same calories and steps on all seven days.
    static func even(calories: Int, steps: Int) -> [Day] { Array(repeating: Day(calories: calories, steps: steps), count: 7) }

    /// Whether a rate suits the campaign: a cut should lose, a bulk gain, maintenance hold.
    enum Fit: Equatable { case fits, tooSlow, tooFast, wrongWay }
    static func fit(kind: CampaignKind, kgPerWeek r: Double, weightKg: Double) -> Fit {
        let pct = r / max(weightKg, 1) * 100
        switch kind {
        case .cut: return r >= 0 ? .wrongWay : pct < -1.0 ? .tooFast : pct > -0.25 ? .tooSlow : .fits
        case .bulk: return r <= 0 ? .wrongWay : pct > 0.5 ? .tooFast : pct < 0.1 ? .tooSlow : .fits
        case .maintenance: return abs(pct) <= 0.15 ? .fits : (r > 0 ? .tooFast : .tooSlow)
        }
    }
}

private extension Int { var asDouble: Double { Double(self) } }
