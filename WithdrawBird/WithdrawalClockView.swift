//
//  WithdrawalClockView.swift
//  WithdrawBird   (Screen 04)
//
//  Active countdowns — big dials per drug, separate egg & meat,
//  red while residue remains, green once clear.
//

import SwiftUI

struct WithdrawalClockView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p

    private var clocks: [WithdrawalClock] {
        WithdrawalEngine.allActiveClocks(in: data.treatments)
            .sorted { $0.daysRemaining < $1.daysRemaining }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                if clocks.isEmpty {
                    Card {
                        EmptyState(icon: "checkmark.seal.fill",
                                   title: "No active withdrawals",
                                   message: "Every product is clean. New treatments will start their clocks here.")
                    }
                } else {
                    ForEach(clocks) { clock in
                        clockCard(clock)
                    }
                }
                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
    }

    private func clockCard(_ c: WithdrawalClock) -> some View {
        let flockName = data.flock(c.flockId)?.name ?? "Flock"
        return Card {
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c.drugName).font(AppFont.rounded(17, .bold)).foregroundColor(p.textPrimary)
                        Text("\(flockName) · \(c.product.label) withdrawal")
                            .font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                    }
                    Spacer()
                    StatusPill(status: c.isClear ? .clean : .onWithdrawal, compact: true)
                }
                WithdrawalDial(progress: c.progress, daysRemaining: c.daysRemaining,
                               product: c.product, isClear: c.isClear, size: 160)
                HStack {
                    infoTile("Cleared on", c.clearDate.dayMonth, "calendar")
                    Divider().frame(height: 28).background(p.divider)
                    infoTile("Total period", "\(c.totalDays)d", "clock")
                    Divider().frame(height: 28).background(p.divider)
                    infoTile("Sale", c.isClear ? "Allowed" : "Blocked", c.isClear ? "checkmark" : "lock.fill")
                }
            }
        }
    }

    private func infoTile(_ label: String, _ value: String, _ icon: String) -> some View {
        VStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: 12)).foregroundColor(p.amber)
            Text(value).font(AppFont.rounded(13, .bold)).foregroundColor(p.textPrimary)
            Text(label).font(AppFont.rounded(10)).foregroundColor(p.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}
