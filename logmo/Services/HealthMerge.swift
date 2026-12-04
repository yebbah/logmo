import Foundation

/// The fields Apple Health can fill. Each can come from Health, from the user, or be a Health value the user typed over.
enum HealthField: String, CaseIterable {
    case weight, calories, protein, carbs, fat, water, steps, period, sleep, stress, fatigue      // sleep = the 1 to 5 rating scored from Health's hours
}

/// What the user can switch on in Settings → Apple Health.
enum HealthTopic: String, CaseIterable, Identifiable {
    case weight, steps, water, food, workouts, sleep, cycle, recovery, body
    var id: String { rawValue }
    /// Cycle is sensitive, so it starts off; everything else starts on once Health is connected.
    var defaultOn: Bool { self != .cycle }
    var title: String {
        switch self {
        case .weight: "Weight"
        case .steps: "Steps"
        case .water: "Water"
        case .food: "Food"
        case .workouts: "Workouts"
        case .sleep: "Sleep hours"
        case .cycle: "Cycle"
        case .recovery: "Resting heart rate and HRV"
        case .body: "Body fat and lean mass"
        }
    }
    var detail: String {
        switch self {
        case .weight: "Body mass, from a smart scale or any app that writes it"
        case .steps: "The day's step total"
        case .water: "Needs an app that writes water to Health"
        case .food: "Calories, protein, carbs and fat. Needs a nutrition app that writes to Health"
        case .workouts: "Strength workouts suggest a lifting day, and runs do too in a campaign that counts them; you decide what to rate"
        case .sleep: "Scored 1 to 5 from the hours you slept, and filled in as your sleep rating (you can change it)"
        case .cycle: "Menstrual flow fills \"on your period\". Needs cycle tracking switched on"
        case .recovery: "Recovery context for the weekly suggestion, and your stress and fatigue ratings, estimated from your HRV, resting heart rate and sleep against your own usual (you can change them)"
        case .body: "Shown on the Dashboard, to see whether a cut or bulk is fat or muscle"
        }
    }
    var fields: [HealthField] {
        switch self {
        case .weight: [.weight]
        case .steps: [.steps]
        case .water: [.water]
        case .food: [.calories, .protein, .carbs, .fat]
        case .workouts, .body: []
        case .recovery: [.stress, .fatigue]
        case .cycle: [.period]
        case .sleep: [.sleep]
        }
    }
}

/// What Health holds for one day. A value that isn't there is nil; a zero is never imported.
struct HealthDay: Equatable {
    var day: Date
    var weightKg: Double?
    var steps: Int?
    var waterMl: Int?
    var calories: Int?
    var proteinG: Int?
    var carbsG: Int?
    var fatG: Int?
    var strengthMinutes: Int?
    var runMinutes: Int?
    var sleepMinutes: Int?
    var sleepAwakeMinutes: Int?
    var sleepDeepMinutes: Int?
    var sleepREMMinutes: Int?
    var stressScore: Int?                      // 1 to 5 from HRV and resting heart rate against the person's own usual
    var fatigueScore: Int?                     // the same, plus last night's sleep
    var sleepScore: Int?                       // the 1 to 5 rating worked out from the night; nil while the night may be unfinished
    var restingHR: Int?
    var hrv: Int?
    var bodyFatPercent: Double?
    var leanKg: Double?
    var periodDay: Bool?                       // Health recorded menstrual flow that day

    var isEmpty: Bool {
        weightKg == nil && steps == nil && waterMl == nil && calories == nil && proteinG == nil && carbsG == nil && fatG == nil && strengthMinutes == nil && runMinutes == nil
            && sleepMinutes == nil && sleepScore == nil && stressScore == nil && fatigueScore == nil && restingHR == nil && hrv == nil && bodyFatPercent == nil && leanKg == nil && periodDay != true
    }
}

/// A day's values for the fields Health can fill.
struct HealthFieldValues: Equatable {
    var weightKg: Double?
    var calories: Int?
    var proteinG: Int?
    var carbsG: Int?
    var fatG: Int?
    var waterMl: Int?
    var steps: Int?
    var onPeriod: Bool?
    var sleep: Int?
    var stress: Int?
    var fatigue: Int?

    mutating func clear(_ f: HealthField) {
        switch f {
        case .weight: weightKg = nil
        case .calories: calories = nil
        case .protein: proteinG = nil
        case .carbs: carbsG = nil
        case .fat: fatG = nil
        case .water: waterMl = nil
        case .steps: steps = nil
        case .period: onPeriod = nil
        case .sleep: sleep = nil
        case .stress: stress = nil
        case .fatigue: fatigue = nil
        }
    }

    func isSet(_ f: HealthField) -> Bool {
        switch f {
        case .weight: weightKg != nil
        case .calories: calories != nil
        case .protein: proteinG != nil
        case .carbs: carbsG != nil
        case .fat: fatG != nil
        case .water: waterMl != nil
        case .steps: steps != nil
        case .period: onPeriod != nil
        case .sleep: sleep != nil
        case .stress: stress != nil
        case .fatigue: fatigue != nil
        }
    }
}

