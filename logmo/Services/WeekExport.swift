import Foundation

/// What the person chooses when they share their week with an AI assistant.
struct WeekExportOptions: Equatable {
    enum Style: String, CaseIterable, Identifiable {
        case coach, blunt, supportive, numbers
        var id: String { rawValue }
        var title: String {
            switch self {
            case .coach: "Coach"
            case .blunt: "Blunt"
            case .supportive: "Supportive"
            case .numbers: "Numbers only"
            }
        }
        /// How the assistant should speak and what role it takes.
        var role: String {
            switch self {
            case .coach: "You are an experienced nutrition and strength coach reviewing my week."
            case .blunt: "You are a no-nonsense coach. Be direct and specific; skip the encouragement and the padding."
            case .supportive: "You are a warm, encouraging coach. Be honest, but lead with what went well and frame problems as things to adjust."
            case .numbers: "You are an analyst. Stick to what the numbers show; no motivation, no general advice."
            }
        }
    }

    var style: Style = .coach
    var weeks: Int = 4                  // this week and the ones before it
    var includeRecovery = true          // Health's sleep hours, resting heart rate and HRV
    var includeCycle = false            // period days: sensitive, so off unless chosen
    var includeNotes = true             // the person's own notes and priorities, and their daily remarks
}

/// The week (and the weeks before it) as plain Markdown, to paste into any AI assistant. Pure text, so numbers arrive exactly as logged.
enum WeekExport {
    static func text(campaign c: CampaignInfo, snaps: [DaySnapshot], timeline: GoalTimeline, trend: [TrendPoint], maintenance: MaintenanceEstimate?,
                     measurements: [MeasureEntry], notes: [WeekNoteInfo], week ws: Date, today: Date, required: Set<Tracker>,
                     useLb: Bool, smoothingDays: Int = 16, options o: WeekExportOptions, calendar cal: Calendar = .current) -> String {
        let t = cal.startOfDay(for: today)
        let ws = Metrics.weekStart(of: ws, calendar: cal)
        let map = Dictionary(snaps.map { (cal.startOfDay(for: $0.date), $0) }, uniquingKeysWith: { a, _ in a })
        let unit = useLb ? "lb" : "kg"
        func wt(_ kg: Double) -> String { String(format: "%.2f", useLb ? kg * 2.20462 : kg) }
        func wtDelta(_ kg: Double) -> String { String(format: "%+.2f", useLb ? kg * 2.20462 : kg) }
        func clean(_ s: String) -> String { s.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "|", with: "/").trimmingCharacters(in: .whitespaces) }
        func avg(_ xs: [Int]) -> Double? { xs.isEmpty ? nil : Double(xs.reduce(0, +)) / Double(xs.count) }
        func n(_ v: Double?) -> String { v.map { Int($0.rounded()).formatted(.number.grouping(.never)) } ?? "–" }
        func i(_ v: Int?) -> String { v.map(String.init) ?? "–" }
        func d1(_ v: Double?) -> String { v.map { String(format: "%.1f", $0) } ?? "–" }
        let dayFmt = Date.FormatStyle(calendar: cal).weekday(.abbreviated).day().month(.abbreviated)
        let rangeFmt = Date.FormatStyle(calendar: cal).day().month(.abbreviated)

        // The weeks to cover, oldest first, never before the campaign began or after today.
        var starts: [Date] = []
        for k in stride(from: max(1, o.weeks) - 1, through: 0, by: -1) {
            let s = cal.date(byAdding: .day, value: -7 * k, to: ws)!
            if cal.date(byAdding: .day, value: 6, to: s)! >= c.start && s <= t { starts.append(s) }
        }
        if starts.isEmpty { starts = [ws] }

