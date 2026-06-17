//
//  VaccinationPlanView.swift
//  WithdrawBird   (Screen 06)
//
//  Age-based vaccination schedule: mark done / skip / reschedule,
//  with repeat doses. Reminders fire on the due date.
//

import SwiftUI

struct VaccinationPlanView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p

    @State private var filterFlock: UUID? = nil
    @State private var rescheduleTarget: VaccinationRecord?
    @State private var showAdd = false

    private var records: [VaccinationRecord] {
        let base = filterFlock == nil ? data.vaccinations : data.vaccinations.filter { $0.flockId == filterFlock }
        return base.sorted { $0.dueDate < $1.dueDate }
    }
    private var planned: [VaccinationRecord] { records.filter { $0.status == .planned } }
    private var doneOrSkipped: [VaccinationRecord] { records.filter { $0.status != .planned } }

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        filterBar
                        if data.flocks.isEmpty {
                            Card { EmptyState(icon: "cross.vial", title: "No flocks",
                                              message: "Add a flock to generate its age-based vaccination plan.") }
                        } else if records.isEmpty {
                            Card { EmptyState(icon: "calendar.badge.plus", title: "No vaccinations planned",
                                              message: "Add one, or enable the standard set in Settings.") }
                        } else {
                            if !planned.isEmpty {
                                SectionHeader(title: "Upcoming", systemImage: "calendar")
                                ForEach(planned) { vaxRow($0) }
                            }
                            if !doneOrSkipped.isEmpty {
                                SectionHeader(title: "Completed / skipped", systemImage: "checkmark.circle")
                                ForEach(doneOrSkipped) { vaxRow($0) }
                            }
                        }
                        Color.clear.frame(height: 90)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("Vaccines")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 14) {
                        NavigationLink(destination: BoosterScheduleView()) {
                            Image(systemName: "arrow.triangle.2.circlepath").foregroundColor(p.amber)
                        }
                        Button(action: { showAdd = true }) {
                            Image(systemName: "plus.circle.fill").foregroundColor(p.amber)
                        }
                    }
                }
            }
            .sheet(isPresented: $showAdd) { AddVaccinationView(flockId: filterFlock) }
            .sheet(item: $rescheduleTarget) { rec in
                RescheduleSheet(record: rec)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip("All", filterFlock == nil) { filterFlock = nil }
                ForEach(data.flocks) { f in
                    filterChip(f.name, filterFlock == f.id) { filterFlock = f.id }
                }
            }
        }
    }

    private func filterChip(_ title: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation { action() }; Haptics.tap() }) {
            Text(title)
                .font(AppFont.rounded(13, .semibold))
                .foregroundColor(on ? p.onPrimary : p.textSecondary)
                .padding(.vertical, 8).padding(.horizontal, 14)
                .background(Capsule().fill(on ? p.amber : p.bgSecondary))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func vaxRow(_ v: VaccinationRecord) -> some View {
        let flockName = data.flock(v.flockId)?.name ?? "Flock"
        let overdue = v.status == .planned && v.dueDate < Calendar.current.startOfDay(for: Date())
        let statusColor: Color = v.status == .done ? p.clear : v.status == .skipped ? p.textMuted : (overdue ? p.block : p.attention)
        return Card(padding: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(statusColor.opacity(0.15)).frame(width: 40, height: 40)
                    Image(systemName: v.status == .done ? "checkmark" : "cross.vial.fill").foregroundColor(statusColor)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(v.vaccineName).font(AppFont.rounded(15, .semibold)).foregroundColor(p.textPrimary)
                    Text("\(flockName) · age \(v.recommendedAgeDays / 7 == 0 ? "\(v.recommendedAgeDays)d" : "\(v.recommendedAgeDays / 7)w")")
                        .font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                    Text(v.status == .done ? "Done \(v.doneDate?.dayMonth ?? "")" : (overdue ? "Overdue · \(v.dueDate.dayMonth)" : "Due \(v.dueDate.dayMonth)"))
                        .font(AppFont.rounded(11, .semibold)).foregroundColor(statusColor)
                }
                Spacer()
                Menu {
                    if v.status != .done { Button("Mark done") { mark(v, .done) } }
                    if v.status == .planned { Button("Skip") { mark(v, .skipped) } }
                    Button("Reschedule") { rescheduleTarget = v }
                    Button("Delete") { data.deleteVaccination(v, notifications: notifications) }
                } label: {
                    Image(systemName: "ellipsis.circle").foregroundColor(p.textSecondary)
                }
            }
        }
    }

    private func mark(_ v: VaccinationRecord, _ status: VaccineStatus) {
        data.markVaccination(v, status: status, settings: settings, notifications: notifications)
        Haptics.success()
    }
}

