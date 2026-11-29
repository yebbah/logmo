import Foundation

/// A campaign's story in a few sentences, worked out from its weekly performance and the notes the person wrote.
/// Everything is calculated from the logs each time; nothing is stored, and no goal changes.
struct CampaignStory: Equatable {
    struct Notable: Equatable, Identifiable {
        var id: String
        var label: String          // "Week 4 note" or "Week 4 · Saturday 22 Nov"
        var text: String
        var isWeekNote: Bool
    }
    var headline: String           // the result in one sentence
    var points: [String]           // the weeks that stood out, weekly goals, consistency
    var notable: [Notable]         // the person's own words, weekly notes first
}

enum CampaignStoryRules {
    static let maxNotable = 6

    /// `weeks`: the campaign's plan rows (see Insights.weeklyPlan). `report`: its look-back figures.
    static func summary(campaign c: CampaignInfo, report r: CampaignReport, weeks: [WeekPlanRow], weekNotes: [WeekNoteInfo],
                        snaps: [DaySnapshot], today: Date, useLb: Bool = false, calendar cal: Calendar = .current) -> CampaignStory? {
        guard r.started else { return nil }
        func wt(_ kg: Double) -> String { useLb ? String(format: "%.1f lb", kg * 2.20462) : String(format: "%.1f kg", kg) }
        func signed(_ kg: Double) -> String { useLb ? String(format: "%+.1f lb", kg * 2.20462) : String(format: "%+.1f kg", kg) }
        func num(_ ws: Date) -> Int { CampaignRules.weekNumber(c, today: ws, calendar: cal) }
        let begun = weeks.filter { $0.phase != .future }
        let finished = begun.filter { $0.phase == .past && $0.days > 0 }
        let span = c.end == nil ? "so far, over \(r.days) days" : "over \(r.days) days"

        // The result.
        var head: String
        if let a = r.startTrendKg, let b = r.endTrendKg, let ch = r.changeKg {
            head = "Your weight trend moved \(signed(ch)) \(span), from \(wt(a)) to \(wt(b))."
            if let t = c.targetWeightKg, c.kind != .maintenance {
                let gap = b - t
                if abs(gap) < 0.1 || (c.kind == .cut && gap < 0) || (c.kind == .bulk && gap > 0) { head += " You reached your \(wt(t)) target." }
                else { head += " That leaves \(wt(abs(gap))) to your \(wt(t)) target." }
            }
        } else {
            head = "There aren't enough weigh-ins to say how your weight moved \(span)."
        }

        // The weeks that stood out.
        var points: [String] = []
        if r.weeklyGoals > 0 { points.append("Weekly goals were met in \(r.weeklyGoalsMet) of \(r.weeklyGoals) finished weeks.") }
        points.append("You complied with the daily goals on \(r.compliance.compliedDays) of \(r.compliance.windowDays) days (\(Int((r.compliance.rate * 100).rounded()))%).")
        var highlighted: Set<Date> = []
        let judged = finished.filter { $0.days >= 3 }
        if judged.count >= 2 {
            func rate(_ w: WeekPlanRow) -> Double { Double(w.compliedDays) / Double(max(w.days, 1)) }
            if let best = judged.max(by: { rate($0) < rate($1) }), let worst = judged.min(by: { rate($0) < rate($1) }), rate(best) > rate(worst) {
                points.append("Week \(num(best.weekStart)) was the strongest (\(best.compliedDays) of \(best.days) days complied); week \(num(worst.weekStart)) the hardest (\(worst.compliedDays) of \(worst.days))" + (worst.reason.map { ": \($0)." } ?? "."))
                highlighted.insert(best.weekStart); highlighted.insert(worst.weekStart)
            }
        }
        let moves = begun.compactMap { w in w.trendChangeKg.map { (w, $0) } }
        if moves.count >= 2, let big = moves.max(by: { abs($0.1) < abs($1.1) }), abs(big.1) >= 0.05 {
            points.append("The biggest weekly move in the trend was in week \(num(big.0.weekStart)) (\(signed(big.1))).")
            highlighted.insert(big.0.weekStart)
        }

        // The person's own words: weekly notes first, then the day remarks from the weeks above, then the most recent.
        var notable: [CampaignStory.Notable] = []
        let notes = weekNotes.filter { $0.campaignID == c.id }.compactMap { n -> (Date, String)? in
            WeekNoteRules.clean(n.text).map { (cal.startOfDay(for: n.weekStart), $0) }
        }.sorted { $0.0 > $1.0 }
        for (ws, t) in notes.prefix(maxNotable) { notable.append(.init(id: "w\(ws.timeIntervalSince1970)", label: "Week \(num(ws)) note", text: t, isWeekNote: true)) }
        let end = min(c.end ?? today, today)
        let days = snaps.compactMap { s -> (Date, String)? in
            let d = cal.startOfDay(for: s.date)
            guard d >= c.start, d <= end, let t = s.remark.flatMap(RemarkRules.clean) else { return nil }
            return (d, t)
        }.sorted {
            let a = highlighted.contains(Metrics.weekStart(of: $0.0, calendar: cal)), b = highlighted.contains(Metrics.weekStart(of: $1.0, calendar: cal))
            return a != b ? a : $0.0 > $1.0
        }
        let f = DateFormatter(); f.calendar = cal; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "EEEE d MMM"
        for (d, t) in days.prefix(max(0, maxNotable - notable.count)) {
            notable.append(.init(id: "d\(d.timeIntervalSince1970)", label: "Week \(num(Metrics.weekStart(of: d, calendar: cal))) · \(f.string(from: d))", text: t, isWeekNote: false))
        }
        return CampaignStory(headline: head, points: points, notable: notable)
    }
}
