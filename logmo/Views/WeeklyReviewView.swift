import SwiftUI
import SwiftData

/// The weekly review: how this week (so far, or last week) went against the campaign and against the week before.
/// Worked out from the logs each time; the only thing stored is the person's own note on the week, which the next suggestion reads.
/// No goal changes. "Plan next week" hands over to the suggestion. With `fixedWeek` it shows that one week (from a campaign's history).
struct WeeklyReviewSheet: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.unit) private var unitRaw = WeightUnit.kg.rawValue
    @AppStorage(SettingsKey.smoothing) private var smoothing = 16
    @AppStorage(SettingsKey.required) private var requiredRaw = RequiredTrackers.defaultRaw
    @AppStorage(SettingsKey.trackCycle) private var trackCycle = false
    @AppStorage(SettingsKey.trackSick) private var trackSick = false
    @Query(sort: \DayLog.day) private var logs: [DayLog]
    @Query private var weekGoals: [WeekGoal]
    @Environment(\.modelContext) private var context
    @Query(sort: \Campaign.number) private var campaigns: [Campaign]
    @Query private var weekNotes: [WeekNote]

    let campaign: CampaignInfo
    /// A past (or any) week to look at; the This week / Last week choice and Plan next week are then hidden.
    var fixedWeek: Date? = nil
    /// "Plan next week": called before this sheet closes; the caller opens the suggestion once the sheet has finished dismissing.
    var onPlan: (() -> Void)? = nil

    enum Which: String { case thisWeek, lastWeek }
    @State private var which: Which = .thisWeek
    @State private var polished: [Which: String] = [:]
    @State private var polishing = false

    private var cal: Calendar { .current }
    private var today: Date { cal.startOfDay(for: Date()) }
    private var thisWeek: Date { Metrics.weekStart(of: today) }
    private var lastWeek: Date { cal.date(byAdding: .day, value: -7, to: thisWeek)! }
    private var hasLastWeek: Bool { cal.date(byAdding: .day, value: 6, to: lastWeek)! >= campaign.start }
    private var weekStart: Date { fixedWeek.map { Metrics.weekStart(of: $0) } ?? (which == .thisWeek ? thisWeek : lastWeek) }
    /// What the person said mattered most this week, written on last week's review.
    private var weekPriority: String? { WeekNoteRules.weekPriority(weekNotes.map(\.info), campaignID: campaign.id, week: weekStart) }
    private var hasNextWeek: Bool { WeekNoteRules.hasNextWeek(campaign, after: weekStart) }
    private var savedPriority: String? { WeekNoteRules.priority(weekNotes.map(\.info), campaignID: campaign.id, week: weekStart) }
    private var savedNote: String? { WeekNoteRules.note(weekNotes.map(\.info), campaignID: campaign.id, week: weekStart) }
    private var unit: WeightUnit { WeightUnit(rawValue: unitRaw) ?? .kg }
    private var canPlan: Bool { fixedWeek == nil && onPlan != nil && PlanRules.bounds(campaign, today: today).editable != nil }

    private var review: WeeklyReview {
        let infos = campaigns.map(\.info)
        let snaps = logs.map(\.snapshot)
        let seeds = CampaignRules.trendSeeds(infos)
        let end = min(cal.date(byAdding: .day, value: 6, to: weekStart)!, today)
        return ReviewRules.review(campaign: campaign, snaps: snaps, timeline: GoalTimeline(weekGoals, campaigns: infos),
                                  measurements: logs.compactMap { l in l.measures.isEmpty ? nil : MeasureEntry(day: l.day, values: l.measures.values) },
                                  trend: Metrics.weightTrend(snaps, through: today, smoothingDays: smoothing, seeds: seeds),
                                  maintenance: Maintenance.estimate(snaps, through: end, smoothingDays: smoothing, seeds: seeds, profile: MaintenanceProfile.load()),
                                  week: weekStart, today: today, required: RequiredTrackers.parse(requiredRaw),
                                  includeCycle: trackCycle, includeSick: trackSick, useLb: unit == .lb, weekNote: savedNote, weekPriority: weekPriority)
    }

    var body: some View {
        NavigationStack {
            let r = review
            ScrollView {
                VStack(spacing: 16) {
                    header(r)
                    if fixedWeek == nil, hasLastWeek {
                        Picker("Week", selection: $which) {
                            Text("This week").tag(Which.thisWeek)
                            Text("Last week").tag(Which.lastWeek)
                        }.pickerStyle(.segmented)
                    }
                    summaryCard(r)
                    daysCard
                    if let p = weekPriority { priorityCard(p) }
                    if r.verdict != .notEnoughData {
                        metricsCard(r)
                        if !r.ratings.isEmpty { ratingsCard(r) }
                        if !r.notes.isEmpty { notesCard(r) }
                    }
                    noteCard
                    ShareWeekCard(trackCycle: trackCycle, build: exportText, weekKey: weekStart)
                    nextCard
                }
                .padding()
            }
            .background(theme.bg)
            .navigationTitle(fixedWeek != nil || which == .thisWeek ? "Week \(r.weekNumber) review" : "Last week's review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .task(id: which) { await polish(review) }
        }
        .presentationDetents([.large])
    }

    // MARK: pieces

    private func header(_ r: WeeklyReview) -> some View {
        let f = Date.FormatStyle().day().month(.abbreviated)
        let pws = cal.date(byAdding: .day, value: -7, to: r.weekStart)!
        return VStack(alignment: .leading, spacing: 2) {
            Text("\(r.weekStart.formatted(f)) – \(r.weekEnd.formatted(f)) · \(r.kind.title), week \(r.weekNumber)" + (r.totalWeeks.map { " of \($0)" } ?? ""))
                .font(.subheadline).foregroundStyle(theme.muted)
            Text("Compared with \(pws.formatted(f)) – \(cal.date(byAdding: .day, value: 6, to: pws)!.formatted(f))" + (r.isFullWeek ? "" : ". This week so far: \(r.daysCovered) \(r.daysCovered == 1 ? "day" : "days")."))
                .font(.caption).foregroundStyle(theme.muted)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private func summaryCard(_ r: WeeklyReview) -> some View {
        let text = polished[which] ?? r.summary
        let color: Color = r.verdict == .onTrack || r.verdict == .mostlyOnTrack ? theme.good : (r.verdict == .needsAttention ? theme.warn : theme.muted)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(r.verdict.title).font(.caption.weight(.semibold)).foregroundStyle(color)
                    .padding(.horizontal, 9).padding(.vertical, 3).background(color.opacity(0.12), in: Capsule())
                Spacer()
                if r.daysCovered > 0 { Text("\(r.compliedDays) of \(r.daysCovered) days complied").font(.caption).foregroundStyle(theme.muted) }
            }
            Text(text).font(.body).fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "sparkles").foregroundStyle(theme.accent)
                Text(polished[which] != nil ? "Reworded by Apple Intelligence on your iPhone, using only these numbers."
                     : (polishing ? "Apple Intelligence is rewording this…" : "Written by logmo from your logs."))
                    .font(.caption).foregroundStyle(theme.muted)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.card, in: RoundedRectangle(cornerRadius: 16))
    }

    /// Each day of the week with whether it complied and, when it didn't, why. Worked out from the logs and the goals of that day.
    private var daysCard: some View {
        let cal = Calendar.current
        let from = max(weekStart, campaign.start)
        let to = min(cal.date(byAdding: .day, value: 6, to: weekStart)!, campaign.end ?? .distantFuture, today)
        let snaps = logs.map(\.snapshot)
        let timeline = GoalTimeline(weekGoals, campaigns: campaigns.map(\.info))
        let req = RequiredTrackers.parse(requiredRaw)
        var rows: [(day: Date, reasons: [String])] = []
        var d = from
        while d <= to {
            rows.append((d, Metrics.dayMissReasons(snaps, day: d, today: today, required: req, goals: timeline.goals(forDay: d))))
            d = cal.date(byAdding: .day, value: 1, to: d)!
        }
        return Group {
            if !rows.isEmpty {
                Card(title: "Day by day") {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        let isToday = row.day == today
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: row.reasons.isEmpty ? "checkmark.circle.fill" : (isToday ? "circle.dotted" : "xmark.circle.fill"))
                                .foregroundStyle(row.reasons.isEmpty ? theme.good : (isToday ? theme.muted : theme.bad))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(row.day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))).font(.subheadline.weight(.semibold))
                                if row.reasons.isEmpty { Text("Complied").font(.caption).foregroundStyle(theme.muted) }
                                else { Text((isToday ? "Still open: " : "") + row.reasons.joined(separator: " · ")).font(.caption).foregroundStyle(theme.muted).fixedSize(horizontal: false, vertical: true) }
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    if let g = timeline.goals(forWeekStarting: weekStart), g.hasWeeklyGoals {
                        let o = Metrics.weeklyOutcome(snaps, weekStart: weekStart, goals: g, today: today)
                        Divider()
                        HStack(spacing: 10) {
                            Image(systemName: o == .met ? "checkmark.circle.fill" : (o == .missed ? "xmark.circle.fill" : "circle.dotted"))
                                .foregroundStyle(o == .met ? theme.good : (o == .missed ? theme.bad : theme.muted))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("The week's goals").font(.subheadline.weight(.semibold))
                                Text(o == .met ? "Met" : (o == .missed ? "Missed: see how the week went above" : "Still in progress")).font(.caption).foregroundStyle(theme.muted)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    Text("A day complies when what you require is fully logged and its daily goals are met. The week's calorie, steps average and workout goals are judged for the week as a whole (below), not against any one day. Which trackers are required is set in Settings on each phone.")
                        .font(.caption2).foregroundStyle(theme.muted)
                }
            }
        }
    }

    /// The week shown, and the weeks before it, as text for an AI assistant.
    private func exportText(_ o: WeekExportOptions) -> String {
        let infos = campaigns.map(\.info)
        let snaps = logs.map(\.snapshot)
        let seeds = CampaignRules.trendSeeds(infos)
        let end = min(cal.date(byAdding: .day, value: 6, to: weekStart)!, today)
        return WeekExport.text(campaign: campaign, snaps: snaps, timeline: GoalTimeline(weekGoals, campaigns: infos),
                               trend: Metrics.weightTrend(snaps, through: today, smoothingDays: smoothing, seeds: seeds),
                               maintenance: Maintenance.estimate(snaps, through: end, smoothingDays: smoothing, seeds: seeds, profile: MaintenanceProfile.load()),
                               measurements: logs.compactMap { l in l.measures.isEmpty ? nil : MeasureEntry(day: l.day, values: l.measures.values) },
                               notes: weekNotes.map(\.info), week: weekStart, today: today, required: RequiredTrackers.parse(requiredRaw),
                               useLb: unit == .lb, smoothingDays: smoothing, options: o)
    }

    private func priorityCard(_ p: String) -> some View {
        Card(title: "Your priority for this week") {
            Label { Text("“\(p)”").font(.subheadline).fixedSize(horizontal: false, vertical: true) } icon: { Image(systemName: "flag.fill").foregroundStyle(theme.accent) }
            Text("What you said mattered most on last week's review. Weigh the week below against it.").font(.caption).foregroundStyle(theme.muted)
        }
    }

    private func metricsCard(_ r: WeeklyReview) -> some View {
        Card(title: "How the week went") {
            ForEach(r.metrics) { m in
                Divider()
                HStack(alignment: .top, spacing: 10) {
                    markIcon(m.mark)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(m.title).font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(m.value).font(.subheadline.weight(.bold))
                        }
                        if let p = m.previous { Text(p).font(.caption2).foregroundStyle(theme.muted).frame(maxWidth: .infinity, alignment: .trailing) }
                        Text(m.text).font(.footnote).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func ratingsCard(_ r: WeeklyReview) -> some View {
        Card(title: "Biofeedback") {
            Text("Average this week and the change on last week").font(.caption).foregroundStyle(theme.muted)
            ForEach(r.ratings) { x in
                Divider()
                HStack {
                    Text(x.rating.title).font(.subheadline)
                    Spacer()
                    Text(String(format: "%.1f", x.average)).font(.subheadline.weight(.semibold)).monospacedDigit()
                    Text(changeText(x)).font(.caption).monospacedDigit().foregroundStyle(changeColor(x)).frame(width: 66, alignment: .trailing)
                }
            }
            Text("Green moves the better way, amber the other way. Days without a rating aren't counted as zero.").font(.caption).foregroundStyle(theme.muted)
        }
    }

    private func notesCard(_ r: WeeklyReview) -> some View {
        Card(title: "Worth knowing") {
            ForEach(Array(r.notes.enumerated()), id: \.offset) { _, n in
                HStack(alignment: .top, spacing: 10) {
                    markIcon(n.kind)
                    Text(n.text).font(.footnote).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }


    /// The person's own words: how the week went, and what matters most next week. The boxes live in their own view, so typing
    /// doesn't redo this screen's calculations, and they save after a pause, when the week changes and when the screen closes.
    private var noteCard: some View {
        NotesCard(campaignID: campaign.id, week: weekStart, hasNextWeek: hasNextWeek, note: savedNote ?? "", priority: savedPriority ?? "")
            .id(weekStart)
    }

    private var nextCard: some View {
        Card(title: "Next") {
            if canPlan {
                Text("Plan next week with a conservative or an aggressive option, using what you logged.").font(.footnote).foregroundStyle(theme.muted)
                Button { onPlan?(); dismiss() } label: { Text("Plan next week").fontWeight(.semibold).frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent)
            }
            Button("Done") { dismiss() }.frame(maxWidth: .infinity)
            Text("The review is worked out from your logs each time, and your note is the only things kept are your two notes. It doesn't change your goals.").font(.caption).foregroundStyle(theme.muted)
        }
    }

    private func markIcon(_ k: WhyItem.Kind) -> some View {
        let color: Color = k == .good ? theme.good : (k == .warn ? theme.warn : theme.accent)
        return Image(systemName: k == .good ? "checkmark" : (k == .warn ? "exclamationmark" : "info"))
            .font(.caption.weight(.bold)).frame(width: 24, height: 24).foregroundStyle(color).background(color.opacity(0.14), in: Circle())
    }

    private func changeText(_ x: ReviewRating) -> String {
        guard let c = x.change else { return "–" }
        return abs(c) < 0.05 ? "– 0.0" : String(format: "%@ %.1f", c > 0 ? "▲" : "▼", abs(c))
    }

    private func changeColor(_ x: ReviewRating) -> Color {
        guard let c = x.change, abs(c) >= 0.05 else { return theme.muted }
        switch x.rating.betterWhen {
        case .higher: return c > 0 ? theme.good : theme.warn
        case .lower: return c < 0 ? theme.good : theme.warn
        case .neutral: return theme.muted
        }
    }

    /// Asks Apple Intelligence to reword the summary, giving up after 20 seconds and keeping the calculated one.
    private func polish(_ r: WeeklyReview) async {
        guard polished[which] == nil, r.verdict != .notEnoughData, AIAdvisor.availability == .available else { return }
        polishing = true
        let key = which
        let answer = await SuggestSheet.withTimeout(seconds: 20) { await AIAdvisor.polishReview(r) }
        polishing = false
        if let text = answer.value { polished[key] = text }
    }
}


/// The two note boxes of the weekly review. Text is held here, and written to the store a moment after the last keystroke.
private struct NotesCard: View {
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    let campaignID: UUID
    let week: Date
    let hasNextWeek: Bool
    @State private var noteText: String
    @State private var priorityText: String
    @State private var saved: (note: String, priority: String)
    @State private var pending: Task<Void, Never>?
    @Environment(\.scenePhase) private var scenePhase

    init(campaignID: UUID, week: Date, hasNextWeek: Bool, note: String, priority: String) {
        self.campaignID = campaignID; self.week = week; self.hasNextWeek = hasNextWeek
        _noteText = State(initialValue: note); _priorityText = State(initialValue: priority)
        _saved = State(initialValue: (note, priority))
    }

    var body: some View {
        Card(title: "Your notes") {
            Text("How did the week go?").font(.subheadline.weight(.semibold))
            TextField("Anything that explains it", text: $noteText, axis: .vertical).lineLimit(2...6)
            Divider()
            if hasNextWeek {
                Text("What matters most next week?").font(.subheadline.weight(.semibold))
                TextField("Your priority, in your own words", text: $priorityText, axis: .vertical).lineLimit(2...6)
            } else {
                Text("This is the campaign's last week, so there is no next week in it to set a priority for.").font(.footnote).foregroundStyle(theme.muted)
            }
            HStack {
                Text(hasNextWeek ? "Both are used as context when you plan next week, and the first in this campaign's summary. They never change a goal." : "It is used in this campaign's summary. It never changes a goal.")
                    .font(.caption).foregroundStyle(theme.muted)
                Spacer(minLength: 8)
                let longest = max(noteText.count, priorityText.count)
                if longest > WeekNoteRules.maxLength - 80 { Text("\(longest) of \(WeekNoteRules.maxLength)").font(.caption2).foregroundStyle(theme.muted) }
            }
        }
        .onChange(of: noteText) { _, v in
            if v.count > WeekNoteRules.maxLength { noteText = String(v.prefix(WeekNoteRules.maxLength)); return }
            schedule()
        }
        .onChange(of: priorityText) { _, v in
            if v.count > WeekNoteRules.maxLength { priorityText = String(v.prefix(WeekNoteRules.maxLength)); return }
            schedule()
        }
        .onDisappear { pending?.cancel(); flush() }
        .onChange(of: scenePhase) { _, p in if p != .active { pending?.cancel(); flush() } }
    }

    private func schedule() {
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(for: .milliseconds(1200))
            if !Task.isCancelled { flush() }
        }
    }

    private func flush() {
        if noteText != saved.note { WeekNoteStore.save(context, campaignID: campaignID, week: week, text: noteText) }
        if priorityText != saved.priority { WeekNoteStore.save(context, campaignID: campaignID, week: week, priority: priorityText) }
        saved = (noteText, priorityText)
    }
}
