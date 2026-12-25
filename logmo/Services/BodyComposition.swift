import Foundation

/// Weight, lean mass and fat mass from the logs, for the body composition charts. Apple Health has no muscle mass, so
/// lean mass stands in for it; fat mass is body fat % times the weight of that day (the weigh-in, else the trend).
enum BodyComposition {
    struct Reading: Equatable {
        var date: Date
        var weightKg: Double?
        var fatPercent: Double?
        var leanKg: Double?
        var onPeriod = false
        var isSick = false
    }
    struct Point: Equatable, Identifiable {
        var date: Date
        var kg: Double
        var onPeriod = false          // weigh-in dots only
        var isSick = false
        var id: Date { date }
    }
    struct Series: Equatable {
        var weight: [Point] = []      // the weight trend
        var weighIns: [Point] = []    // the weigh-ins themselves
        var lean: [Point] = []
        var fat: [Point] = []
        var hasBody: Bool { !lean.isEmpty || !fat.isEmpty }
    }

    /// The three series between `from` and `to` (inclusive), in kg.
    static func series(readings: [Reading], trend: [TrendPoint], from: Date, to: Date, calendar cal: Calendar = .current) -> Series {
        let lo = cal.startOfDay(for: from), hi = cal.startOfDay(for: to)
        let trendByDay = Dictionary(trend.map { (cal.startOfDay(for: $0.date), $0.trendKg) }, uniquingKeysWith: { a, _ in a })
        var s = Series()
        s.weight = trend.filter { cal.startOfDay(for: $0.date) >= lo && cal.startOfDay(for: $0.date) <= hi }
            .map { Point(date: cal.startOfDay(for: $0.date), kg: $0.trendKg) }
        for r in readings.sorted(by: { $0.date < $1.date }) {
            let d = cal.startOfDay(for: r.date)
            guard d >= lo && d <= hi else { continue }
            if let w = r.weightKg { s.weighIns.append(Point(date: d, kg: w, onPeriod: r.onPeriod, isSick: r.isSick)) }
            if let l = r.leanKg { s.lean.append(Point(date: d, kg: l)) }
            if let f = r.fatPercent, let w = r.weightKg ?? trendByDay[d] { s.fat.append(Point(date: d, kg: f / 100 * w)) }
        }
        return s
    }

    /// The weigh-ins as change from the first trend point, so each dot sits against the trend line it belongs to.
    static func weighInChanges(_ s: Series) -> [Point] {
        guard let base = s.weight.first?.kg else { return [] }
        return s.weighIns.map { Point(date: $0.date, kg: $0.kg - base, onPeriod: $0.onPeriod, isSick: $0.isSick) }
    }

    /// Each point minus the first one: how far the line has moved since it began.
    static func changes(_ pts: [Point]) -> [Point] {
        guard let first = pts.first?.kg else { return [] }
        return pts.map { Point(date: $0.date, kg: $0.kg - first) }
    }
}