// MARK: - Reschedule sheet

struct RescheduleSheet: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentationMode
    let record: VaccinationRecord
    @State private var date = Date()

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                VStack(spacing: 16) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(record.vaccineName).font(AppFont.rounded(17, .bold)).foregroundColor(p.textPrimary)
                            DatePicker("New due date", selection: $date, displayedComponents: .date)
                                .accentColor(p.amber)
                                .font(AppFont.rounded(14))
                        }
                    }
                    AppButton(title: "Reschedule", icon: "calendar", kind: .primary) {
                        data.rescheduleVaccination(record, to: date, settings: settings, notifications: notifications)
                        Haptics.success()
                        presentationMode.wrappedValue.dismiss()
                    }
                    Spacer()
                }
                .padding(16)
            }
            .navigationTitle("Reschedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(p.textSecondary)
                }
            }
            .onAppear { date = record.dueDate }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

// MARK: - Add vaccination

struct AddVaccinationView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentationMode

    var flockId: UUID?
    @State private var selectedFlock: UUID?
    @State private var name = ""
    @State private var ageWeeks = 1
    @State private var dueDate = Date()
    @State private var hasRepeat = false
    @State private var repeatWeeks = 3

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        Card {
                            VStack(alignment: .leading, spacing: 14) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Flock").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                                    Menu {
                                        ForEach(data.flocks) { f in Button(f.name) { selectedFlock = f.id; syncDue() } }
                                    } label: {
                                        HStack {
                                            Text(data.flock(selectedFlock)?.name ?? "Select flock")
                                                .font(AppFont.rounded(15, .medium)).foregroundColor(p.textPrimary)
                                            Spacer()
                                            Image(systemName: "chevron.up.chevron.down").font(.system(size: 12)).foregroundColor(p.textSecondary)
                                        }
                                        .padding(12).background(RoundedRectangle(cornerRadius: 12).fill(p.bg))
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.border, lineWidth: 1))
                                    }
                                }
                                LabeledField(label: "Vaccine name", placeholder: "e.g. Newcastle", text: $name)
                                StepperField(label: "Recommended age", value: $ageWeeks, range: 0...80, suffix: "weeks")
                                    .onChange(of: ageWeeks) { _ in syncDue() }
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Due date").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                                    DatePicker("", selection: $dueDate, displayedComponents: .date).labelsHidden().accentColor(p.amber)
                                }
                                Toggle(isOn: $hasRepeat) {
                                    Text("Schedule a booster").font(AppFont.rounded(14, .medium)).foregroundColor(p.textPrimary)
                                }.toggleStyle(SwitchToggleStyle(tint: p.amber))
                                if hasRepeat {
                                    StepperField(label: "Booster after", value: $repeatWeeks, range: 1...52, suffix: "weeks")
                                }
                            }
                        }
                        AppButton(title: "Add Vaccination", icon: "plus", kind: .primary) { save() }
                            .opacity(selectedFlock != nil && !name.isBlank ? 1 : 0.5)
                            .disabled(selectedFlock == nil || name.isBlank)
                        Color.clear.frame(height: 20)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Add Vaccination")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(p.textSecondary)
                }
            }
            .onAppear {
                selectedFlock = flockId ?? data.flocks.first?.id
                syncDue()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func syncDue() {
        guard let f = data.flock(selectedFlock) else { return }
        dueDate = Calendar.current.date(byAdding: .day, value: ageWeeks * 7, to: f.birthDate) ?? Date()
    }

    private func save() {
        guard let fid = selectedFlock else { return }
        let rec = VaccinationRecord(flockId: fid, vaccineName: name.trimmed, recommendedAgeDays: ageWeeks * 7,
                                    dueDate: dueDate, status: .planned,
                                    repeatDays: hasRepeat ? repeatWeeks * 7 : nil)
        data.addVaccination(rec, settings: settings, notifications: notifications)
        Haptics.success()
        presentationMode.wrappedValue.dismiss()
    }
}
