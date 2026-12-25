import SwiftUI
import SwiftData

/// Try calories and steps day by day for a week, like the workbook's what-if: eat more on the days you move more, and see
/// the week's averages and the weight change they point to. Nothing is saved unless "Use these averages" is pressed.
struct PlanSimulatorView: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.unit) private var unitRaw = WeightUnit.kg.rawValue
    @AppStorage(SettingsKey.smoothing) private var smoothing = 16
    @Query(sort: \DayLog.day) private var logs: [DayLog]
    @Query(sort: \Campaign.number) private var campaigns: [Campaign]

    let kind: CampaignKind
    /// The week being planned (its Monday); days of it before today start from what was logged.
    var weekStart: Date? = nil
    let startCalories: Int?
    let startSteps: Int?
    /// Called with the averages when the person chooses to use them.
    let onUse: (_ calories: Int, _ steps: Int) -> Void

    @State private var cal: [String] = Array(repeating: "", count: 7)
    @State private var steps: [String] = Array(repeating: "", count: 7)
    @State private var basis: Basis?
    @State private var loaded = false
    @State private var prefilled: [Int] = []       // indexes of the days filled from the logs

    struct Basis { var maintenance: Int; var baselineSteps: Int; var weightKg: Double }
    private var unit: WeightUnit { WeightUnit(rawValue: unitRaw) ?? .kg }
    private let names = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    private var days: [PlanSimulator.Day] {
        (0..<7).map { PlanSimulator.Day(calories: Int(cal[$0]) ?? 0, steps: Int(steps[$0]) ?? 0) }
    }
    private var result: PlanSimulator.Result? {
        guard let b = basis else { return nil }
        return PlanSimulator.simulate(days, maintenance: b.maintenance, baselineSteps: b.baselineSteps, weightKg: b.weightKg)
    }
    private var filled: Bool { (0..<7).allSatisfy { Int(cal[$0]) != nil && Int(steps[$0]) != nil } }

    var body: some View {
        Form {
            Section {
                Text("Type calories and steps for each day to see the week's averages and where your weight would go. Put more calories on the days you'll move more. Nothing is saved until you use the averages.")
                    .font(.footnote).foregroundStyle(theme.muted)
                HStack(spacing: 10) {
                    Button("Same every day") { spread() }.buttonStyle(.bordered)
                    Spacer()
                }
                if !prefilled.isEmpty {
                    Text("\(prefilled.map { names[$0] }.joined(separator: ", ")) \(prefilled.count == 1 ? "is" : "are") filled from what you logged. Change any day to try something else.")
                        .font(.footnote).foregroundStyle(theme.accent)
                }
            }
            .listRowBackground(theme.card)

            Section {
                HStack { Text("").frame(width: 40, alignment: .leading); Text("Calories").frame(maxWidth: .infinity); Text("Steps").frame(maxWidth: .infinity) }
                    .font(.caption).foregroundStyle(theme.muted)
                ForEach(0..<7, id: \.self) { i in
                    HStack(spacing: 8) {
                        Text(names[i]).font(.subheadline.weight(.semibold)).frame(width: 40, alignment: .leading)
                        TextField("kcal", text: $cal[i]).keyboardType(.numberPad).multilineTextAlignment(.trailing).textFieldStyle(.roundedBorder)
                        TextField("steps", text: $steps[i]).keyboardType(.numberPad).multilineTextAlignment(.trailing).textFieldStyle(.roundedBorder)
                    }
                    if let r = result, filled, i < r.dayBalances.count {
                        Text(balanceText(r.dayBalances[i])).font(.caption2).foregroundStyle(theme.muted).frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
            } header: { Text("The week") }
            .listRowBackground(theme.card)

            Section {
                if basis == nil {
                    Text("This needs an estimate of what you burn. It comes from your logs after about four weeks, or from your details under Settings → Maintenance.")
                        .font(.footnote).foregroundStyle(theme.muted)
                } else if let r = result, filled {
                    line("Average calories", "\(fmt(r.avgCalories)) a day")
                    line("Average steps", "\(fmt(r.avgSteps)) a day")
                    line("Estimated burn", "\(fmt(r.avgBurn)) a day")
                    line("Week balance", "\(r.weekBalance >= 0 ? "+" : "−")\(fmt(abs(r.weekBalance))) kcal")
                    line("Weight change", weightText(r.kgPerWeek) + " a week")
                    Text(verdict(r)).font(.footnote).foregroundStyle(theme.muted)
                } else {
                    Text("Fill in every day to see the result.").font(.footnote).foregroundStyle(theme.muted)
                }
            } header: { Text("Result") } footer: {
                Text("An estimate: your burn is taken from the maintenance estimate at your recent step average, and each step above or below it adds or removes about 0.04 kcal for a 70 kg body (more for a heavier one).")
            }
            .listRowBackground(theme.card)

            if let r = result, filled {
                Section {
                    Button("Use these averages") { onUse(r.avgCalories, r.avgSteps); dismiss() }
                        .font(.body.weight(.semibold))
                } footer: { Text("Sets the calories goal and the steps goal (as a weekly average) to these averages in the week you're editing. The day-by-day split stays your own plan.") }
                    .listRowBackground(theme.card)
            }
        }
        .scrollContentBackground(.hidden)
        .keyboardDismissible()
        .background(theme.bg)
        .navigationTitle("Simulate a week")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if !loaded { loaded = true; load() } }
    }

    private func line(_ t: String, _ v: String) -> some View {
        HStack { Text(t); Spacer(); Text(v).fontWeight(.semibold).monospacedDigit() }
    }
    private func fmt(_ n: Int) -> String { n.formatted() }
    private func balanceText(_ b: Int) -> String { "\(b >= 0 ? "+" : "−")\(fmt(abs(b))) kcal vs burn" }
    private func weightText(_ kg: Double) -> String {
        let v = unit.fromKg(abs(kg)); let s = String(format: "%.2f %@", v, unit.rawValue)
        return abs(kg) < 0.005 ? "about 0" : (kg > 0 ? "+" : "−") + s
    }
    private func verdict(_ r: PlanSimulator.Result) -> String {
        switch PlanSimulator.fit(kind: kind, kgPerWeek: r.kgPerWeek, weightKg: basis?.weightKg ?? 70) {
        case .fits: return "That fits a \(kind.title.lowercased())."
        case .tooSlow: return kind == .maintenance ? "That drifts down." : "That is slower than a \(kind.title.lowercased()) aims for."
        case .tooFast: return kind == .maintenance ? "That drifts up." : "That is faster than a \(kind.title.lowercased()) aims for."
        case .wrongWay: return "That points the wrong way for a \(kind.title.lowercased())."
        }
    }

    private func spread() {
        guard let c = startCalories ?? Int(cal.first ?? ""), let s = startSteps ?? Int(steps.first ?? "") else { return }
        cal = Array(repeating: String(c), count: 7); steps = Array(repeating: String(s), count: 7)
    }

    private func load() {
        let c = Calendar.current
        let today = c.startOfDay(for: Date())
        let infos = campaigns.map(\.info), snaps = logs.map(\.snapshot)
        let seeds = CampaignRules.trendSeeds(infos)
        let trend = Metrics.weightTrend(snaps, through: today, smoothingDays: smoothing, seeds: seeds).last?.trendKg
        let recent = snaps.filter { $0.date >= c.date(byAdding: .day, value: -7, to: today)! && $0.date <= today }.compactMap(\.steps)
        let baseline = recent.isEmpty ? (startSteps ?? 0) : recent.reduce(0, +) / recent.count
        if let m = Maintenance.estimate(snaps, through: today, smoothingDays: smoothing, seeds: seeds, profile: MaintenanceProfile.load()), let w = trend, baseline > 0 {
            basis = Basis(maintenance: m.kcalPerDay, baselineSteps: baseline, weightKg: w)
        }
        if let c = startCalories, let s = startSteps { cal = Array(repeating: String(c), count: 7); steps = Array(repeating: String(s), count: 7) }
        if let w = weekStart {
            let done = PlanSimulator.logged(snaps, weekStart: w, today: today)
            for (i, d) in done.enumerated() where d.calories != nil || d.steps != nil {
                if let c = d.calories { cal[i] = String(c) }
                if let s = d.steps { steps[i] = String(s) }
                prefilled.append(i)
            }
        }
    }
}
