//
//  BoosterScheduleView.swift
//  WithdrawBird   (Screen 10)
//
//  Repeat doses & revaccinations — the next steps after a primary
//  shot, with reminders already scheduled.
//

import SwiftUI

struct BoosterScheduleView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p

    /// Records that are boosters or carry a repeat interval.
    private var boosters: [VaccinationRecord] {
        data.vaccinations
            .filter { $0.repeatDays != nil || $0.vaccineName.lowercased().contains("booster") }
            .sorted { $0.dueDate < $1.dueDate }
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    Card {
                        HStack(spacing: 12) {
                            Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 26)).foregroundColor(p.amber)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Repeat doses & boosters").font(AppFont.rounded(16, .bold)).foregroundColor(p.textPrimary)
                                Text("Marking a primary dose done auto-creates its booster.").font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                            }
                            Spacer()
                        }
                    }
                    if boosters.isEmpty {
                        Card { EmptyState(icon: "arrow.triangle.2.circlepath",
                                          title: "No boosters scheduled",
                                          message: "Vaccines with a repeat interval will appear here as boosters.") }
                    } else {
                        ForEach(boosters) { b in boosterRow(b) }
                    }
                    Color.clear.frame(height: 30)
                }
                .padding(16)
            }
        }
        .navigationTitle("Boosters")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func boosterRow(_ v: VaccinationRecord) -> some View {
        let flockName = data.flock(v.flockId)?.name ?? "Flock"
        let color: Color = v.status == .done ? p.clear : p.attention
        return Card(padding: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(color.opacity(0.15)).frame(width: 40, height: 40)
                    Image(systemName: "syringe.fill").foregroundColor(color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(v.vaccineName).font(AppFont.rounded(15, .semibold)).foregroundColor(p.textPrimary)
                    Text(flockName).font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                    if let r = v.repeatDays {
                        Text("Repeats every \(r / 7)w").font(AppFont.rounded(11)).foregroundColor(p.textMuted)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(v.status.label).font(AppFont.rounded(11, .bold)).foregroundColor(color)
                    Text(v.dueDate.dayMonth).font(AppFont.rounded(12, .semibold)).foregroundColor(p.textSecondary)
                }
            }
        }
    }
}
