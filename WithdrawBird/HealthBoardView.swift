//
//  HealthBoardView.swift
//  WithdrawBird   (Screen 01 — main)
//
//  Flocks with big "product clean / on withdrawal" status, active
//  treatments, running clocks and next vaccinations. Quick actions.
//

import SwiftUI

struct HealthBoardView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p

    var switchTab: (AppTab) -> Void

    @State private var showAddFlock = false
    @State private var showAddTreatment = false

    private var onWithdrawalCount: Int {
        data.flocks.filter { WithdrawalEngine.flockStatus($0, in: data.treatments) == .onWithdrawal }.count
    }

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        summaryBanner
                        quickActions
                        if data.flocks.isEmpty {
                            Card { EmptyState(icon: "bird",
                                              title: "No flocks yet",
                                              message: "Add your first flock to start tracking treatments, withdrawal and vaccinations.") }
                            AppButton(title: "Add Flock", icon: "plus", kind: .secondary) { showAddFlock = true }
                        } else {
                            SectionHeader(title: "Your flocks", systemImage: "square.stack.3d.up.fill")
                            ForEach(data.flocks) { flock in
                                NavigationLink(destination: FlockDetailView(flock: flock)) {
                                    FlockStatusCard(flock: flock)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        DisclaimerBanner()
                        Color.clear.frame(height: 90)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Health Board")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showAddFlock = true }) {
                        Image(systemName: "plus.circle.fill").foregroundColor(p.amber)
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showAddFlock) { AddFlockView() }
        .sheet(isPresented: $showAddTreatment) { AddTreatmentView() }
    }

    private var summaryBanner: some View {
        let allClean = onWithdrawalCount == 0
        return Card {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(allClean ? "Product clean" : "On withdrawal")
                            .font(AppFont.rounded(26, .heavy))
                            .foregroundColor(allClean ? p.clear : p.block)
                        Text(allClean
                             ? "All flocks are clear to sell."
                             : "\(onWithdrawalCount) flock\(onWithdrawalCount == 1 ? "" : "s") cannot sell yet.")
                            .font(AppFont.rounded(13))
                            .foregroundColor(p.textSecondary)
                    }
                    Spacer()
                    ZStack {
                        Circle()
                            .fill((allClean ? p.clear : p.block).opacity(0.15))
                            .frame(width: 64, height: 64)
                        Image(systemName: allClean ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 30))
                            .foregroundColor(allClean ? p.clear : p.block)
                    }
                }
                HStack(spacing: 10) {
                    statTile("\(data.flocks.count)", "Flocks", "bird.fill", p.amber)
                    statTile("\(WithdrawalEngine.allActiveClocks(in: data.treatments).count)", "Clocks", "clock.fill", p.block)
                    statTile("\(upcomingVaccineCount)", "Vax due", "cross.vial.fill", p.attention)
                }
            }
        }
    }

    private var upcomingVaccineCount: Int {
        let soon = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
        return data.vaccinations.filter { $0.status == .planned && $0.dueDate <= soon }.count
    }

    private func statTile(_ value: String, _ label: String, _ icon: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).foregroundColor(color)
            Text(value).font(AppFont.rounded(18, .heavy)).foregroundColor(p.textPrimary)
            Text(label).font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12).fill(p.bg))
    }

    private var quickActions: some View {
        HStack(spacing: 10) {
            quickButton("Add Treatment", "pills.fill", p.amber) {
                if data.flocks.isEmpty { showAddFlock = true } else { showAddTreatment = true }
            }
            quickButton("Vaccine Plan", "cross.vial.fill", p.clear) { switchTab(.vaccines) }
            quickButton("Withdrawal", "clock.fill", p.block) { switchTab(.clocks) }
        }
    }

    private func quickButton(_ title: String, _ icon: String, _ color: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: { Haptics.tap(); action() }) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 20)).foregroundColor(.white)
                Text(title).font(AppFont.rounded(11, .bold)).foregroundColor(.white)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 14).fill(color))
            .shadow(color: color.opacity(0.3), radius: 6, y: 3)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Flock status card

struct FlockStatusCard: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    let flock: Flock

    var body: some View {
        let status = WithdrawalEngine.flockStatus(flock, in: data.treatments)
        let clocks = WithdrawalEngine.activeClocks(flockId: flock.id, in: data.treatments)
        let nextVax = data.vaccinations(for: flock.id).first { $0.status == .planned }

        return Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ZStack {
                        Circle().fill(p.amber.opacity(0.15)).frame(width: 44, height: 44)
                        Image(systemName: flock.purpose.icon).foregroundColor(p.amber)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(flock.name).font(AppFont.rounded(17, .bold)).foregroundColor(p.textPrimary)
                        Text("\(flock.purpose.label) · \(flock.count) birds · \(flock.ageDescription)")
                            .font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                    }
                    Spacer()
                    StatusPill(status: status, compact: true)
                }

                if !clocks.isEmpty {
                    Divider().background(p.divider)
                    ForEach(clocks.prefix(2)) { c in
                        HStack(spacing: 8) {
                            Image(systemName: c.product.icon).font(.system(size: 12)).foregroundColor(p.block)
                            Text("\(c.drugName) · \(c.product.label)")
                                .font(AppFont.rounded(12, .medium)).foregroundColor(p.textPrimary)
                            Spacer()
                            Text("\(c.daysRemaining)d left")
                                .font(AppFont.rounded(12, .bold)).foregroundColor(p.block)
                        }
                    }
                    if clocks.count > 2 {
                        Text("+\(clocks.count - 2) more").font(AppFont.rounded(11)).foregroundColor(p.textMuted)
                    }
                }

                if let v = nextVax {
                    HStack(spacing: 8) {
                        Image(systemName: "cross.vial.fill").font(.system(size: 12)).foregroundColor(p.attention)
                        Text("Next: \(v.vaccineName)").font(AppFont.rounded(12, .medium)).foregroundColor(p.textSecondary)
                        Spacer()
                        Text(v.dueDate.dayMonth).font(AppFont.rounded(12, .semibold)).foregroundColor(p.textSecondary)
                    }
                }
            }
        }
    }
}
