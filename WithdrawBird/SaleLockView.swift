//
//  SaleLockView.swift
//  WithdrawBird   (Screen 05)
//
//  Product clearance: egg/meat selling is blocked while any
//  withdrawal is still running. Lists exactly what can't go out.
//

import SwiftUI

struct SaleLockView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p

    private struct Row: Identifiable {
        let id = UUID()
        let flock: Flock
        let product: ProductType
        let status: SaleStatus
        let clearDate: Date?
        let days: Int?
    }

    private var rows: [Row] {
        var result: [Row] = []
        for flock in data.flocks {
            for product in flock.purpose.products {
                let status = WithdrawalEngine.saleStatus(flockId: flock.id, product: product, in: data.treatments)
                let date = WithdrawalEngine.soonestClear(flockId: flock.id, product: product, in: data.treatments)
                let days = WithdrawalEngine.daysUntilClear(flockId: flock.id, product: product, in: data.treatments)
                result.append(Row(flock: flock, product: product, status: status, clearDate: date, days: days))
            }
        }
        return result
    }

    var body: some View {
        let blocked = rows.filter { $0.status == .onWithdrawal }
        let clear = rows.filter { $0.status == .clean }

        return ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                if data.flocks.isEmpty {
                    Card { EmptyState(icon: "lock.open", title: "Nothing to sell yet",
                                      message: "Add flocks and treatments to see sale clearance here.") }
                } else {
                    Card {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle().fill((blocked.isEmpty ? p.clear : p.block).opacity(0.15)).frame(width: 56, height: 56)
                                Image(systemName: blocked.isEmpty ? "lock.open.fill" : "lock.fill")
                                    .font(.system(size: 24)).foregroundColor(blocked.isEmpty ? p.clear : p.block)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(blocked.isEmpty ? "All product clear" : "\(blocked.count) item\(blocked.count == 1 ? "" : "s") blocked")
                                    .font(AppFont.rounded(18, .heavy))
                                    .foregroundColor(blocked.isEmpty ? p.clear : p.block)
                                Text(blocked.isEmpty ? "Everything is safe to sell." : "Cannot mark these as sellable.")
                                    .font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                            }
                            Spacer()
                        }
                    }

                    if !blocked.isEmpty {
                        SectionHeader(title: "Blocked — do not sell", systemImage: "exclamationmark.octagon.fill")
                        ForEach(blocked) { saleRow($0) }
                    }
                    if !clear.isEmpty {
                        SectionHeader(title: "Cleared", systemImage: "checkmark.seal.fill")
                        ForEach(clear) { saleRow($0) }
                    }
                }
                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
    }

    private func saleRow(_ r: Row) -> some View {
        let blocked = r.status == .onWithdrawal
        return Card(padding: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill((blocked ? p.block : p.clear).opacity(0.15)).frame(width: 40, height: 40)
                    Image(systemName: r.product.icon).foregroundColor(blocked ? p.block : p.clear)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(r.flock.name) · \(r.product.label)")
                        .font(AppFont.rounded(15, .semibold)).foregroundColor(p.textPrimary)
                    if blocked, let days = r.days, let date = r.clearDate {
                        Text("Clears in \(days)d · \(date.dayMonth)")
                            .font(AppFont.rounded(12)).foregroundColor(p.block)
                    } else {
                        Text("Safe to sell").font(AppFont.rounded(12)).foregroundColor(p.clear)
                    }
                }
                Spacer()
                Image(systemName: blocked ? "lock.fill" : "checkmark.circle.fill")
                    .foregroundColor(blocked ? p.block : p.clear)
            }
        }
    }
}
