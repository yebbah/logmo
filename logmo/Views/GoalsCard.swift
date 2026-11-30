import SwiftUI

/// The goals section of the Dashboard tab. For the campaign running today it is live: today's
/// daily goals and this week's calories, with a button to edit. For a past campaign it
/// summarises how that campaign's goals went.
struct GoalsCard: View {
    @Environment(\.theme) private var theme
    let campaign: CampaignInfo
    let snaps: [DaySnapshot]
    let timeline: GoalTimeline
    let explicitWeeks: Set<Date>          // the Mondays the user set or confirmed
    let onEdit: () -> Void
    let onPlan: () -> Void
    var onSuggest: (() -> Void)? = nil     // "Suggest next week", only for a campaign that is running
    var onReview: (() -> Void)? = nil      // "Review" the week, only for a campaign that is running
    var weekNotes: [WeekNoteInfo] = []     // the person's notes, for this week's priority

    private var cal: Calendar { .current }
    private var today: Date { cal.startOfDay(for: Date()) }
    private var live: Bool { CampaignRules.contains(campaign, day: today) }
    private var upcoming: Bool { CampaignRules.isUpcoming(campaign, today: today) }

    var body: some View {
        Card(title: live ? "Goals" : (upcoming ? "Goals for this campaign" : "Goals in this campaign"), trailing: {
            if live && !explicitWeeks.contains(Metrics.weekStart(of: today)) && timeline.goals(forDay: today) != nil {
                Text("Carried over").font(.caption2.weight(.semibold)).foregroundStyle(theme.warn)
                    .padding(.horizontal, 8).padding(.vertical, 3).background(theme.warn.opacity(0.14), in: Capsule())
            }
        }) {
            Text(CampaignRules.titleWithPeriod(campaign, today: today)).font(.caption).foregroundStyle(theme.muted)
            if live { liveBody } else if upcoming { upcomingBody } else { summaryBody }
        }
    }

    // MARK: Upcoming

    @ViewBuilder private var upcomingBody: some View {
        if let g = timeline.goals(forDay: campaign.start) {
            if let c = g.caloriesWeekly { summaryLine("Calories per day (weekly average)", "\((Double(c) / 7).rounded().formatted()) kcal, \(g.caloriesAtOrUnder ? "at or under" : "at or over")") }
            if let p = g.proteinDaily { summaryLine("Protein per day", "\(p) g") }
            if let s = g.stepsDaily { summaryLine(g.stepsIsWeeklyAverage ? "Steps, weekly average" : "Steps per day", s.formatted()) }
            if let w = g.waterDailyMl { summaryLine("Water per day", "\(w.formatted()) ml") }
            if let n = g.workoutDaysWeekly { summaryLine("Workout days per week", "\(n)") }
        } else {
            Text("No goals yet for this campaign.").foregroundStyle(theme.muted)
        }
        Text("They start as a copy of your latest goals and take effect when the campaign starts.")
            .font(.caption).foregroundStyle(theme.muted)
        HStack(spacing: 18) {
            if live || upcoming { Button("Edit goals", action: onEdit) }
            Button("Weekly plan", action: onPlan)
        }
        .font(.subheadline).buttonStyle(.borderless)
    }

    // MARK: Live

