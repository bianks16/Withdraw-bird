//
//  AddTreatmentView.swift
//  WithdrawBird   (Screen 03 — core)
//
//  Logging a treatment starts the egg + meat withdrawal clocks,
//  creates product holds, writes history and schedules reminders.
//

import SwiftUI

struct AddTreatmentView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentationMode

    var preselectedFlock: Flock? = nil

    @State private var flockId: UUID?
    @State private var selectedDrug: Drug?
    @State private var drugName = ""
    @State private var dose = ""
    @State private var route: DoseRoute = .water
    @State private var courseDays = 5
    @State private var startDate = Date()
    @State private var eggDays = 7
    @State private var meatDays = 14
    @State private var notes = ""
    @State private var showAuthNote = false

    private var isValid: Bool { flockId != nil && !drugName.isBlank && !dose.isBlank }

    private var previewTreatment: Treatment? {
        guard let fid = flockId else { return nil }
        return Treatment(flockId: fid, drugName: drugName.trimmed.isEmpty ? "Drug" : drugName.trimmed,
                         dose: dose, route: route, courseDays: courseDays, startDate: startDate,
                         eggWithdrawalDays: eggDays, meatWithdrawalDays: meatDays)
    }

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        flockCard
                        drugCard
                        doseCard
                        withdrawalCard
                        clockPreview
                        AppButton(title: "Save & Start Clock", icon: "clock.fill", kind: .primary) { save() }
                            .opacity(isValid ? 1 : 0.5)
                            .disabled(!isValid)
                        DisclaimerBanner()
                        Color.clear.frame(height: 20)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Add Treatment")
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

    // MARK: Cards

    private var flockCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Flock", systemImage: "bird.fill")
                if data.flocks.isEmpty {
                    Text("Add a flock first.").font(AppFont.rounded(13)).foregroundColor(p.textMuted)
                } else {
                    ForEach(data.flocks) { f in
                        Button(action: { flockId = f.id; Haptics.tap() }) {
                            HStack {
                                Image(systemName: flockId == f.id ? "largecircle.fill.circle" : "circle")
                                    .foregroundColor(flockId == f.id ? p.amber : p.textMuted)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(f.name).font(AppFont.rounded(15, .semibold)).foregroundColor(p.textPrimary)
                                    Text("\(f.purpose.label) · \(f.ageDescription)").font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                                }
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }

    private var drugCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Drug", systemImage: "pills.fill")
                Menu {
                    ForEach(data.drugs) { d in
                        Button(d.name) { apply(drug: d) }
                    }
                    Button("Custom drug…") { selectedDrug = nil; drugName = "" }
                } label: {
                    HStack {
                        Text(selectedDrug?.name ?? (drugName.isBlank ? "Choose from catalog" : "Custom"))
                            .font(AppFont.rounded(15, .medium))
                            .foregroundColor(selectedDrug == nil && drugName.isBlank ? p.textMuted : p.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 12)).foregroundColor(p.textSecondary)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(p.bg))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.border, lineWidth: 1))
                }
                if selectedDrug == nil {
                    LabeledField(label: "Drug name", placeholder: "Type the product name", text: $drugName)
                }
            }
        }
    }

    private var doseCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Dose & course", systemImage: "syringe.fill")
                LabeledField(label: "Dose", placeholder: "e.g. 15 mg/kg or 1 ml/L", text: $dose)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Route").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                    PillSelector(items: DoseRoute.allCases, selection: $route, label: { $0.label }, icon: { $0.icon })
                }
                StepperField(label: "Course length", value: $courseDays, range: 1...60, suffix: "days")
                VStack(alignment: .leading, spacing: 6) {
                    Text("Start date").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                    DatePicker("", selection: $startDate, displayedComponents: .date)
                        .labelsHidden().accentColor(p.amber)
                }
            }
        }
    }

    private var withdrawalCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Withdrawal periods", systemImage: "clock.arrow.circlepath")
                Text("Counted from the last dose. Defaults used if the drug doesn't list its own.")
                    .font(AppFont.rounded(11)).foregroundColor(p.textMuted)
                StepperField(label: "Egg withdrawal", value: $eggDays, range: 0...90)
                StepperField(label: "Meat withdrawal", value: $meatDays, range: 0...120)
            }
        }
    }

    private var clockPreview: some View {
        Group {
            if let t = previewTreatment {
                Card {
                    VStack(spacing: 10) {
                        SectionHeader(title: "Clock preview", systemImage: "eye.fill")
                        HStack {
                            previewRow("Course ends", t.courseEndDate, p.amber)
                            Divider().frame(height: 30).background(p.divider)
                            previewRow("Egg clear", t.eggClearDate, eggDays > 0 ? p.block : p.clear)
                            Divider().frame(height: 30).background(p.divider)
                            previewRow("Meat clear", t.meatClearDate, meatDays > 0 ? p.block : p.clear)
                        }
                    }
                }
            }
        }
    }

    private func previewRow(_ label: String, _ date: Date, _ color: Color) -> some View {
        VStack(spacing: 3) {
            Text(label).font(AppFont.rounded(10, .semibold)).foregroundColor(p.textSecondary)
            Text(date.dayMonth).font(AppFont.rounded(14, .bold)).foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Logic

    private func prefill() {
        if let f = preselectedFlock { flockId = f.id }
        else if flockId == nil { flockId = data.flocks.first?.id }
        eggDays = settings.defaultEggWithdrawal
        meatDays = settings.defaultMeatWithdrawal
    }

    private func apply(drug: Drug) {
        selectedDrug = drug
        drugName = drug.name
        if !drug.defaultDose.isEmpty { dose = drug.defaultDose }
        route = drug.defaultRoute
        eggDays = drug.eggWithdrawalDays ?? settings.defaultEggWithdrawal
        meatDays = drug.meatWithdrawalDays ?? settings.defaultMeatWithdrawal
        Haptics.tap()
    }

    private func save() {
        guard let fid = flockId else { return }
        let t = Treatment(flockId: fid, drugName: drugName.trimmed, dose: dose.trimmed,
                          route: route, courseDays: courseDays, startDate: startDate,
                          eggWithdrawalDays: eggDays, meatWithdrawalDays: meatDays, notes: notes.trimmed)
        if settings.notificationsEnabled && !notifications.authorized {
            notifications.requestAuthorization { _ in
                data.addTreatment(t, settings: settings, notifications: notifications)
            }
        } else {
            data.addTreatment(t, settings: settings, notifications: notifications)
        }
        Haptics.success()
        presentationMode.wrappedValue.dismiss()
    }
}
