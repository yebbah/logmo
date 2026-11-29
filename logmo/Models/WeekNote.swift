import Foundation
import SwiftData

/// The person's own notes on one week of a campaign, written on the weekly review: how the week went, and what matters most next week. It is context for the next week's
/// suggestion and for the campaign's summary, and never changes a goal. One per campaign-week (enforced in code).
/// CloudKit-compatible like the other models: defaulted fields, no unique constraints.
@Model
final class WeekNote {
    var id: UUID = UUID()
    var campaignID: UUID?
    var weekStart: Date = Date()          // the Monday, start of day
    var text: String = ""                // how the week went
    var priority: String = ""            // what matters most for the next week
    var updatedAt: Date = Date()

    init(weekStart: Date, campaignID: UUID?, text: String, priority: String = "") {
        self.weekStart = weekStart
        self.campaignID = campaignID
        self.text = text
        self.priority = priority
    }
}
