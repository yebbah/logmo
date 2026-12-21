import SwiftUI

/// "Share this week with an AI": the week and the three before it as plain text, with a short instruction on top, to paste into Claude,
/// ChatGPT or any assistant. Nothing is sent anywhere by logmo: the person copies or shares the text themselves.
struct ShareWeekCard: View {
    @Environment(\.theme) private var theme
    @AppStorage(SettingsKey.shareStyle) private var styleRaw = WeekExportOptions.Style.coach.rawValue
    @AppStorage(SettingsKey.shareWeeks) private var weeks = 4
    @AppStorage(SettingsKey.shareRecovery) private var includeRecovery = true
    @AppStorage(SettingsKey.shareCycle) private var includeCycle = false
    @AppStorage(SettingsKey.shareNotes) private var includeNotes = true
    let trackCycle: Bool
    /// Builds the text for the chosen options (the review screen knows the data).
    let build: (WeekExportOptions) -> String
    /// Changes when the week shown changes, so the text is rebuilt.
    let weekKey: Date

    @State private var text = ""
    @State private var copied = false
    @State private var showText = false

    private var options: WeekExportOptions {
        WeekExportOptions(style: WeekExportOptions.Style(rawValue: styleRaw) ?? .coach, weeks: weeks, includeRecovery: includeRecovery,
                          includeCycle: trackCycle && includeCycle, includeNotes: includeNotes)
    }

    var body: some View {
        Card(title: "Ask an AI about this week") {
            Text("Apple Intelligence on the phone is limited. Copy the week as text and paste it into Claude, ChatGPT or any assistant: your numbers, goals, notes and a short instruction.")
                .font(.footnote).foregroundStyle(theme.muted)
            Picker("Covers", selection: $weeks) {
                Text("This week only").tag(1)
                Text("This week + last 3").tag(4)
            }.pickerStyle(.segmented)
            Picker("Style", selection: $styleRaw) {
                ForEach(WeekExportOptions.Style.allCases) { Text($0.title).tag($0.rawValue) }
            }
            Toggle("Sleep hours, resting heart rate and HRV", isOn: $includeRecovery)
            Toggle("My notes and daily remarks", isOn: $includeNotes)
            if trackCycle { Toggle("Period days (private, off unless you choose)", isOn: $includeCycle) }
            HStack(spacing: 12) {
                Button {
                    UIPasteboard.general.string = text
                    copied = true
                    Task { try? await Task.sleep(for: .seconds(2)); copied = false }
                } label: { Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent).disabled(text.isEmpty)
                ShareLink(item: text) { Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }
                    .buttonStyle(.bordered).disabled(text.isEmpty)
            }
            DisclosureGroup(isExpanded: $showText) {
                Text(text).font(.system(.caption2, design: .monospaced)).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } label: {
                Text("Preview (\(text.count.formatted()) characters)").font(.caption).foregroundStyle(theme.muted)
            }
            Text("Nothing is sent by logmo. Once you paste it, it is shared with that assistant under its own privacy terms.")
                .font(.caption2).foregroundStyle(theme.muted)
        }
        .task(id: TaskKey(week: weekKey, options: options)) { text = build(options) }
    }

    private struct TaskKey: Hashable {
        var week: Date
        var style: String, weeks: Int, recovery: Bool, cycle: Bool, notes: Bool
        init(week: Date, options o: WeekExportOptions) {
            self.week = week; style = o.style.rawValue; weeks = o.weeks; recovery = o.includeRecovery; cycle = o.includeCycle; notes = o.includeNotes
        }
    }
}
