//
//  SettingsView.swift
//  WithdrawBird   (Screen 18)
//
//  Every control fully wired: live theme, defaults, real notification
//  authorization, catalog/schedule management, backup & reset.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p

    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var showResetConfirm = false

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        appearanceCard
                        defaultsCard
                        notificationsCard
                        manageCard
                        dataCard
                        aboutCard
                        Color.clear.frame(height: 90)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Settings")
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showShare) { if let url = shareURL { ShareSheet(items: [url]) } }
        .alert(isPresented: $showResetConfirm) {
            Alert(title: Text("Reset all data?"),
                  message: Text("Deletes all flocks, treatments, vaccinations, holds, notes and photos. Catalog and schedule return to defaults."),
                  primaryButton: .destructive(Text("Reset")) {
                      data.resetAllData(notifications: notifications)
                      Haptics.warning()
                  },
                  secondaryButton: .cancel())
        }
    }

    // MARK: Appearance (live theme)

    private var appearanceCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Appearance", systemImage: "paintbrush.fill")
                PillSelector(items: AppTheme.allCases,
                             selection: Binding(get: { settings.theme }, set: { settings.theme = $0 }),
                             label: { $0.label }, icon: { $0.icon })
                Text("Switches the whole app immediately and is remembered.")
                    .font(AppFont.rounded(11)).foregroundColor(p.textMuted)
            }
        }
    }

    // MARK: Defaults

    private var defaultsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Defaults", systemImage: "slider.horizontal.3")
                VStack(alignment: .leading, spacing: 6) {
                    Text("New flock purpose").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                    PillSelector(items: FlockPurpose.allCases,
                                 selection: Binding(get: { settings.defaultPurpose }, set: { settings.defaultPurpose = $0 }),
                                 label: { $0.label })
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Tracking level").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                    PillSelector(items: TrackLevel.allCases,
                                 selection: Binding(get: { settings.defaultTrackLevel }, set: { settings.defaultTrackLevel = $0 }),
                                 label: { $0.label })
                }
                StepperField(label: "Default egg withdrawal",
                             value: Binding(get: { settings.defaultEggWithdrawal }, set: { settings.defaultEggWithdrawal = $0 }),
                             range: 0...90)
                StepperField(label: "Default meat withdrawal",
                             value: Binding(get: { settings.defaultMeatWithdrawal }, set: { settings.defaultMeatWithdrawal = $0 }),
                             range: 0...120)
                Toggle(isOn: Binding(get: { settings.useStandardVaccines }, set: { settings.useStandardVaccines = $0 })) {
                    Text("Use standard vaccine set for new flocks").font(AppFont.rounded(13, .medium)).foregroundColor(p.textPrimary)
                }.toggleStyle(SwitchToggleStyle(tint: p.amber))
            }
        }
    }

    // MARK: Notifications

    private var notificationsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Reminders", systemImage: "bell.fill")
                Toggle(isOn: Binding(get: { settings.notificationsEnabled }, set: { v in
                    settings.notificationsEnabled = v
                    if v { notifications.requestAuthorization() } else { notifications.cancelAll() }
                })) {
                    Text("Enable reminders").font(AppFont.rounded(14, .medium)).foregroundColor(p.textPrimary)
                }.toggleStyle(SwitchToggleStyle(tint: p.amber))

                HStack {
                    Image(systemName: notifications.authorized ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                        .foregroundColor(notifications.authorized ? p.clear : p.attention)
                    Text(notifications.authorized ? "System permission granted" : "System permission needed")
                        .font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                    Spacer()
                    if !notifications.authorized {
                        Button("Allow") { notifications.requestAuthorization() }
                            .font(AppFont.rounded(13, .bold)).foregroundColor(p.amberActive)
                    }
                }
                NavigationLink(destination: RemindersView()) {
                    settingsLinkRow("bell.badge", "View scheduled reminders")
                }
            }
        }
    }

    // MARK: Manage

    private var manageCard: some View {
        Card {
            VStack(spacing: 0) {
                NavigationLink(destination: DrugCatalogView()) { settingsLinkRow("pills.fill", "Drug catalog") }
                Divider().background(p.divider)
                NavigationLink(destination: VaccineTemplatesView()) { settingsLinkRow("cross.vial.fill", "Vaccine schedule") }
                Divider().background(p.divider)
                NavigationLink(destination: DiseaseNoteView()) { settingsLinkRow("stethoscope", "Disease notes") }
            }
        }
    }

    // MARK: Data

    private var dataCard: some View {
        Card {
            VStack(spacing: 12) {
                SectionHeader(title: "Data", systemImage: "externaldrive.fill")
                AppButton(title: "Export backup (JSON)", icon: "square.and.arrow.up", kind: .secondary) {
                    if let url = data.exportBackupURL() { shareURL = url; showShare = true; Haptics.success() }
                }
                AppButton(title: "Replay onboarding", icon: "arrow.counterclockwise", kind: .secondary) {
                    settings.resetOnboarding()
                }
                AppButton(title: "Reset all data", icon: "trash", kind: .block) { showResetConfirm = true }
            }
        }
    }

    // MARK: About

    private var aboutCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "About", systemImage: "info.circle.fill")
                Text("Withdraw Bird").font(AppFont.rounded(16, .bold)).foregroundColor(p.textPrimary)
                Text("Treat safe. Sell clean.").font(AppFont.rounded(12, .medium)).foregroundColor(p.amberActive)
                DisclaimerBanner()
            }
        }
    }

    private func settingsLinkRow(_ icon: String, _ title: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundColor(p.amber).frame(width: 24)
            Text(title).font(AppFont.rounded(15, .medium)).foregroundColor(p.textPrimary)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(p.textMuted)
        }
        .padding(.vertical, 12)
    }
}
