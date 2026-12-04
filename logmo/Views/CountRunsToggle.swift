import SwiftUI

/// The campaign setting for whether runs Apple Health recorded count as workouts.
struct CountRunsToggle: View {
    @Binding var on: Bool
    var body: some View {
        Toggle("Count runs as workouts", isOn: $on)
    }
    static let footer = "For a campaign whose training includes running, such as a marathon or Hyrox build, runs Apple Health recorded are treated like a workout day: logmo offers to rate the day, and the weekly review mentions the minutes. Leave it off for a campaign that is only lifting. It does not change any goal, and you can change it while the campaign runs or before it starts."
}