        func days(_ s: Date) -> [Date] {
            let from = max(s, c.start)
            let to = min(cal.date(byAdding: .day, value: 6, to: s)!, CampaignRules.lastDay(c, calendar: cal) ?? .distantFuture, t)
            var out: [Date] = [], d = from
            while d <= to { out.append(d); d = cal.date(byAdding: .day, value: 1, to: d)! }
            return out
        }
        func goalsFor(_ s: Date) -> GoalSet? { timeline.goals(forWeekStarting: s, calendar: cal) ?? days(s).last.flatMap { timeline.goals(forDay: $0, calendar: cal) } }
        let rows = Metrics.weeklyTrendRows(trend, from: cal.date(byAdding: .day, value: -7, to: starts[0])!, through: t, limit: 520, calendar: cal)
        let trendRow = Dictionary(rows.map { ($0.weekStart, $0) }, uniquingKeysWith: { a, _ in a })

        var out: [String] = []

        // 1. The ask.
        out.append("""
        \(o.style.role)

        Below is my data from logmo, my tracking app: this week and the \(starts.count - 1) week\(starts.count == 2 ? "" : "s") before it, oldest first. \
        Assess the most recent week against my goals and against the weeks before it. Tell me what worked, what didn't, what is most likely behind it, \
        and what to change next week (calories, steps, training, recovery). Use only this data. A dash (–) means not logged, never zero. \
        Say plainly where there is too little data to conclude. If one answer from me would change your advice, ask (at most three questions).
        """)

        // 2. Context.
        let thisStart = starts.last!
        var ctx = ["## Context",
                   "- Campaign: \(c.name)" + (c.name.contains(c.kind.title) ? "" : " (\(c.kind.title))") + ", week \(CampaignRules.weekNumber(c, today: thisStart, calendar: cal))" + (c.plannedWeeks.map { " of \($0)" } ?? ""),
                   "- Weeks shown: \(starts.first!.formatted(rangeFmt)) to \(days(thisStart).last.map { $0.formatted(rangeFmt) } ?? thisStart.formatted(rangeFmt))" + (days(thisStart).count < 7 ? " (the latest week is still in progress: \(days(thisStart).count) day\(days(thisStart).count == 1 ? "" : "s") so far)" : "")]
        let band = SuggestionRules.targetBand(c.kind)
        ctx.append("- Aim: weight trend moving \(String(format: "%+.2f", band.lowerBound))% to \(String(format: "%+.2f", band.upperBound))% of body weight per week")
        if let g = c.targetWeightKg { ctx.append("- Target weight: \(wt(g)) \(unit)") }
        if let g = c.startWeightKg { ctx.append("- Weight at campaign start: \(wt(g)) \(unit)") }
        if let last = trend.last(where: { cal.startOfDay(for: $0.date) <= t }) { ctx.append("- Current trend weight: \(wt(last.trendKg)) \(unit)") }
        if !c.trackWeight { ctx.append("- This campaign does not require daily weigh-ins") }
        if c.countRuns { ctx.append("- Runs count as workouts in this campaign") }
        if let m = maintenance { ctx.append("- Estimated maintenance: about \(m.kcalPerDay.formatted(.number.grouping(.never))) kcal/day" + (m.source == .trend ? " (from my weight trend and intake; confidence \(m.confidence.title.lowercased()))" : " (a formula estimate, a rough starting point)")) }
        ctx.append("- Weights are in \(unit). \"Trend\" is a smoothed weight (\(smoothingDays)-day average) that ignores day-to-day water swings; use it, not single weigh-ins, to judge progress.")
        out.append(ctx.joined(separator: "\n"))

        // 3. Goals for the latest week.
        if let g = goalsFor(thisStart) {
            var gl = ["## Goals for the latest week"]
            if let k = g.caloriesWeekly { gl.append("- Calories: \((k).formatted(.number.grouping(.never))) per week (\(Int((Double(k) / 7).rounded())) a day on average), \(g.caloriesAtOrUnder ? "at or under" : "at least"). Judged on the week's total, not each day.") }
            if let p = g.proteinDaily { gl.append("- Protein: \(p) g every day") }
            if let s = g.stepsDaily { gl.append("- Steps: \(s.formatted(.number.grouping(.never))) " + (g.stepsIsWeeklyAverage ? "a day on average over the week" : "every day")) }
            if let w = g.waterDailyMl { gl.append("- Water: \(w) ml every day") }
            if let w = g.workoutDaysWeekly { gl.append("- Workout days: \(w) a week") }
            if let cb = g.carbsDaily { gl.append("- Carbs: about \(cb) g a day (guide only)") }
            if let f = g.fatDaily { gl.append("- Fat: about \(f) g a day (guide only)") }
            if gl.count > 1 { out.append(gl.joined(separator: "\n")) }
        }

