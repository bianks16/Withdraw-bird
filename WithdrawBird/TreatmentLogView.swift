//
//  TreatmentLogView.swift
//  WithdrawBird   (Screen 08)
//
//  Full treatment history: drug, dose, route, course, withdrawal —
//  with the resulting clear dates. Delete cancels its reminders.
//

import SwiftUI

struct TreatmentLogView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p

    private var sorted: [Treatment] { data.treatments.sorted { $0.startDate > $1.startDate } }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                if sorted.isEmpty {
                    Card { EmptyState(icon: "list.bullet.rectangle", title: "No treatments logged",
                                      message: "Logged treatments and their withdrawal clocks appear here.") }
                } else {
                    ForEach(sorted) { t in treatmentCard(t) }
                }
                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
    }

    private func treatmentCard(_ t: Treatment) -> some View {
        let flockName = data.flock(t.flockId)?.name ?? "Flock"
        let eggClear = Date() >= t.eggClearDate
        let meatClear = Date() >= t.meatClearDate
        return Card(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ZStack {
                        Circle().fill(p.amber.opacity(0.15)).frame(width: 40, height: 40)
                        Image(systemName: t.route.icon).foregroundColor(p.amber)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t.drugName).font(AppFont.rounded(16, .bold)).foregroundColor(p.textPrimary)
                        Text("\(flockName) · \(t.startDate.shortDate)").font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                    }
                    Spacer()
                    Menu {
                        Button("Delete") { data.deleteTreatment(t, notifications: notifications) }
                    } label: { Image(systemName: "ellipsis.circle").foregroundColor(p.textSecondary) }
                }
                HStack(spacing: 8) {
                    Chip(text: t.dose.isEmpty ? "—" : t.dose, icon: "scalemass")
                    Chip(text: t.route.label, icon: t.route.icon)
                    Chip(text: "\(t.courseDays)d course", icon: "calendar")
                }
                Divider().background(p.divider)
                HStack {
                    clearTag(.egg, t.eggWithdrawalDays, t.eggClearDate, eggClear)
                    Spacer()
                    clearTag(.meat, t.meatWithdrawalDays, t.meatClearDate, meatClear)
                }
            }
        }
    }

    private func clearTag(_ product: ProductType, _ days: Int, _ date: Date, _ cleared: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: product.icon).font(.system(size: 12)).foregroundColor(cleared ? p.clear : p.block)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(product.label) \(days)d").font(AppFont.rounded(11, .semibold)).foregroundColor(p.textPrimary)
                Text(cleared ? "Clear" : "By \(date.dayMonth)").font(AppFont.rounded(10)).foregroundColor(cleared ? p.clear : p.block)
            }
        }
    }
}
