//
//  AddFlockView.swift
//  WithdrawBird   (Screen 02)
//
//  Create a tracking object: flock / group / bird, purpose, age, count.
//

import SwiftUI

struct AddFlockView: View {
    @EnvironmentObject var data: AppData
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentationMode

    /// When editing an existing flock.
    var editing: Flock? = nil

    @State private var name = ""
    @State private var purpose: FlockPurpose = .layers
    @State private var trackLevel: TrackLevel = .flock
    @State private var birthDate = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
    @State private var count = 10
    @State private var notes = ""

    private var isValid: Bool { !name.isBlank && count > 0 }

    var body: some View {
        NavigationView {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        Card {
                            VStack(spacing: 14) {
                                LabeledField(label: "Name", placeholder: "e.g. Brown layers — coop A", text: $name)

                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Purpose").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                        ForEach(FlockPurpose.allCases) { item in
                                            selectChip(item.label, item.icon, purpose == item) { purpose = item }
                                        }
                                    }
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Tracking level").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                                    PillSelector(items: TrackLevel.allCases, selection: $trackLevel,
                                                 label: { $0.label }, icon: { $0.icon })
                                }
                            }
                        }

                        Card {
                            VStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Hatch / start date").font(AppFont.rounded(13, .semibold)).foregroundColor(p.textSecondary)
                                    DatePicker("", selection: $birthDate, in: ...Date(), displayedComponents: .date)
                                        .labelsHidden()
                                        .accentColor(p.amber)
                                    Text("Age: \(ageText)").font(AppFont.rounded(12)).foregroundColor(p.textMuted)
                                }
                                StepperField(label: "Bird count", value: $count, range: 1...100000, suffix: "birds")
                                LabeledField(label: "Notes (optional)", placeholder: "Breed, source…", text: $notes)
                            }
                        }

                        AppButton(title: editing == nil ? "Save Flock" : "Update Flock", icon: "checkmark", kind: .primary) {
                            save()
                        }
                        .opacity(isValid ? 1 : 0.5)
                        .disabled(!isValid)

                        Color.clear.frame(height: 20)
                    }
                    .padding(16)
                }
            }
            .navigationTitle(editing == nil ? "Add Flock" : "Edit Flock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                        .foregroundColor(p.textSecondary)
                }
            }
            .onAppear(perform: prefill)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var ageText: String {
        let days = max(0, Calendar.current.dateComponents([.day], from: birthDate, to: Date()).day ?? 0)
        return days < 7 ? "\(days)d" : "\(days / 7)w \(days % 7)d"
    }

    private func selectChip(_ title: String, _ icon: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { action() }; Haptics.tap() }) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(title).font(AppFont.rounded(13, .semibold))
            }
            .foregroundColor(on ? p.onPrimary : p.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 11).fill(on ? p.amber : p.bgSecondary))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func prefill() {
        guard let f = editing else {
            purpose = settings.defaultPurpose
            trackLevel = settings.defaultTrackLevel
            return
        }
        name = f.name; purpose = f.purpose; trackLevel = f.trackLevel
        birthDate = f.birthDate; count = f.count; notes = f.notes
    }

    private func save() {
        if var f = editing {
            f.name = name.trimmed; f.purpose = purpose; f.trackLevel = trackLevel
            f.birthDate = birthDate; f.count = count; f.notes = notes.trimmed
            data.updateFlock(f)
        } else {
            let f = Flock(name: name.trimmed, purpose: purpose, trackLevel: trackLevel,
                          birthDate: birthDate, count: count, notes: notes.trimmed)
            data.addFlock(f, settings: settings, notifications: notifications)
        }
        Haptics.success()
        presentationMode.wrappedValue.dismiss()
    }
}
