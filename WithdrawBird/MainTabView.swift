//
//  MainTabView.swift
//  WithdrawBird
//
//  Custom amber-styled tab bar. Five tabs, each its own NavigationView.
//

import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case board, clocks, vaccines, records, settings
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .board: return "Board"
        case .clocks: return "Withdrawal"
        case .vaccines: return "Vaccines"
        case .records: return "Records"
        case .settings: return "Settings"
        }
    }
    var icon: String {
        switch self {
        case .board: return "checkmark.shield.fill"
        case .clocks: return "clock.fill"
        case .vaccines: return "cross.vial.fill"
        case .records: return "list.bullet.rectangle.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct MainTabView: View {
    @Environment(\.palette) private var p
    @State private var tab: AppTab = .board

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .board: HealthBoardView(switchTab: { tab = $0 })
                case .clocks: WithdrawalHubView()
                case .vaccines: VaccinationPlanView()
                case .records: RecordsHubView()
                case .settings: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(selected: $tab)
        }
        .ignoresSafeArea(.keyboard)
    }
}

struct CustomTabBar: View {
    @Environment(\.palette) private var p
    @Binding var selected: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { t in
                Button(action: {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { selected = t }
                    Haptics.tap()
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            if selected == t {
                                Circle().fill(p.amber.opacity(0.18)).frame(width: 38, height: 38)
                            }
                            Image(systemName: t.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(selected == t ? p.amber : p.textMuted)
                        }
                        .frame(height: 38)
                        Text(t.title)
                            .font(AppFont.rounded(10, .semibold))
                            .foregroundColor(selected == t ? p.amberActive : p.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 2)
        .background(
            p.card
                .overlay(Rectangle().fill(p.divider).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
