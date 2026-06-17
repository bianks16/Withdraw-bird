//
//  DiseaseNoteView.swift
//  WithdrawBird   (Screen 09)
//
//  Symptoms / diagnosis log with isolation flag, linkable to the
//  treatment(s) it triggered.
//

import SwiftUI

struct DiseaseNoteView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    var flockId: UUID? = nil
    @State private var showAdd = false

    private var notes: [DiseaseNote] {
        let base = flockId == nil ? data.diseaseNotes : data.diseaseNotes.filter { $0.flockId == flockId }
        return base.sorted { $0.date > $1.date }
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    AppButton(title: "Add Disease Note", icon: "plus", kind: .secondary) { showAdd = true }
                    if notes.isEmpty {
                        Card { EmptyState(icon: "stethoscope", title: "No disease notes",
                                          message: "Record symptoms, a diagnosis and whether birds are isolated.") }
                    } else {
                        ForEach(notes) { note in noteCard(note) }
                    }
                    Color.clear.frame(height: 30)
                }
                .padding(16)
            }
        }
        .navigationTitle("Disease Notes")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAdd) { AddDiseaseNoteView(flockId: flockId) }
    }

    private func noteCard(_ note: DiseaseNote) -> some View {
        Card(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "stethoscope").foregroundColor(p.block)
                    Text(note.diagnosis.isEmpty ? "Undiagnosed" : note.diagnosis)
                        .font(AppFont.rounded(16, .bold)).foregroundColor(p.textPrimary)
                    Spacer()
                    if note.isolated { Chip(text: "Isolated", icon: "shield.lefthalf.filled", color: p.block) }
                    Menu {
                        Button("Delete") { data.deleteDiseaseNote(note) }
                    } label: { Image(systemName: "ellipsis.circle").foregroundColor(p.textSecondary) }
                }
                Text("\(data.flock(note.flockId)?.name ?? "Flock") · \(note.date.shortDate)")
                    .font(AppFont.rounded(11)).foregroundColor(p.textSecondary)
                if !note.symptoms.isEmpty {
                    Text("Symptoms: \(note.symptoms)").font(AppFont.rounded(13)).foregroundColor(p.textPrimary)
                }
                if !note.notes.isEmpty {
                    Text(note.notes).font(AppFont.rounded(12)).foregroundColor(p.textMuted)
                }
            }
        }
    }
}

struct AddDiseaseNoteView: View {
    @EnvironmentObject var data: AppData
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentationMode
    var flockId: UUID?

    @State private var selectedFlock: UUID?
    @State private var symptoms = ""
    @State private var diagnosis = ""
    @State private var isolated = false
    @State private var notes = ""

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
                                        ForEach(data.flocks) { f in Button(f.name) { selectedFlock = f.id } }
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
                                LabeledField(label: "Symptoms", placeholder: "e.g. sneezing, drop in lay", text: $symptoms)
                                LabeledField(label: "Diagnosis", placeholder: "e.g. respiratory infection", text: $diagnosis)
                                Toggle(isOn: $isolated) {
                                    Text("Sick birds isolated").font(AppFont.rounded(14, .medium)).foregroundColor(p.textPrimary)
                                }.toggleStyle(SwitchToggleStyle(tint: p.block))
                                LabeledField(label: "Notes", placeholder: "Anything else…", text: $notes)
                            }
                        }
                        AppButton(title: "Save Note", icon: "checkmark", kind: .primary) { save() }
                            .opacity(selectedFlock == nil ? 0.5 : 1).disabled(selectedFlock == nil)
                        Color.clear.frame(height: 20)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Disease Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(p.textSecondary)
                }
            }
            .onAppear { selectedFlock = flockId ?? data.flocks.first?.id }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        guard let fid = selectedFlock else { return }
        let note = DiseaseNote(flockId: fid, symptoms: symptoms.trimmed, diagnosis: diagnosis.trimmed,
                               isolated: isolated, notes: notes.trimmed)
        data.addDiseaseNote(note)
        Haptics.success()
        presentationMode.wrappedValue.dismiss()
    }
}
