//
//  ReportsView.swift
//  WithdrawBird   (Screen 15)
//
//  Health journal summary + PDF export (vaccinations, treatments,
//  withdrawal, held product).
//

import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    @State private var shareURL: URL?
    @State private var showShare = false

    private var totalTreatments: Int { data.treatments.count }
    private var activeClocks: Int { WithdrawalEngine.allActiveClocks(in: data.treatments).count }
    private var vaccinationsDone: Int { data.vaccinations.filter { $0.status == .done }.count }
    private var heldCount: Int { data.holds.filter { !$0.isReleased }.count }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                Card {
                    VStack(spacing: 14) {
                        SectionHeader(title: "Summary", systemImage: "chart.bar.fill")
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            statBox("\(data.flocks.count)", "Flocks", "bird.fill", p.amber)
                            statBox("\(totalTreatments)", "Treatments", "pills.fill", p.amber)
                            statBox("\(activeClocks)", "Active clocks", "clock.fill", p.block)
                            statBox("\(vaccinationsDone)", "Vaccinated", "cross.vial.fill", p.clear)
                            statBox("\(heldCount)", "On hold", "lock.fill", p.block)
                            statBox("\(data.history.count)", "Log entries", "list.bullet", p.textSecondary)
                        }
                    }
                }

                AppButton(title: "Export PDF report", icon: "square.and.arrow.up", kind: .primary) {
                    if let url = PDFReportBuilder.makeReport(data: data) {
                        shareURL = url
                        showShare = true
                        Haptics.success()
                    }
                }

                if !data.flocks.isEmpty {
                    SectionHeader(title: "Per flock", systemImage: "square.stack.3d.up.fill")
                    ForEach(data.flocks) { flock in flockSummary(flock) }
                }

                DisclaimerBanner()
                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private func statBox(_ value: String, _ label: String, _ icon: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).foregroundColor(color)
            Text(value).font(AppFont.rounded(20, .heavy)).foregroundColor(p.textPrimary)
            Text(label).font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 12).fill(p.bg))
    }

    private func flockSummary(_ flock: Flock) -> some View {
        let status = WithdrawalEngine.flockStatus(flock, in: data.treatments)
        return Card(padding: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(flock.name).font(AppFont.rounded(15, .bold)).foregroundColor(p.textPrimary)
                    Text("\(data.treatments(for: flock.id).count) treatments · \(data.vaccinations(for: flock.id).count) vaccinations")
                        .font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                }
                Spacer()
                StatusPill(status: status, compact: true)
            }
        }
    }
}
