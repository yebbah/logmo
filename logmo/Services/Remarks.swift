import Foundation

/// A note the person wrote about a day, kept as context for the weekly review and suggestion. It never moves a goal.
struct DayRemark: Equatable {
    var day: Date
    var text: String
}

enum RemarkRules {
    static let maxLength = 280

    /// Trimmed and cut to the limit; nil when there is nothing left.
    static func clean(_ text: String) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : String(t.prefix(maxLength))
    }

    /// The remarks written on the days from `from` to `to`, oldest first.
    static func remarks(_ snaps: [DaySnapshot], from: Date, to: Date, calendar cal: Calendar = .current) -> [DayRemark] {
        snaps.compactMap { s -> DayRemark? in
            let d = cal.startOfDay(for: s.date)
            guard d >= from, d <= to, let r = s.remark.flatMap(clean) else { return nil }
            return DayRemark(day: d, text: r)
        }
        .sorted { $0.day < $1.day }
    }

    static func weekday(_ d: Date, calendar cal: Calendar = .current) -> String {
        let f = DateFormatter(); f.calendar = cal; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "EEEE"
        return f.string(from: d)
    }

    // MARK: Outliers

    private static func median(_ v: [Double]) -> Double? {
        guard !v.isEmpty else { return nil }
        let s = v.sorted(), m = s.count / 2
        return s.count % 2 == 1 ? s[m] : (s[m - 1] + s[m]) / 2
    }

    /// Why this day's numbers stand out from the person's usual, in plain words, for the prompt on the Log screen. Empty when nothing does.
    /// Low readings are only judged for a finished day (today is still being logged); high ones at any time.
    /// `history` is the days before this one (the last 28 are used); `goals` are the day's goals.
    static func outliers(steps: Int?, waterMl: Int?, calories: Int?, weightKg: Double?, isToday: Bool, history: [DaySnapshot],
                         goals: GoalSet?, day: Date, useLb: Bool = false, calendar cal: Calendar = .current) -> [String] {
        let d = cal.startOfDay(for: day)
        let from = cal.date(byAdding: .day, value: -28, to: d)!
        let past = history.filter { cal.startOfDay(for: $0.date) < d && cal.startOfDay(for: $0.date) >= from }
        var out: [String] = []
        func num(_ v: Int) -> String { v.formatted(.number.grouping(.automatic)) }

        if let steps, steps > 0 {
            let usual = median(past.compactMap { $0.steps.map(Double.init) }.filter { $0 > 0 }).flatMap { past.compactMap(\.steps).count >= 5 ? $0 : nil }
                ?? goals?.stepsDaily.map(Double.init)
            if let u = usual, u > 0 {
                if !isToday, Double(steps) < 0.5 * u { out.append("Steps were unusually low (\(num(steps)) against about \(num(Int(u.rounded()))) a day).") }
                else if Double(steps) > 1.6 * u, Double(steps) - u > 4000 { out.append("Steps were unusually high (\(num(steps)) against about \(num(Int(u.rounded()))) a day).") }
            }
        }
        if let w = waterMl, w > 0, !isToday, let g = goals?.waterDailyMl, g > 0, Double(w) < 0.5 * Double(g) {
            out.append("Water was low (\(num(w)) ml against a goal of \(num(g)) ml).")
        }
        if let c = calories, c > 0 {
            let usual = goals?.caloriesWeekly.map { Double($0) / 7 }
                ?? median(past.compactMap { $0.calories.map(Double.init) }.filter { $0 > 0 }).flatMap { past.compactMap(\.calories).count >= 5 ? $0 : nil }
            if let u = usual, u > 0 {
                if Double(c) > 1.3 * u, Double(c) - u > 400 { out.append("Calories were well over your usual (\(num(c)) against about \(num(Int(u.rounded()))) a day).") }
                else if !isToday, c >= 300, Double(c) < 0.6 * u { out.append("Calories were well under your usual (\(num(c)) against about \(num(Int(u.rounded()))) a day).") }
            }
        }
        if let kg = weightKg {
            let recent = past.filter { cal.startOfDay(for: $0.date) >= cal.date(byAdding: .day, value: -7, to: d)! }.compactMap(\.weightKg)
            if recent.count >= 3, let m = median(recent), abs(kg - m) >= 1.5 {
                let diff = abs(kg - m) * (useLb ? 2.20462 : 1)
                out.append(String(format: "Your weight is %.1f %@ %@ your weigh-ins this past week.", diff, useLb ? "lb" : "kg", kg > m ? "above" : "below"))
            }
        }
        return out
    }
}
