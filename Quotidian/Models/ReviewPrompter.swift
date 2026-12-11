import Foundation

/// Decides when to show Apple's "Enjoying Quotidian?" rating prompt.
///
/// We ask only at a happy moment: right after the streak celebration, once
/// the reader has kept a streak for a week or more. We wait at least 90 days
/// between asks and ask at most once per app version. Apple also caps the
/// prompt at three times a year and may choose not to show it at all.
enum ReviewPrompter {
    static let minimumStreak = 7
    static let daysBetweenAsks = 90

    private static let lastAskDateKey = "review.lastAskDate"
    private static let lastAskVersionKey = "review.lastAskVersion"

    static func shouldAsk(streak: Int, defaults: UserDefaults = .standard, now: Date = Date()) -> Bool {
        guard streak >= minimumStreak else { return false }

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        if defaults.string(forKey: lastAskVersionKey) == version { return false }

        if let last = defaults.object(forKey: lastAskDateKey) as? Date,
           let days = Calendar.current.dateComponents([.day], from: last, to: now).day,
           days < daysBetweenAsks {
            return false
        }
        return true
    }

    static func recordAsk(defaults: UserDefaults = .standard, now: Date = Date()) {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        defaults.set(now, forKey: lastAskDateKey)
        defaults.set(version, forKey: lastAskVersionKey)
    }
}
