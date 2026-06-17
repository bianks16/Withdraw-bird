//
//  AppSettings.swift
//  WithdrawBird
//
//  App-wide preferences persisted to UserDefaults. Computed accessors
//  fire objectWillChange so every observer (theme, onboarding gate,
//  defaults) updates immediately and the value survives relaunch.
//

import SwiftUI
import Combine

final class AppSettings: ObservableObject {

    private let d = UserDefaults.standard

    private func string(_ key: String, _ fallback: String) -> String { d.string(forKey: key) ?? fallback }
    private func int(_ key: String, _ fallback: Int) -> Int { d.object(forKey: key) == nil ? fallback : d.integer(forKey: key) }
    private func bool(_ key: String, _ fallback: Bool) -> Bool { d.object(forKey: key) == nil ? fallback : d.bool(forKey: key) }
    private func set<T>(_ value: T, _ key: String) {
        objectWillChange.send()
        d.set(value, forKey: key)
    }

    // MARK: Onboarding gate
    var hasCompletedOnboarding: Bool {
        get { bool("hasCompletedOnboarding", false) }
        set { set(newValue, "hasCompletedOnboarding") }
    }

    // MARK: Theme
    var theme: AppTheme {
        get { AppTheme(rawValue: string("appTheme", AppTheme.system.rawValue)) ?? .system }
        set { set(newValue.rawValue, "appTheme") }
    }

    // MARK: Onboarding-set defaults
    var defaultPurpose: FlockPurpose {
        get { FlockPurpose(rawValue: string("defaultPurpose", FlockPurpose.layers.rawValue)) ?? .layers }
        set { set(newValue.rawValue, "defaultPurpose") }
    }
    var defaultTrackLevel: TrackLevel {
        get { TrackLevel(rawValue: string("defaultTrackLevel", TrackLevel.flock.rawValue)) ?? .flock }
        set { set(newValue.rawValue, "defaultTrackLevel") }
    }

    /// Fallback withdrawal periods when a drug doesn't specify its own.
    var defaultEggWithdrawal: Int {
        get { int("defaultEggWithdrawal", 7) }
        set { set(newValue, "defaultEggWithdrawal") }
    }
    var defaultMeatWithdrawal: Int {
        get { int("defaultMeatWithdrawal", 14) }
        set { set(newValue, "defaultMeatWithdrawal") }
    }

    // MARK: Notifications master switch
    var notificationsEnabled: Bool {
        get { bool("notificationsEnabled", true) }
        set { set(newValue, "notificationsEnabled") }
    }

    /// Whether the standard vaccine base was chosen during onboarding.
    var useStandardVaccines: Bool {
        get { bool("useStandardVaccines", true) }
        set { set(newValue, "useStandardVaccines") }
    }

    func resetOnboarding() { hasCompletedOnboarding = false }
}
