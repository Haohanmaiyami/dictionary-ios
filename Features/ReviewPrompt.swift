//
//  ReviewPrompt.swift
//  DictionaryApp
//
//  The system rating request, shown once: not before a day has passed since
//  the first launch, and never while a translation is running.
//

import Foundation

enum ReviewPrompt {
    private static let firstLaunchKey = "wen.firstLaunchDate"
    private static let askedKey = "wen.reviewRequested"
    private static let minimumAge: TimeInterval = 24 * 60 * 60

    /// Set by the AI screen while a translation is in progress.
    static var isTranslating = false

    static func recordFirstLaunch(defaults: UserDefaults = .standard) {
        if defaults.object(forKey: firstLaunchKey) == nil {
            defaults.set(Date(), forKey: firstLaunchKey)
        }
    }

    static func shouldAsk(now: Date = Date(), defaults: UserDefaults = .standard) -> Bool {
        guard !isTranslating, !defaults.bool(forKey: askedKey),
              let first = defaults.object(forKey: firstLaunchKey) as? Date else { return false }
        return now.timeIntervalSince(first) >= minimumAge
    }

    static func markAsked(defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: askedKey)
    }
}
