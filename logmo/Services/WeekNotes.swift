import Foundation
import SwiftData

/// Plain copy of a week note, so the rules don't depend on SwiftData.
struct WeekNoteInfo: Equatable {
    var campaignID: UUID?
    var weekStart: Date
    var text: String
}

enum WeekNoteRules {
    static let maxLength = 500

    static func clean(_ text: String) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : String(t.prefix(maxLength))
    }

    static func note(_ notes: [WeekNoteInfo], campaignID: UUID, week: Date, calendar cal: Calendar = .current) -> String? {
        notes.first { $0.campaignID == campaignID && cal.isDate($0.weekStart, inSameDayAs: week) }.flatMap { clean($0.text) }
    }
}

extension WeekNote {
    var info: WeekNoteInfo { WeekNoteInfo(campaignID: campaignID, weekStart: weekStart, text: text) }
}

@MainActor
enum WeekNoteStore {
    /// Save (or clear, when empty) the note for a campaign's week.
    static func save(_ context: ModelContext, campaignID: UUID, week: Date, text: String, calendar cal: Calendar = .current) {
        let ws = cal.startOfDay(for: week)
        let existing = ((try? context.fetch(FetchDescriptor<WeekNote>())) ?? []).filter { $0.campaignID == campaignID && cal.isDate($0.weekStart, inSameDayAs: ws) }
        let cleaned = WeekNoteRules.clean(text)
        guard let cleaned else { for n in existing { context.delete(n) }; try? context.save(); return }
        if let n = existing.first {
            guard n.text != cleaned else { return }
            n.text = cleaned; n.updatedAt = Date()
            for extra in existing.dropFirst() { context.delete(extra) }
        } else {
            context.insert(WeekNote(weekStart: ws, campaignID: campaignID, text: cleaned))
        }
        try? context.save()
    }
}
