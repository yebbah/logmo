import Foundation
import SwiftData

/// Plain copy of a week note, so the rules don't depend on SwiftData.
struct WeekNoteInfo: Equatable {
    var campaignID: UUID?
    var weekStart: Date
    var text: String
    var priority: String = ""
}

enum WeekNoteRules {
    static let maxLength = 500

    static func clean(_ text: String) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : String(t.prefix(maxLength))
    }

    private static func find(_ notes: [WeekNoteInfo], _ campaignID: UUID, _ week: Date, _ cal: Calendar) -> WeekNoteInfo? {
        notes.first { $0.campaignID == campaignID && cal.isDate($0.weekStart, inSameDayAs: week) }
    }

    static func note(_ notes: [WeekNoteInfo], campaignID: UUID, week: Date, calendar cal: Calendar = .current) -> String? {
        find(notes, campaignID, week, cal).flatMap { clean($0.text) }
    }

    static func priority(_ notes: [WeekNoteInfo], campaignID: UUID, week: Date, calendar cal: Calendar = .current) -> String? {
        find(notes, campaignID, week, cal).flatMap { clean($0.priority) }
    }

    /// A week's priority and where it came from.
    struct WeekPriority: Equatable {
        var text: String
        var carried: Bool          // not written for this week: carried forward from an earlier week
    }

    /// The priority for `week` in this campaign, in order: what the person wrote for it (on the review of the week before, or in the
    /// week editor); and, when
    /// nothing was written, the priority that applied to the week before, carried forward one week, and only up to the week after this
    /// one (so this week and next week start from the previous week's, while weeks further ahead stay empty until someone sets them).
    static func weekPriorityInfo(_ notes: [WeekNoteInfo], campaignID: UUID, week: Date, today: Date = Date(), calendar cal: Calendar = .current) -> WeekPriority? {
        func written(_ w: Date) -> String? {
            let before = cal.date(byAdding: .day, value: -7, to: cal.startOfDay(for: w))!
            // Only this campaign's own notes: a priority never crosses from one campaign into the next.
            return notes.first { $0.campaignID == campaignID && cal.isDate($0.weekStart, inSameDayAs: before) }.flatMap { clean($0.priority) }
        }
        let w = cal.startOfDay(for: week)
        if let p = written(w) { return WeekPriority(text: p, carried: false) }
        let nextWeek = cal.date(byAdding: .day, value: 7, to: Metrics.weekStart(of: today, calendar: cal))!
        guard w <= nextWeek, let p = written(cal.date(byAdding: .day, value: -7, to: w)!) else { return nil }
        return WeekPriority(text: p, carried: true)
    }

    /// Is the week after `weekStart` still inside the campaign? On a campaign's last week it isn't, so there is no next week to give a
    /// priority to. An open-ended campaign always has one.
    static func hasNextWeek(_ c: CampaignInfo, after weekStart: Date, calendar cal: Calendar = .current) -> Bool {
        guard let last = CampaignRules.lastDay(c, calendar: cal) else { return true }
        return cal.date(byAdding: .day, value: 7, to: cal.startOfDay(for: weekStart))! <= last
    }

    static func weekPriority(_ notes: [WeekNoteInfo], campaignID: UUID, week: Date, today: Date = Date(), calendar cal: Calendar = .current) -> String? {
        weekPriorityInfo(notes, campaignID: campaignID, week: week, today: today, calendar: cal)?.text
    }

    /// What the person told the app for planning from `window`'s week: the note on how that week went, and the priority for the
    /// week after it. When the review was written in a later week (for example on the Monday after), that week's words count too
    /// and win, being the more recent: this is why a note written on "this week" still reaches a plan assessed on last week.
    static func forPlanning(_ notes: [WeekNoteInfo], campaignID: UUID, window: Date, current: Date, calendar cal: Calendar = .current) -> (note: String?, priority: String?) {
        let w = cal.startOfDay(for: window), c = cal.startOfDay(for: current)
        let note = note(notes, campaignID: campaignID, week: w, calendar: cal) ?? (c != w ? note(notes, campaignID: campaignID, week: c, calendar: cal) : nil)
        let priority = (c != w ? priority(notes, campaignID: campaignID, week: c, calendar: cal) : nil) ?? priority(notes, campaignID: campaignID, week: w, calendar: cal)
        return (note, priority)
    }
}

extension WeekNote {
    var info: WeekNoteInfo { WeekNoteInfo(campaignID: campaignID, weekStart: weekStart, text: text, priority: priority) }
}

@MainActor
enum WeekNoteStore {
    /// Set (or clear) the priority FOR `week`. It is kept with the review of the week before, which is where "what matters most next
    /// week" is written, so the weekly review and the week editor read and write the same thing.
    static func saveWeekPriority(_ context: ModelContext, campaignID: UUID, week: Date, priority: String, calendar cal: Calendar = .current) {
        save(context, campaignID: campaignID, week: cal.date(byAdding: .day, value: -7, to: cal.startOfDay(for: week))!, priority: priority, calendar: cal)
    }

    /// Save the notes for a campaign's week; the row goes away when both are empty. `nil` leaves that field as it is.
    static func save(_ context: ModelContext, campaignID: UUID, week: Date, text: String? = nil, priority: String? = nil, calendar cal: Calendar = .current) {
        let ws = cal.startOfDay(for: week)
        let existing = ((try? context.fetch(FetchDescriptor<WeekNote>())) ?? []).filter { $0.campaignID == campaignID && cal.isDate($0.weekStart, inSameDayAs: ws) }
        let row = existing.first
        let newText = text.map { WeekNoteRules.clean($0) ?? "" } ?? row?.text ?? ""
        let newPriority = priority.map { WeekNoteRules.clean($0) ?? "" } ?? row?.priority ?? ""
        for extra in existing.dropFirst() { context.delete(extra) }
        if newText.isEmpty && newPriority.isEmpty {
            if let row { context.delete(row) }
        } else if let row {
            guard row.text != newText || row.priority != newPriority else { return }
            row.text = newText; row.priority = newPriority; row.updatedAt = Date()
        } else {
            context.insert(WeekNote(weekStart: ws, campaignID: campaignID, text: newText, priority: newPriority))
        }
        try? context.save()
    }
}