    @ViewBuilder private var liveBody: some View {
        let ws = Metrics.weekStart(of: today)
        let goals = timeline.goals(forDay: today)
        let todays = snaps.first { cal.isDate($0.date, inSameDayAs: today) }
        let status = Metrics.dayGoalStatus(todays, goals: goals)
        let wkGoals = timeline.goals(forWeekStarting: ws)
        let week = Metrics.weekStatus(snaps, weekStart: ws, goals: wkGoals, today: today)
        let stepsWeek = Metrics.stepsWeekStatus(snaps, weekStart: ws, goals: wkGoals, today: today)
        let workouts = Metrics.workoutWeek(snaps, weekStart: ws, goals: wkGoals, today: today)

        VStack(alignment: .leading, spacing: 22) {
            if goals == nil {
                Text("No goals set for this campaign yet.").foregroundStyle(theme.muted)
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    weekStrip(from: ws, through: cal.date(byAdding: .day, value: 6, to: ws)!, goalsFor: { timeline.goals(forDay: $0) })
                    sectionLabel("Today")
                    if goals?.hasDailyGoals == true { weighInRow(logged: todays?.weightKg != nil) }
                    goalRow("Protein", value: todays?.proteinG, goal: goals?.proteinDaily, unit: "g", met: status.protein)
                    goalRow("Steps", value: todays?.steps, goal: goals?.dailyStepsGoal, unit: "", met: status.steps)
                    goalRow("Water", value: todays?.waterMl, goal: goals?.waterDailyMl, unit: "ml", met: status.water)
                    if !(goals?.hasDailyGoals ?? false) { Text("No daily goals set.").font(.caption).foregroundStyle(theme.muted) }
                }

                if goals?.hasWeeklyGoals == true {
                    Divider()
                    VStack(alignment: .leading, spacing: 18) {
                        sectionLabel("This week")
                        if week.goal != nil { weekRow(week) }
                        if stepsWeek.goal != nil { stepsRow(stepsWeek) }
                        if workouts.target != nil { workoutRow(workouts) }
                    }
                }
            }
            if let pi = weekNotes.isEmpty ? nil : WeekNoteRules.weekPriorityInfo(weekNotes, campaignID: campaign.id, week: ws) {
                let p = pi.text
                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    sectionLabel("Priority this week")
                    Label { Text("“\(p)”").font(.subheadline).fixedSize(horizontal: false, vertical: true) } icon: { Image(systemName: "flag.fill").foregroundStyle(theme.accent) }
                    Text(pi.carried ? "Carried over from an earlier week. Change it in Edit goals → Set a week." : "From last week's review. Change it in Edit goals → Set a week.").font(.caption).foregroundStyle(theme.muted)
                }
            }
            if WeekNoteRules.hasNextWeek(campaign, after: ws), let n = WeekNoteRules.priority(weekNotes, campaignID: campaign.id, week: ws) {
                if WeekNoteRules.weekPriority(weekNotes, campaignID: campaign.id, week: ws) == nil { Divider() }
                VStack(alignment: .leading, spacing: 6) {
                    sectionLabel("Priority for next week")
                    Label { Text("“\(n)”").font(.subheadline).fixedSize(horizontal: false, vertical: true) } icon: { Image(systemName: "flag").foregroundStyle(theme.accent) }
                }
            }
            Divider()
            // Four links don't fit on one line on a narrow phone, so they wrap onto two rows instead of squeezing a label.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { actionButtons }
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 16) { if live || upcoming { Button("Edit goals", action: onEdit) }; Button("Weekly plan", action: onPlan) }
                    HStack(spacing: 16) {
                        if live, let onSuggest { Button { onSuggest() } label: { Label("Suggest", systemImage: "sparkles") } }
                    }
                }
            }
            .font(.subheadline).buttonStyle(.borderless)
            if let onReview {
                Button(action: onReview) {
                    Label("Weekly review", systemImage: "list.clipboard").fontWeight(.semibold).frame(maxWidth: .infinity, minHeight: 28)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    @ViewBuilder private var actionButtons: some View {
        if live || upcoming { Button("Edit goals", action: onEdit).lineLimit(1) }
        Button("Weekly plan", action: onPlan).lineLimit(1)
        if live, let onSuggest { Button { onSuggest() } label: { Label("Suggest", systemImage: "sparkles") }.lineLimit(1) }
    }

    private func sectionLabel(_ t: String) -> some View {
        Text(t.uppercased()).font(.caption.weight(.semibold)).tracking(0.6).foregroundStyle(theme.muted)
    }

    private func weighInRow(logged: Bool) -> some View {
        HStack {
            Text("Weigh-in")
            Spacer()
            Text(logged ? "Logged" : "Not yet").font(.subheadline).foregroundStyle(theme.muted)
            StatusIcon(ok: logged ? true : nil)
        }
    }

    private func goalRow(_ title: String, value: Int?, goal: Int?, unit: String, met: Bool?) -> some View {
        Group {
            if let goal {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(title)
                        Spacer()
                        Text("\((value ?? 0).formatted()) / \(goal.formatted()) \(unit)")
                            .font(.subheadline).monospacedDigit().foregroundStyle(theme.muted)
                        StatusIcon(ok: met == true ? true : nil)
                    }
                    ProgressView(value: min(Double(value ?? 0) / Double(max(goal, 1)), 1))
                        .tint(met == true ? theme.good : theme.accent)
                }
            }
        }
    }

    private func weekRow(_ w: WeekStatus) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let goal = w.goal {
                HStack {
                    Text("Calories")
                    Spacer()
                    Text("avg \(Int((w.average ?? 0).rounded()).formatted()) / \(Int((w.dailyTarget ?? 0).rounded()).formatted()) kcal")
                        .font(.subheadline).monospacedDigit().foregroundStyle(theme.muted)
                    StatusIcon(ok: w.outcome == .met ? true : w.outcome == .missed ? false : nil)
                }
                ProgressView(value: min((w.average ?? 0) / max(w.dailyTarget ?? 1, 1), 1))
                    .tint(offTarget(w) ? theme.bad : (w.outcome == .met ? theme.good : theme.accent))
                Text(weekCaption(w, goal)).font(.caption).foregroundStyle(theme.muted)
            } else {
                Text("No weekly calorie goal set.").font(.caption).foregroundStyle(theme.muted)
            }
        }
    }

    private func stepsRow(_ w: WeekStatus) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Steps, weekly average")
                Spacer()
                Text("avg \(Int((w.average ?? 0).rounded()).formatted()) / \(Int((w.dailyTarget ?? 0).rounded()).formatted())")
                    .font(.subheadline).monospacedDigit().foregroundStyle(theme.muted)
                StatusIcon(ok: w.outcome == .met ? true : w.outcome == .missed ? false : nil)
            }
            ProgressView(value: min((w.average ?? 0) / max(w.dailyTarget ?? 1, 1), 1))
                .tint(w.outcome == .met ? theme.good : theme.accent)
            Text("\(w.daysWithCalories) of 7 days logged").font(.caption).foregroundStyle(theme.muted)
        }
    }

    private func workoutRow(_ w: WorkoutWeek) -> some View {
        let target = w.target ?? 0
        let open = w.possible - w.done
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Workout days")
                Spacer()
                Text("\(w.done) / \(target)").font(.subheadline).monospacedDigit().foregroundStyle(theme.muted)
                StatusIcon(ok: w.outcome == .met ? true : w.outcome == .missed ? false : nil)
            }
            ProgressView(value: min(Double(w.done) / Double(max(target, 1)), 1))
                .tint(w.outcome == .met ? theme.good : (w.outcome == .missed ? theme.bad : theme.accent))
            Text(w.outcome == .met ? "Target reached"
                 : w.outcome == .missed ? "Out of reach this week"
                 : "\(max(target - w.done, 0)) more needed · \(open) day\(open == 1 ? "" : "s") left to log one")
                .font(.caption).foregroundStyle(theme.muted)
        }
    }

    /// Average currently on the wrong side of the daily-equivalent target.
    private func offTarget(_ w: WeekStatus) -> Bool {
        guard let avg = w.average, let target = w.dailyTarget else { return false }
        return w.atOrUnder ? avg > target : avg < target
    }

    private func weekCaption(_ w: WeekStatus, _ goal: Int) -> String {
        let days = "\(w.daysWithCalories) of 7 days logged"
        guard let avg = w.average, let target = w.dailyTarget else { return "No calories logged yet · \(days)" }
        let diff = Int(abs(avg - target).rounded())
        let side = w.atOrUnder ? (avg <= target ? "under" : "over") : (avg >= target ? "over" : "under")
        return "\(diff.formatted()) kcal/day \(side) the \(Int(target.rounded()).formatted()) kcal/day goal · \(days)"
    }

    // MARK: Past campaign

    @ViewBuilder private var summaryBody: some View {
        let r = Insights.goalResults(snaps, timeline: timeline, campaign: campaign, today: today)
        if r.dayTotal == 0 && r.weekTotal == 0 {
            Text("No goals were set in this campaign.").foregroundStyle(theme.muted)
        } else {
            summaryLine("Daily goals met", r.dayTotal == 0 ? "—" : "\(r.dayMet) of \(r.dayTotal) days")
            weekStrip(from: cal.date(byAdding: .day, value: -6, to: min(campaign.end ?? today, today))!, through: min(campaign.end ?? today, today), goalsFor: { timeline.goals(forDay: $0) }, title: "Its last days")
            summaryLine("Weekly goals met", r.weekTotal == 0 ? "—" : "\(r.weekMet) of \(r.weekTotal) finished weeks")
            if let last = r.atEnd {
                Divider()
                Text("Goals at the end").font(.subheadline.weight(.semibold)).foregroundStyle(theme.muted)
                if let c = last.caloriesWeekly { summaryLine("Calories per day (weekly average)", "\((Double(c) / 7).rounded().formatted()) kcal, \(last.caloriesAtOrUnder ? "at or under" : "at or over")") }
                if let p = last.proteinDaily { summaryLine("Protein per day", "\(p) g") }
                if let s = last.stepsDaily { summaryLine(last.stepsIsWeeklyAverage ? "Steps, weekly average" : "Steps per day", s.formatted()) }
                if let n = last.workoutDaysWeekly { summaryLine("Workout days per week", "\(n)") }
                if let w = last.waterDailyMl { summaryLine("Water per day", "\(w.formatted()) ml") }
            }
            if let onReview {
                Divider()
                Button(action: onReview) { Label("Review its last week", systemImage: "list.clipboard").fontWeight(.semibold).frame(maxWidth: .infinity, minHeight: 28) }
                    .buttonStyle(.bordered)
            }
        }
    }

    /// One mark per day for the daily goals (weigh-in, protein, steps, water): green when all were met, red when not, hollow while the
    /// day is still open. Shows which days counted, so "2 of 7" can be checked against the days.
    private func weekStrip(from: Date, through: Date, goalsFor: (Date) -> GoalSet?, title: String = "Daily goals this week") -> some View {
        let map = Dictionary(snaps.map { (cal.startOfDay(for: $0.date), $0) }, uniquingKeysWith: { a, _ in a })
        var days: [Date] = []
        var d = cal.startOfDay(for: from)
        while d <= cal.startOfDay(for: through), days.count < 14 { days.append(d); d = cal.date(byAdding: .day, value: 1, to: d)! }
        let marks: [(Date, Bool?)] = days.map { day in
            let goals = goalsFor(day)
            guard goals?.hasDailyGoals == true else { return (day, nil) }
            let met = Metrics.dayGoalStatus(map[day], goals: goals).allMet
            return (day, met ? true : (day >= today ? nil : false))
        }
        let judged = marks.filter { $0.1 != nil }.count, metCount = marks.filter { $0.1 == true }.count
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                sectionLabel(title)
                Spacer()
                Text(judged == 0 ? "" : "\(metCount) of \(judged) days met").font(.caption).foregroundStyle(theme.muted)
            }
            HStack(spacing: 4) {
                ForEach(marks, id: \.0) { day, ok in
                    VStack(spacing: 3) {
                        StatusIcon(ok: ok)
                        Text(day.formatted(.dateTime.weekday(.narrow))).font(.caption2).foregroundStyle(theme.muted)
                    }.frame(maxWidth: .infinity)
                }
            }
            Text("A day counts when the weigh-in is logged and protein, steps and water are all met.").font(.caption2).foregroundStyle(theme.muted)
        }
    }

    private func summaryLine(_ k: String, _ v: String) -> some View {
        HStack { Text(k); Spacer(); Text(v).foregroundStyle(theme.muted) }.font(.subheadline)
    }
}
