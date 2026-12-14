import SwiftUI

/// The campaign setting for whether runs Apple Health recorded count as workouts.
struct CountRunsToggle: View {
    @Binding var on: Bool
    var body: some View {
        Toggle("Count runs as workouts", isOn: $on)
    }
    static let footer = "For a campaign whose training includes running, such as a marathon or Hyrox build, runs Apple Health recorded are treated like a workout day: logmo offers to rate the day, and the weekly review mentions the minutes. Leave it off for a campaign that is only lifting. It does not change any goal, and you can change it while the campaign runs or before it starts."
}

/// The campaign setting for whether weighing in is part of it.
struct TrackWeightToggle: View {
    @Binding var on: Bool
    var body: some View { Toggle("Track weight", isOn: $on) }
    static let footer = "On: a weigh-in is expected each day and counts as a daily goal. Off, for a campaign where weight isn't the point: no weigh-in is required for a day to comply, it isn't a daily goal, and it isn't asked for. Weight you do enter still appears in your charts, and the trend, target and weekly suggestion work as before. You can change it while the campaign runs or before it starts."
}
