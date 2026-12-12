import Foundation

/// Draws a weight line on a chart whose own axes are steps and calories. The weight gets its own scale, stretched over most of the
/// chart's height, so its rise and fall can be read against the bars; the real values are written beside the chart.
enum WeightOverlay {
    /// The weights the line covers, padded so a small wobble isn't blown up: at least half a kilo of spread.
    static func range(_ kgs: [Double]) -> (lo: Double, hi: Double)? {
        guard let mn = kgs.min(), let mx = kgs.max() else { return nil }
        let spread = max(mx - mn, 0.5)
        let mid = (mx + mn) / 2
        return (mid - spread / 2, mid + spread / 2)
    }

    /// Where a weight sits on the chart's vertical axis (0 to `yMax`): between 8% and 92% of the height.
    static func position(_ kg: Double, in r: (lo: Double, hi: Double), yMax: Double) -> Double {
        yMax * (0.08 + 0.84 * (kg - r.lo) / (r.hi - r.lo))
    }

    /// How much the trend moved over the `days` ending at `end`, from the points given; nil unless both ends exist.
    static func change(_ trend: [TrendPoint], end: Date, days: Int, calendar cal: Calendar = .current) -> Double? {
        let e = cal.startOfDay(for: end)
        let s = cal.date(byAdding: .day, value: -days, to: e)!
        guard let a = trend.first(where: { cal.isDate($0.date, inSameDayAs: s) }), let b = trend.first(where: { cal.isDate($0.date, inSameDayAs: e) }) else { return nil }
        return b.trendKg - a.trendKg
    }
}
