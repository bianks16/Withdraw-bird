//
//  WithdrawBirdApp.swift
//  WithdrawBird
//
//  App entry. Injects the three shared stores and applies the
//  user-selected theme app-wide. Flow: Splash → Onboarding → Main.
//

import SwiftUI

@main
struct WithdrawBirdApp: App {
    @StateObject private var data = AppData()
    @StateObject private var settings = AppSettings()
    @StateObject private var notifications = NotificationManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(data)
                .environmentObject(settings)
                .environmentObject(notifications)
        }
    }
}
