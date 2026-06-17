//
//  HistoryView.swift
//  WithdrawBird   (Screen 16)
//
//  Activity feed: vaccinated / treated / withdrawal started / cleared
//  / held / released, newest first.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p

    private func color(for kind: HistoryKind) -> Color {
        switch kind {
        case .cleared, .holdReleased: return p.clear
        case .withdrawalStarted, .holdAdded: return p.block
        case .vaccinated: return p.attention
        case .treated: return p.amber
        default: return p.textSecondary
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 10) {
                if data.history.isEmpty {
                    Card { EmptyState(icon: "clock.arrow.circlepath", title: "No activity yet",
                                      message: "Treatments, vaccinations and clearances will appear here.") }
                } else {
                    ForEach(data.history) { event in
                        Card(padding: 12) {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle().fill(color(for: event.kind).opacity(0.15)).frame(width: 38, height: 38)
                                    Image(systemName: event.kind.icon).foregroundColor(color(for: event.kind))
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(event.title).font(AppFont.rounded(14, .semibold)).foregroundColor(p.textPrimary)
                                    Text(event.detail).font(AppFont.rounded(12)).foregroundColor(p.textSecondary)
                                }
                                Spacer()
                                Text(event.date.timeAgo).font(AppFont.rounded(10)).foregroundColor(p.textMuted)
                            }
                        }
                    }
                }
                Color.clear.frame(height: 90)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
    }
}
