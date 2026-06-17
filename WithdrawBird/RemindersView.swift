//
//  RemindersView.swift
//  WithdrawBird   (Screen 17)
//
//  Real scheduled notifications: vaccination due, repeat dose, end of
//  egg/meat withdrawal, release hold. Reflects pending requests.
//

import SwiftUI
import UserNotifications

struct RemindersView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    statusCard
                    legendCard
                    if notifications.pending.isEmpty {
                        Card { EmptyState(icon: "bell.slash", title: "No reminders scheduled",
                                          message: "Add treatments or vaccinations to schedule reminders.") }
                    } else {
                        HStack {
                            SectionHeader(title: "Scheduled (\(notifications.pending.count))", systemImage: "bell.fill")
                            Button("Clear all") { notifications.cancelAll(); Haptics.warning() }
                                .font(AppFont.rounded(13, .semibold)).foregroundColor(p.block)
                        }
                        ForEach(notifications.pending, id: \.identifier) { req in reminderRow(req) }
                    }
                    Color.clear.frame(height: 30)
                }
                .padding(16)
            }
        }
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { notifications.refreshAuthStatus() }
    }

    private var statusCard: some View {
        Card {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill((notifications.authorized ? p.clear : p.attention).opacity(0.15)).frame(width: 52, height: 52)
                    Image(systemName: notifications.authorized ? "bell.fill" : "bell.badge.fill")
                        .font(.system(size: 22)).foregroundColor(notifications.authorized ? p.clear : p.attention)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(notifications.authorized ? "Notifications on" : "Notifications off")
                        .font(AppFont.rounded(16, .bold)).foregroundColor(p.textPrimary)
                    Text(notifications.authorized ? "Reminders will be delivered." : "Enable to receive reminders.")
                        .font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                }
                Spacer()
                if !notifications.authorized {
                    Button("Enable") { notifications.requestAuthorization() }
                        .font(AppFont.rounded(13, .bold)).foregroundColor(p.amberActive)
                }
            }
        }
    }

    private var legendCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "What you'll be reminded of", systemImage: "list.bullet")
                legendRow("cross.vial.fill", "Vaccination due by age", p.attention)
                legendRow("arrow.triangle.2.circlepath", "Repeat dose / booster", p.amber)
                legendRow("oval.portrait.fill", "End of egg withdrawal", p.block)
                legendRow("fork.knife", "End of meat withdrawal", p.block)
                legendRow("lock.open.fill", "Hold can be released", p.clear)
            }
        }
    }

    private func legendRow(_ icon: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(color).frame(width: 22)
            Text(text).font(AppFont.rounded(13)).foregroundColor(p.textPrimary)
            Spacer()
        }
    }

    private func reminderRow(_ req: UNNotificationRequest) -> some View {
        let date = (req.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()
        return Card(padding: 12) {
            HStack(spacing: 12) {
                Image(systemName: "bell.fill").foregroundColor(p.amber)
                VStack(alignment: .leading, spacing: 2) {
                    Text(req.content.title).font(AppFont.rounded(14, .semibold)).foregroundColor(p.textPrimary)
                    Text(req.content.body).font(AppFont.rounded(11)).foregroundColor(p.textSecondary).lineLimit(2)
                }
                Spacer()
                if let d = date {
                    Text(d.dayMonth).font(AppFont.rounded(11, .semibold)).foregroundColor(p.textSecondary)
                }
            }
        }
    }
}
