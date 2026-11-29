import Foundation

/// Where the weight trend is heading against a campaign's target weight: all calculated from the trend, never a promise.
struct TargetProjection: Equatable {
    enum State: Equatable { case reached, onCourse, short, wrongWay }
    var state: State
    var weeksToTarget: Int?        // at the current weekly trend (nil when it isn't heading there)
    var weeksLeft: Int?            // weeks of the campaign still ahead
    var kgShortAtEnd: Double?      // how far from the target the trend would still be when the campaign ends (state == .short)

    /// `gapKg`: trend weight minus target (positive = above it). `ratePerWeek`: the trend's change per week in kg.
    /// Only cuts and bulks have a direction to head in.
    static func make(kind: CampaignKind, gapKg: Double?, ratePerWeek: Double?, weeksLeft: Int?) -> TargetProjection? {
        guard kind != .maintenance, let gap = gapKg else { return nil }
        if abs(gap) < 0.1 { return .init(state: .reached, weeksToTarget: nil, weeksLeft: weeksLeft, kgShortAtEnd: nil) }
        // A cut should have the trend above its target, a bulk below. On the wrong side there is nothing to project.
        guard (kind == .cut && gap > 0) || (kind == .bulk && gap < 0) else { return .init(state: .reached, weeksToTarget: nil, weeksLeft: weeksLeft, kgShortAtEnd: nil) }
        guard let rate = ratePerWeek, abs(rate) >= 0.02, rate * (-gap) > 0 else {
            return .init(state: .wrongWay, weeksToTarget: nil, weeksLeft: weeksLeft, kgShortAtEnd: nil)
        }
        let weeks = Int((abs(gap) / abs(rate)).rounded(.up))
        guard let left = weeksLeft else { return .init(state: .onCourse, weeksToTarget: weeks, weeksLeft: nil, kgShortAtEnd: nil) }
        if weeks <= left { return .init(state: .onCourse, weeksToTarget: weeks, weeksLeft: left, kgShortAtEnd: nil) }
        return .init(state: .short, weeksToTarget: weeks, weeksLeft: left, kgShortAtEnd: abs(gap) - abs(rate) * Double(left))
    }

    /// Whole weeks of the campaign still ahead after `day` (0 once it is over); nil for an open-ended campaign.
    static func weeksLeft(_ c: CampaignInfo, after day: Date, calendar cal: Calendar = .current) -> Int? {
        guard let w = c.plannedWeeks else { return nil }
        let lastDay = cal.date(byAdding: .day, value: w * 7 - 1, to: cal.startOfDay(for: c.start))!
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: day), to: lastDay).day ?? 0
        return max(0, Int((Double(days) / 7).rounded(.up)))
    }

    /// One plain sentence; `wt` words a weight in the person's unit.
    func sentence(targetKg: Double, wt: (Double) -> String) -> String {
        switch state {
        case .reached: return "You're at your \(wt(targetKg)) target."
        case .onCourse:
            let w = weeksToTarget ?? 0
            return "At this pace you'd reach your \(wt(targetKg)) target in about \(w) \(w == 1 ? "week" : "weeks")" + (weeksLeft != nil ? ", before the campaign ends." : ".")
        case .short:
            return "At this pace you'd still be about \(wt(kgShortAtEnd ?? 0)) from your \(wt(targetKg)) target when the campaign ends. A faster pace or a longer campaign would close that."
        case .wrongWay:
            return "Your trend isn't moving toward your \(wt(targetKg)) target yet."
        }
    }
}
