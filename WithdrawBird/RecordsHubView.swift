//
//  RecordsHubView.swift
//  WithdrawBird   (Tab 4 container — screens 08 / 15 / 16, links to 09 / 12 / 17)
//

import SwiftUI

enum RecordsSection: String, CaseIterable, Identifiable {
    case history, treatments, reports
    var id: String { rawValue }
    var label: String {
        switch self {
        case .history: return "History"
        case .treatments: return "Log"
        case .reports: return "Reports"
        }
    }
}

struct RecordsHubView: View {
    @Environment(\.palette) private var p
    @State private var section: RecordsSection = .history

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                VStack(spacing: 0) {
                    PillSelector(items: RecordsSection.allCases, selection: $section, label: { $0.label })
                        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 6)
                    Group {
                        switch section {
                        case .history: HistoryView()
                        case .treatments: TreatmentLogView()
                        case .reports: ReportsView()
                        }
                    }
                }
            }
            .navigationTitle("Records")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        NavigationLink(destination: DiseaseNoteView()) { Label("Disease notes", systemImage: "stethoscope") }
                        NavigationLink(destination: MarkerPhotoView()) { Label("Photos", systemImage: "photo.on.rectangle") }
                        NavigationLink(destination: RemindersView()) { Label("Reminders", systemImage: "bell.fill") }
                    } label: {
                        Image(systemName: "ellipsis.circle").foregroundColor(p.amber)
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
