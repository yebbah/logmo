import Foundation

/// A phone can keep the app open across midnight. Screens that were showing "today" must move on to the new day, or what the
/// person logs after midnight is filed under yesterday and charts stop at yesterday.
enum DayRollover {
    /// The day the Log screen should show when the app comes forward: today if the calendar day has changed since the app was last
    /// active (even if the screen was left on the old day), otherwise whatever day the person was looking at.
    static func dayToShow(shown: Date, lastActive: Date, now: Date, calendar cal: Calendar = .current) -> Date {
        let today = cal.startOfDay(for: now)
        return cal.startOfDay(for: lastActive) != today ? today : shown
    }
}