enum HealthMerge {
    static func encode(_ s: Set<HealthField>) -> String { HealthField.allCases.filter(s.contains).map(\.rawValue).joined(separator: ",") }
    static func decode(_ raw: String) -> Set<HealthField> { Set(raw.split(separator: ",").compactMap { HealthField(rawValue: String($0)) }) }

    /// Health's value for a field, only if it is a real reading (never zero or missing).
    static func value(_ f: HealthField, in h: HealthDay) -> Double? {
        let v: Double?
        switch f {
        case .weight: v = h.weightKg
        case .calories: v = h.calories.map(Double.init)
        case .protein: v = h.proteinG.map(Double.init)
        case .carbs: v = h.carbsG.map(Double.init)
        case .fat: v = h.fatG.map(Double.init)
        case .water: v = h.waterMl.map(Double.init)
        case .steps: v = h.steps.map(Double.init)
        case .period: v = h.periodDay == true ? 1 : nil
        case .sleep: v = h.sleepScore.map(Double.init)
        case .stress: v = h.stressScore.map(Double.init)
        case .fatigue: v = h.fatigueScore.map(Double.init)
        }
        guard let v, v > 0 else { return nil }
        return v
    }

    /// Bring Health's values into a day. What the user typed always wins: a field is taken only if it is empty or is
    /// already a Health value, and never if the user typed over Health's value (`overridden`). Returns whether anything changed.
    ///
    /// With `overwriting` (the user pressed Sync for this day) the last action wins: Health's value replaces what was
    /// typed, and the field goes back to being a Health value. Fields Health has no reading for are left alone.
    @discardableResult
    static func merge(_ h: HealthDay, into v: inout HealthFieldValues, imported: inout Set<HealthField>,
                      overridden: inout Set<HealthField>, enabled: Set<HealthField>, overwriting: Bool = false) -> Bool {
        var changed = false
        for f in HealthField.allCases where enabled.contains(f) && (overwriting || !overridden.contains(f)) {
            guard let hv = value(f, in: h) else { continue }
            guard overwriting || !v.isSet(f) || imported.contains(f) else { continue }          // typed by the user: theirs stays
            if overridden.contains(f) { overridden.remove(f); changed = true }
            let before = v
            switch f {
            case .weight: v.weightKg = hv
            case .calories: v.calories = Int(hv.rounded())
            case .protein: v.proteinG = Int(hv.rounded())
            case .carbs: v.carbsG = Int(hv.rounded())
            case .fat: v.fatG = Int(hv.rounded())
            case .water: v.waterMl = Int(hv.rounded())
            case .steps: v.steps = Int(hv.rounded())
            case .period: v.onPeriod = true
            case .sleep: v.sleep = Int(hv.rounded())
            case .stress: v.stress = Int(hv.rounded())
            case .fatigue: v.fatigue = Int(hv.rounded())
            }
            if v != before { changed = true }
            if !imported.contains(f) { imported.insert(f); changed = true }
        }
        return changed
    }

    /// After the user saves a day: any Health value they changed or cleared is now theirs.
    static func markEdits(old: HealthFieldValues, new: HealthFieldValues, imported: inout Set<HealthField>, overridden: inout Set<HealthField>) {
        for f in HealthField.allCases where imported.contains(f) {
            let same: Bool
            switch f {
            case .weight: same = abs((old.weightKg ?? -1) - (new.weightKg ?? -1)) < 0.0005
            case .calories: same = old.calories == new.calories
            case .protein: same = old.proteinG == new.proteinG
            case .carbs: same = old.carbsG == new.carbsG
            case .fat: same = old.fatG == new.fatG
            case .water: same = old.waterMl == new.waterMl
            case .steps: same = old.steps == new.steps
            case .period: same = old.onPeriod == new.onPeriod
            case .sleep: same = old.sleep == new.sleep
            case .stress: same = old.stress == new.stress
            case .fatigue: same = old.fatigue == new.fatigue
            }
            if !same { imported.remove(f); overridden.insert(f) }
        }
    }

    /// The fields to import for the topics the user switched on.
    static func enabledFields(_ topics: Set<HealthTopic>) -> Set<HealthField> { Set(topics.flatMap(\.fields)) }
}

/// What Apple Health recorded for training on a day, as far as the campaign counts it: strength work always, runs only when
/// the campaign says runs are part of its training (for example a marathon or Hyrox build, not a bodybuilding one).
enum HealthWorkouts {
    struct Summary: Equatable { var minutes: Int; var title: String; var hasRun: Bool }

    static func summary(strength: Int?, run: Int?, countRuns: Bool) -> Summary? {
        let s = (strength ?? 0) > 0 ? strength! : 0
        let r = countRuns && (run ?? 0) > 0 ? run! : 0
        switch (s > 0, r > 0) {
        case (true, true): return Summary(minutes: s + r, title: "Health recorded a strength workout and a run", hasRun: true)
        case (true, false): return Summary(minutes: s, title: "Health recorded a strength workout", hasRun: false)
        case (false, true): return Summary(minutes: r, title: "Health recorded a run", hasRun: true)
        default: return nil
        }
    }
}
