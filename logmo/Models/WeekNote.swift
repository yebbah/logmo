import Foundation
import SwiftData

/// The person's own note on how one week of a campaign went, written on the weekly review. It is context for the next week's
/// suggestion and for the campaign's summary, and never changes a goal. One per campaign-week (enforced in code).
/// CloudKit-compatible like the other models: defaulted fields, no unique constraints.
@Model
final class WeekNote {
    var id: UUID = UUID()
    var campaignID: UUID?
    var weekStart: Date = Date()          // the Monday, start of day
    var text: String = ""
    var updatedAt: Date = Date()

    init(weekStart: Date, campaignID: UUID?, text: String) {
        self.weekStart = weekStart
        self.campaignID = campaignID
        self.text = text
    }
}