        // 4. The weeks side by side.
        let showRuns = c.countRuns
        var hdr = ["Week", "Days", "Trend change", "Trend end", "Avg weigh-in", "kcal/day", "Protein g", "Steps/day", "Water ml", "Workout days", "Strength min"]
        if showRuns { hdr.append("Run min") }
        hdr += ["Days complied", "Week's goals"]
        var table = ["## The weeks side by side", "| " + hdr.joined(separator: " | ") + " |", "|" + hdr.map { _ in "---" }.joined(separator: "|") + "|"]
        for s in starts {
            let ds = days(s), cur = ds.compactMap { map[$0] }
            let tr = trendRow[s]
            let weighIns = cur.compactMap(\.weightKg)
            let strength = cur.compactMap(\.strengthMinutes).reduce(0, +), run = cur.compactMap(\.runMinutes).reduce(0, +)
            let workouts = cur.filter { $0.ratings["performance"] != nil }.count
            let strip = ds.isEmpty ? [] : Metrics.complianceStrip(snaps, from: ds.first!, to: ds.last!, today: t, required: required, timeline: timeline, calendar: cal)
            let outcome = Metrics.weeklyOutcome(snaps, weekStart: s, goals: timeline.goals(forWeekStarting: s, calendar: cal), today: t, calendar: cal)
            var r = ["\(s.formatted(rangeFmt))" + (s == thisStart ? " (latest)" : ""), "\(ds.count)",
                     tr?.changeKg.map { "\(wtDelta($0)) \(unit)" } ?? "–", tr.map { wt($0.trendKg) } ?? "–",
                     weighIns.isEmpty ? "–" : "\(wt(weighIns.reduce(0, +) / Double(weighIns.count))) (\(weighIns.count)×)",
                     n(avg(cur.compactMap(\.calories))), n(avg(cur.compactMap(\.proteinG))), n(avg(cur.compactMap(\.steps))), n(avg(cur.compactMap(\.waterMl))),
                     "\(workouts)", strength > 0 ? "\(strength)" : "–"]
            if showRuns { r.append(run > 0 ? "\(run)" : "–") }
            r += ["\(strip.filter { $0 == .complied }.count) of \(ds.count)", outcome == .met ? "met" : (outcome == .missed ? "missed" : (outcome == .inProgress ? "in progress" : "none set"))]
            table.append("| " + r.joined(separator: " | ") + " |")
        }
        out.append(table.joined(separator: "\n"))

        // Check-in averages per week.
        let ratingList = Rating.allCases
        var rt = ["## How I felt: weekly averages (1 to 5)", "| Week | " + ratingList.map(\.title).joined(separator: " | ") + " |", "|---|" + ratingList.map { _ in "---" }.joined(separator: "|") + "|"]
        for s in starts {
            let cur = days(s).compactMap { map[$0] }
            rt.append("| \(s.formatted(rangeFmt)) | " + ratingList.map { r in d1(avg(cur.compactMap { $0.ratings[r.rawValue] })) }.joined(separator: " | ") + " |")
        }
        rt.append(ratingNote)
        out.append(rt.joined(separator: "\n"))

