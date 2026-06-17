//
//  ClearCheckView.swift
//  WithdrawBird   (Screen 14)
//
//  Pre-sale gate: confirms every withdrawal is finished and product
//  is clean before you ship. A clear go / no-go verdict.
//

import SwiftUI

struct ClearCheckView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    @State private var flockId: UUID? = nil   // nil == all flocks

    private var scopedFlocks: [Flock] {
        if let id = flockId { return data.flocks.filter { $0.id == id } }
        return data.flocks
    }

    private var blockingClocks: [WithdrawalClock] {
        scopedFlocks.flatMap { WithdrawalEngine.activeClocks(flockId: $0.id, in: data.treatments) }
    }
    private var activeHolds: [ProductHold] {
        data.holds.filter { hold in
            !hold.isReleased && scopedFlocks.contains { $0.id == hold.flockId }
        }
    }
    private var ready: Bool { blockingClocks.isEmpty && activeHolds.isEmpty && !scopedFlocks.isEmpty }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    scopePicker
                    verdictCard
                    checklistCard
                    Color.clear.frame(height: 30)
                }
                .padding(16)
            }
        }
        .navigationTitle("Clear Check")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var scopePicker: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                Text("Scope").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                Menu {
                    Button("All flocks") { flockId = nil }
                    ForEach(data.flocks) { f in Button(f.name) { flockId = f.id } }
                } label: {
                    HStack {
                        Text(flockId == nil ? "All flocks" : (data.flock(flockId)?.name ?? "Flock"))
                            .font(AppFont.rounded(15, .medium)).foregroundColor(p.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 12)).foregroundColor(p.textSecondary)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(p.bg))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.border, lineWidth: 1))
                }
            }
        }
    }

    private var verdictCard: some View {
        Card {
            VStack(spacing: 12) {
                ZStack {
                    Circle().fill((ready ? p.clear : p.block).opacity(0.15)).frame(width: 96, height: 96)
                    Image(systemName: ready ? "checkmark.seal.fill" : "xmark.octagon.fill")
                        .font(.system(size: 46)).foregroundColor(ready ? p.clear : p.block)
                }
                Text(ready ? "Ready to ship" : "Not clear yet")
                    .font(AppFont.rounded(24, .heavy)).foregroundColor(ready ? p.clear : p.block)
                Text(scopedFlocks.isEmpty
                     ? "Add a flock to run a clear check."
                     : (ready ? "All withdrawals finished and product is clean."
                              : "\(blockingClocks.count) withdrawal\(blockingClocks.count == 1 ? "" : "s") and \(activeHolds.count) hold\(activeHolds.count == 1 ? "" : "s") still pending."))
                    .font(AppFont.rounded(13)).foregroundColor(p.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var checklistCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Checklist", systemImage: "list.bullet.clipboard.fill")
                checkRow("All withdrawal clocks finished", blockingClocks.isEmpty)
                checkRow("No product on hold", activeHolds.isEmpty)
                checkRow("At least one flock in scope", !scopedFlocks.isEmpty)

                if !blockingClocks.isEmpty {
                    Divider().background(p.divider)
                    Text("Pending withdrawals").font(AppFont.rounded(13, .semibold)).foregroundColor(p.block)
                    ForEach(blockingClocks) { c in
                        HStack {
                            Image(systemName: c.product.icon).font(.system(size: 11)).foregroundColor(p.block)
                            Text("\(data.flock(c.flockId)?.name ?? "Flock") · \(c.drugName) (\(c.product.label))")
                                .font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                            Spacer()
                            Text("\(c.daysRemaining)d").font(AppFont.rounded(12, .bold)).foregroundColor(p.block)
                        }
                    }
                }
            }
        }
    }

    private func checkRow(_ text: String, _ ok: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: ok ? "checkmark.circle.fill" : "circle")
                .foregroundColor(ok ? p.clear : p.textMuted)
            Text(text).font(AppFont.rounded(14, .medium)).foregroundColor(p.textPrimary)
            Spacer()
        }
    }
}
