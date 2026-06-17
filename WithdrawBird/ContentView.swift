//
//  ContentView.swift
//  WithdrawBird
//
//  RootView — flow coordinator: Splash → (first launch) Onboarding → Main.
//  Applies the resolved theme + palette to the entire tree.
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject var settings: AppSettings
    @Environment(\.colorScheme) private var systemScheme

    @State private var showSplash = true

    /// The color scheme actually in effect (respecting the theme picker).
    private var resolvedScheme: ColorScheme {
        settings.theme.colorScheme ?? systemScheme
    }

    var body: some View {
        ZStack {
            if showSplash {
                SplashView(isActive: $showSplash)
                    .transition(.opacity)
            } else if !settings.hasCompletedOnboarding {
                OnboardingView()
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(settings.theme.colorScheme)
        .paletteFor(resolvedScheme)
        .animation(.easeInOut(duration: 0.45), value: showSplash)
        .animation(.easeInOut(duration: 0.45), value: settings.hasCompletedOnboarding)
    }
}

#if DEBUG
struct RootView_Previews: PreviewProvider {
    static var previews: some View {
        RootView()
            .environmentObject(AppData())
            .environmentObject(AppSettings())
            .environmentObject(NotificationManager())
    }
}
#endif
