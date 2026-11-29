import Foundation

/// Turns what Apple Health records about recovery into the 1 to 5 stress and fatigue ratings. Health holds no such
/// scores, so the scale is ours: a day is compared with the person's own recent days, never with other people.
/// An HRV 15% under their usual, or a resting heart rate 5 bpm over it, each count as one unit of strain.
/// It is an estimate from the numbers, so the person can always change the rating.
enum RecoveryScore {
    static let baselineDays = 28
    static let minBaselineDays = 5

    /// Average of the readings in the `baselineDays` before `day`, when there are enough of them.
    static func baseline(_ readings: [Date: Double], before day: Date, calendar cal: Calendar = .current) -> Double? {
        let d = cal.startOfDay(for: day)
        let from = cal.date(byAdding: .day, value: -baselineDays, to: d)!
        let vals = readings.filter { $0.key >= from && $0.key < d }.map(\.value)
        guard vals.count >= minBaselineDays else { return nil }
        return vals.reduce(0, +) / Double(vals.count)
    }

    /// Strain relative to the usual: 0 is a typical day, positive is more strain, negative is better recovered.
    static func strain(hrv: Double?, hrvBaseline: Double?, restingHR: Double?, restingBaseline: Double?) -> Double? {
        var parts: [Double] = []
        if let hrv, let b = hrvBaseline, b > 0 { parts.append(((b - hrv) / b) / 0.15) }
        if let restingHR, let b = restingBaseline { parts.append((restingHR - b) / 5) }
        guard !parts.isEmpty else { return nil }
        return parts.reduce(0, +) / Double(parts.count)
    }

    static func rating(forStrain s: Double) -> Int {
        switch s {
        case ..<(-0.5): 1
        case ..<0.25: 2
        case ..<0.9: 3
        case ..<1.6: 4
        default: 5
        }
    }

    /// Stress: how far HRV and resting heart rate sit from the person's usual.
    static func stress(strain: Double?) -> Int? { strain.map(rating(forStrain:)) }

    /// Fatigue: the same strain, plus last night's sleep (a poor night adds, a good one takes off).
    static func fatigue(strain: Double?, sleepScore: Int?) -> Int? {
        guard strain != nil || sleepScore != nil else { return nil }
        let sleepPart = sleepScore.map { Double(3 - $0) * 0.4 } ?? 0
        return rating(forStrain: (strain ?? 0) + sleepPart)
    }
}
