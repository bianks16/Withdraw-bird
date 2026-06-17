//
//  DrugCatalogView.swift
//  WithdrawBird   (Screen 07)
//
//  User-built catalog of drugs with their egg/meat withdrawal
//  periods, default dose and route. Edited from the package/label.
//

import SwiftUI

struct DrugCatalogView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    @State private var editing: Drug?
    @State private var showAdd = false

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    AppButton(title: "Add Drug", icon: "plus", kind: .primary) { showAdd = true }
                    DisclaimerBanner()
                    if data.drugs.isEmpty {
                        Card { EmptyState(icon: "pills", title: "No drugs yet",
                                          message: "Add a drug with its withdrawal periods from the package.") }
                    } else {
                        ForEach(data.drugs) { drug in drugRow(drug) }
                    }
                    Color.clear.frame(height: 30)
                }
                .padding(16)
            }
        }
        .navigationTitle("Drug Catalog")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAdd) { AddEditDrugView() }
        .sheet(item: $editing) { d in AddEditDrugView(editing: d) }
    }

    private func drugRow(_ drug: Drug) -> some View {
        Card(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    ZStack {
                        Circle().fill(p.amber.opacity(0.15)).frame(width: 40, height: 40)
                        Image(systemName: "pills.fill").foregroundColor(p.amber)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(drug.name).font(AppFont.rounded(16, .bold)).foregroundColor(p.textPrimary)
                        Text("\(drug.defaultRoute.label)\(drug.defaultDose.isEmpty ? "" : " · \(drug.defaultDose)")")
                            .font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                    }
                    Spacer()
                    Menu {
                        Button("Edit") { editing = drug }
                        Button("Delete") { data.deleteDrug(drug) }
                    } label: { Image(systemName: "ellipsis.circle").foregroundColor(p.textSecondary) }
                }
                HStack(spacing: 10) {
                    withdrawalChip(.egg, drug.eggWithdrawalDays)
                    withdrawalChip(.meat, drug.meatWithdrawalDays)
                }
                if !drug.notes.isEmpty {
                    Text(drug.notes).font(AppFont.rounded(12)).foregroundColor(p.textMuted)
                }
            }
        }
    }

    private func withdrawalChip(_ product: ProductType, _ days: Int?) -> some View {
        HStack(spacing: 6) {
            Image(systemName: product.icon).font(.system(size: 11))
            Text(days == nil ? "\(product.label): default" : "\(product.label): \(days!)d")
                .font(AppFont.rounded(12, .semibold))
        }
        .foregroundColor(p.textSecondary)
        .padding(.vertical, 6).padding(.horizontal, 10)
        .background(Capsule().fill(p.bgSecondary))
    }
}

// MARK: - Add / edit drug

struct AddEditDrugView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentationMode

    var editing: Drug?

    @State private var name = ""
    @State private var useEggDefault = false
    @State private var eggDays = 7
    @State private var useMeatDefault = false
    @State private var meatDays = 14
    @State private var dose = ""
    @State private var route: DoseRoute = .water
    @State private var notes = ""

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                LabeledField(label: "Drug name", placeholder: "e.g. Amoxicillin", text: $name)
                                LabeledField(label: "Default dose", placeholder: "e.g. 15 mg/kg", text: $dose)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Default route").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                                    PillSelector(items: DoseRoute.allCases, selection: $route, label: { $0.label }, icon: { $0.icon })
                                }
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                SectionHeader(title: "Withdrawal periods", systemImage: "clock.arrow.circlepath")
                                Toggle(isOn: $useEggDefault) {
                                    Text("Egg: use app default").font(AppFont.rounded(14, .medium)).foregroundColor(p.textPrimary)
                                }.toggleStyle(SwitchToggleStyle(tint: p.amber))
                                if !useEggDefault { StepperField(label: "Egg withdrawal", value: $eggDays, range: 0...90) }
                                Toggle(isOn: $useMeatDefault) {
                                    Text("Meat: use app default").font(AppFont.rounded(14, .medium)).foregroundColor(p.textPrimary)
                                }.toggleStyle(SwitchToggleStyle(tint: p.amber))
                                if !useMeatDefault { StepperField(label: "Meat withdrawal", value: $meatDays, range: 0...120) }
                            }
                        }
                        Card {
                            LabeledField(label: "Notes", placeholder: "Indication, cautions…", text: $notes)
                        }
                        AppButton(title: editing == nil ? "Save Drug" : "Update Drug", icon: "checkmark", kind: .primary) { save() }
                            .opacity(name.isBlank ? 0.5 : 1).disabled(name.isBlank)
                        Color.clear.frame(height: 20)
                    }
                    .padding(16)
                }
            }
            .navigationTitle(editing == nil ? "Add Drug" : "Edit Drug")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(p.textSecondary)
                }
            }
            .onAppear(perform: prefill)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func prefill() {
        guard let d = editing else { return }
        name = d.name; dose = d.defaultDose; route = d.defaultRoute; notes = d.notes
        if let e = d.eggWithdrawalDays { eggDays = e; useEggDefault = false } else { useEggDefault = true }
        if let m = d.meatWithdrawalDays { meatDays = m; useMeatDefault = false } else { useMeatDefault = true }
    }

    private func save() {
        let egg = useEggDefault ? nil : eggDays
        let meat = useMeatDefault ? nil : meatDays
        if var d = editing {
            d.name = name.trimmed; d.defaultDose = dose.trimmed; d.defaultRoute = route
            d.eggWithdrawalDays = egg; d.meatWithdrawalDays = meat; d.notes = notes.trimmed
            data.updateDrug(d)
        } else {
            let d = Drug(name: name.trimmed, eggWithdrawalDays: egg, meatWithdrawalDays: meat,
                         defaultDose: dose.trimmed, defaultRoute: route, notes: notes.trimmed)
            data.addDrug(d)
        }
        Haptics.success()
        presentationMode.wrappedValue.dismiss()
    }
}
