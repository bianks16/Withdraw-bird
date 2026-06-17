//
//  WithdrawalHubView.swift
//  WithdrawBird   (Tab 2 container — screens 04 / 05 / 11 / 14)
//

import SwiftUI

enum WithdrawalSection: String, CaseIterable, Identifiable {
    case clocks, sale, holds
    var id: String { rawValue }
    var label: String {
        switch self {
        case .clocks: return "Clocks"
        case .sale: return "Sale Lock"
        case .holds: return "Holds"
        }
    }
}

struct WithdrawalHubView: View {
    @Environment(\.palette) private var p
    @State private var section: WithdrawalSection = .clocks

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                VStack(spacing: 0) {
                    PillSelector(items: WithdrawalSection.allCases, selection: $section, label: { $0.label })
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 6)

                    Group {
                        switch section {
                        case .clocks: WithdrawalClockView()
                        case .sale: SaleLockView()
                        case .holds: EggMeatHoldView()
                        }
                    }
                }
            }
            .navigationTitle("Withdrawal")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: ClearCheckView()) {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                            Text("Clear Check").font(AppFont.rounded(13, .semibold))
                        }.foregroundColor(p.clear)
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