        // 5. Day by day, every week.
        for s in starts {
            let ds = days(s)
            guard !ds.isEmpty else { continue }
            var cols = ["Day", "Weight", "kcal", "Protein", "Carbs", "Fat", "Water", "Steps", "Workout", "Sleep", "Fatigue", "Stress", "Hunger", "Appetite", "Soreness"]
            if o.includeRecovery { cols += ["Sleep h", "Rest HR", "HRV"] }
            if o.includeCycle { cols.append("Period") }
            cols.append("Day judged")
            if o.includeNotes { cols.append("My note") }
            var tb = ["## Day by day: week of \(s.formatted(rangeFmt))" + (s == thisStart ? " (latest)" : ""), "| " + cols.joined(separator: " | ") + " |", "|" + cols.map { _ in "---" }.joined(separator: "|") + "|"]
            for d in ds {
                let x = map[d]
                var workout: [String] = []
                if let p = x?.ratings["performance"] { workout.append("rated \(p)") } else if x?.performanceNA == true { workout.append("rest day") }
                if let m = x?.strengthMinutes, m > 0 { workout.append("\(m) min strength") }
                if c.countRuns, let m = x?.runMinutes, m > 0 { workout.append("\(m) min run") }
                var r = [d.formatted(dayFmt), x?.weightKg.map(wt) ?? "–", i(x?.calories), i(x?.proteinG), i(x?.carbsG), i(x?.fatG), i(x?.waterMl), i(x?.steps),
                         workout.isEmpty ? "–" : workout.joined(separator: ", ")]
                for k in ["sleep", "fatigue", "stress", "hunger", "appetite", "soreness"] { r.append(i(x?.ratings[k])) }
                if o.includeRecovery { r += [x?.sleepMinutes.map { String(format: "%.1f", Double($0) / 60) } ?? "–", i(x?.restingHR), i(x?.hrv)] }
                if o.includeCycle { r.append(x?.onPeriod == true ? "yes" : "–") }
                let why = Metrics.dayMissReasons(snaps, day: d, today: t, required: required, goals: timeline.goals(forDay: d, calendar: cal), calendar: cal)
                r.append(d == t && !why.isEmpty ? "open: " + clean(why.joined(separator: "; ")) : (why.isEmpty ? "complied" : "missed: " + clean(why.joined(separator: "; "))))
                if o.includeNotes { r.append(x?.remark.map(clean) ?? "") }
                tb.append("| " + r.joined(separator: " | ") + " |")
            }
            out.append(tb.joined(separator: "\n"))
        }
        out.append("A day is \"complied\" when everything I require is fully logged and its daily goals (protein, daily steps, water) are met. The week's calorie, steps-average and workout goals are judged for the week as a whole, not for single days.")

        // 6. Measurements.
        let mine = MeasureRules.entries(measurements, in: c, through: t, calendar: cal).suffix(3)
        if !mine.isEmpty {
            var ms = ["## Body measurements (cm), latest readings"]
            for e in mine { ms.append("- \(e.day.formatted(rangeFmt)): " + MeasureSite.allCases.compactMap { s in e.values[s].map { "\(s.short.lowercased()) \(String(format: "%.1f", $0))" } }.joined(separator: ", ")) }
            out.append(ms.joined(separator: "\n"))
        }

        // 7. My own words.
        if o.includeNotes {
            var nt: [String] = []
            for s in starts {
                if let note = WeekNoteRules.note(notes, campaignID: c.id, week: s, calendar: cal) { nt.append("- Week of \(s.formatted(rangeFmt)), how it went: \"\(clean(note))\"") }
            }
            if let p = WeekNoteRules.weekPriority(notes, campaignID: c.id, week: thisStart, today: t, calendar: cal) { nt.append("- What I said mattered most for the latest week: \"\(clean(p))\"") }
            if !nt.isEmpty { out.append((["## My own notes"] + nt).joined(separator: "\n")) }
        }

        out.append("Please start with a one-paragraph verdict on the latest week, then list what to change next week in order of importance.")
        return out.joined(separator: "\n\n")
    }

    private static var ratingNote: String {
        "Ratings are 1 to 5. Better when higher: " + Rating.allCases.filter { $0.betterWhen == .higher }.map { $0.title.lowercased() }.joined(separator: ", ")
            + ". Better when lower: " + Rating.allCases.filter { $0.betterWhen == .lower }.map { $0.title.lowercased() }.joined(separator: ", ") + "."
    }
}
